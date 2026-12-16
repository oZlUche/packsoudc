## P05-3 紫档准备（Codex 73276fb99）：「同一实物成功撤离」能不能从现有结算里分清 —— 跑一局，造出几种情况，打印 RunResult.destinations / carried / found。
## 情况：A 普通搜索翻出、放进背包、撤离；B 正常战利品新提交、留在地上（仅发现）；C 商店来源放进背包（模拟 record_source shop）；
## D 仓库带入（record_source warehouse + source_uid）；E 局内合成产物（record_source craft + parents）；F 读档重挂的收获（fresh = false，新编号没有旧来源）。
## 撤离直接置阶段（[method RunState._set_phase]），不走路；再用同样的局走一遍战败对照。只读打印，不写存档。
## 用法：godot --headless --path . -s res://tools/p05/extract_evidence.gd -- <输出 tsv 绝对路径>
extends SceneTree

const F := preload("res://tests/run/test_p04_flow.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SEED := 3     # 同 test_p05_blue ROUTE_SEED：首个普通搜索点搜三次翻出长弓


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := args[0] if not args.is_empty() else "user://extract_evidence.tsv"
	var c := P00._content()
	var lines: Array[String] = ["结局\t情况\tuid\t定义\tsource\ttarget\t在 carried\t定义在 found"]
	for extracted in [true, false]:
		var s := F._start(c, SEED, true)
		if s == null:
			print("开局失败")
			quit(1)
			return
		var cases := {}
		var bow: ItemInstance = null
		for inst in F._dig(s):
			if (inst as ItemInstance).def.id == &"longbow":
				bow = inst
		s.events.current_search.leave()
		if bow != null and _to_board(s, bow):
			cases[bow.uid] = "A 普通搜索翻出、进背包"
		var corpse := GridInventory.new(Vector2i(6, 4), 0, false)
		var plate := ItemInstance.create(c.items.get_def(&"plate_cuirass"))
		corpse.try_add(plate, true)
		s._offer_loot(corpse)
		cases[plate.uid] = "B 正常战利品、留在地上（仅发现）"
		var shop := ItemInstance.create(c.items.get_def(&"festering_blade"))
		s.record_source(shop, "shop")
		if _put(s, shop):
			cases[shop.uid] = "C 商店来源、进背包（同定义另一件见 F）"
		var wh := ItemInstance.create(c.items.get_def(&"mithril_sword"))
		s.record_source(wh, "warehouse", [], 9001)
		if _put(s, wh):
			cases[wh.uid] = "D 仓库带入、进背包"
		var made := ItemInstance.create(c.items.get_def(&"magus_staff"))
		s.record_source(made, "craft", [1, 2])
		if _put(s, made):
			cases[made.uid] = "E 局内合成产物、进背包"
		var re := GridInventory.new(Vector2i(6, 4), 0, false)
		var again := ItemInstance.create(c.items.get_def(&"festering_blade"))
		re.try_add(again, true)
		s._offer_loot(re, false)
		if _to_board(s, again):
			cases[again.uid] = "F 读档重挂的收获（fresh = false）、进背包"
		s.reconcile_owned()
		if extracted:
			s._set_phase(RunState.Phase.EXTRACTED, &"extract")
		else:
			s.fail(&"probe")
		var r := RunResult.settle(s)
		var carried := {}
		for it in r.carried:
			carried[(it as ItemInstance).uid] = true
		for uid in cases:
			var row: Dictionary = r.destinations.get(uid, {})
			lines.append("%s\t%s\t%d\t%s\t%s\t%s\t%s\t%s" % ["撤离" if extracted else "战败", cases[uid], uid, row.get("def", "?"), row.get("source", "（无记录）"),
				row.get("target", "（无记录）"), "是" if carried.has(uid) else "否", "是" if r.found.has(String(row.get("def", ""))) else "否"])
		lines.append("%s\t本局 found\t-\t%s\t-\t-\t-\t-" % ["撤离" if extracted else "战败", ",".join(r.found)])
		s.dispose()
	var fa := FileAccess.open(out_path, FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	fa.close()
	print("\n".join(lines))
	quit(0)


## 从地上 / 待拾取里拿出来、放进背包
func _to_board(s: RunState, inst: ItemInstance) -> bool:
	if s.storage != null and s.storage.has_item(inst.uid):
		s.storage.remove(inst.uid)
	if s.pending_loot != null and s.pending_loot.has_item(inst.uid):
		s.pending_loot.remove(inst.uid)
	return _put(s, inst)


## 放进背包；包里没地方就先摆一个能放下的最大的包（构筑小样开局棋盘是空的）
func _put(s: RunState, inst: ItemInstance) -> bool:
	if s.board.try_add(inst, true):
		return true
	var bags: Array[ItemDef] = []
	for id in s.items.ids():
		var d := s.items.get_def(id)
		if d != null and d.is_bag and d.rarity <= 2:
			bags.append(d)
	bags.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return a.cell_count() > b.cell_count() if a.cell_count() != b.cell_count() else String(a.id) < String(b.id))
	for d in bags:
		var bag := ItemInstance.create(d)
		if s.board.try_add(bag, true):
			s.record_source(bag, "departure")
			if s.board.try_add(inst, true):
				return true
	return false
