## P05-2 旧物迁移试算（只读，不写回任何存档）：P05-0 的 8 份样本里每一件带权益的东西逐件列出
## 来源、旧值、旧倍率、词条、赐福版本、附魔、候选映射、差额和不可映射的原因。
## 「旧倍率」= 现在（旧品质）编译出的数；「新解释」= 同一件按新品质（不加数）编译出的数；差额 = 新 − 旧。
## 候选映射只是列出来给 Codex 和作者比较，本阶段一律走 M0（保留快照，原样解释，新加工拦下），不改任何存档。
##
## 另出 quality_compile.tsv：全部装备 × 品质 0 / 旧 1 / 旧 2 / 新 1 / 新 2 编译出的数，新品质必须和 0 档逐项相同。
## 用法：godot --headless --path . --script res://tools/p05/quality_trial.gd -- <输出目录>
## 退出码：0 写好；1 读档失败、读档后字段变了或新品质编译出的数和 0 档不同；2 写不了
extends SceneTree

const SAVES := "res://tests/fixtures/saves/2026-12-14-p05-"
const SAMPLES := ["warehouse", "full", "midrun", "buyback", "entrust", "settle_due", "settle_full", "reentry"]

var c: TestSupport.Content
var bad := 0


func _init() -> void:
	call_deferred("_main")


## 单独放一块板上编译，取主要的数：伤害、格挡、护甲、暴击（定点转小数），规则里所有个数之和
func _numbers(inst: ItemInstance) -> Dictionary:
	var board := GridInventory.new(Vector2i(8, 8), 0, false)
	var copy := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(inst.to_dict())), c.items)
	copy.uid = 1
	copy.state.erase(TempLayers.MARK_KEY)     # 临时赐福层不算永久权益
	if not board.place(copy, Vector2i.ZERO, 0):
		return {}
	var item := BattleCompiler.compile_board(board).item_of(copy.uid)
	if item == null:
		return {}
	var sum := 0.0
	for r in item.rules:
		for e in (r as AbilityRule).effects:
			if e is ApplyStatus:
				sum += (e as ApplyStatus).stacks
			elif e is ShiftAxis:
				sum += absi((e as ShiftAxis).delta)
			elif e is DealDamage:
				sum += (e as DealDamage).amount
			elif e is PrimeNextHit:
				sum += (e as PrimeNextHit).amount
	return {"damage": StatMath.to_float(item.stats.total_of(BattleStats.DAMAGE)),
		"block": StatMath.to_float(item.stats.total_of(BattleStats.BLOCK)),
		"armor": StatMath.to_float(item.stats.total_of(BattleStats.MAX_ARMOR)),
		"crit": StatMath.to_float(item.stats.total_of(BattleStats.CRIT_CHANCE)),
		"rules": sum}


static func _fmt(n: Dictionary) -> String:
	if n.is_empty():
		return "编译不了"
	var parts: Array[String] = []
	for k in ["damage", "block", "armor", "crit", "rules"]:
		if absf(float(n[k])) > 0.0001:
			parts.append("%s %s" % [k, String.num(float(n[k]), 2)])
	return " ".join(parts) if not parts.is_empty() else "-"


static func _delta(a: Dictionary, b: Dictionary) -> String:
	if a.is_empty() or b.is_empty():
		return "?"
	var parts: Array[String] = []
	for k in ["damage", "block", "armor", "crit", "rules"]:
		var d := float(b[k]) - float(a[k])
		if absf(d) > 0.0001:
			parts.append("%s %+.2f" % [k, d])
	return " ".join(parts) if not parts.is_empty() else "0"


func _rights(inst: ItemInstance) -> bool:
	return inst.quality() > 0 or not ItemAffixes.of(inst).is_empty() or inst.def.is_blessed() or inst.state.has(Forge.KEY) or inst.is_locked_by_player()


func _row(sample: String, where: String, inst: ItemInstance, source: String) -> String:
	var old := _numbers(inst)
	var as_new := inst
	if inst.legacy_quality():
		as_new = ItemInstance.from_dict(JSON.parse_string(JSON.stringify(inst.to_dict())), c.items)
		as_new.state[ItemInstance.QUALITY_V_KEY] = ItemInstance.QUALITY_V_NEW
	var new := _numbers(as_new)
	var aff := ItemAffixes.of(inst)
	var aff_text := "-"
	if not aff.is_empty():
		var bits: Array[String] = []
		for r in (aff.get("rolls", []) as Array):
			bits.append("%s=%s" % [r["id"], r["value"]])
		aff_text = "%s/%d槽 %s" % [aff.get("src", "?"), int(aff.get("slots", 0)), ",".join(bits)]
	var bless := "-"
	if inst.def.is_blessed():
		bless = "旧赐福 %s（底子 %s）" % [inst.def.id, inst.def.blessed_of]
	var ench := "-"
	if inst.state.has(Forge.KEY):
		ench = String((inst.state[Forge.KEY] as Dictionary).get("effect", "有"))
	var qv := "无" if inst.quality() == 0 else ("旧品质" if inst.legacy_quality() else "新品质")
	var main := ItemAffixes.main_stat(inst.def)
	var reasons: Array[String] = []
	if inst.legacy_quality():
		if main == &"":
			reasons.append("品类推不出主属性，换不成词条")
		var why := ItemAffixes.exclusion_for(inst.def, ItemAffixes.SRC_LEGACY)
		if not why.is_empty():
			reasons.append("旧物来源不能有词条：" + why)
		if ItemAffixes.slot_range(inst.def.rarity).y == 0:
			reasons.append("这档没有词条槽")
	var mapping := "M0 保留快照"
	if inst.legacy_quality():
		mapping = "M0 保留快照（选定）｜M1 改新品质、差额另补（待定）｜M2 改新品质、补 1 条词条（待定）"
		if not reasons.is_empty():
			mapping = "M0 保留快照（选定）｜M1 改新品质、差额另补（待定）｜M2 不可（%s）" % "；".join(reasons)
	return "\t".join([sample, where, str(inst.uid), String(inst.def.id), str(inst.def.rarity), source, str(ItemValue.of_instance(inst)),
		str(inst.quality()), qv, _fmt(old), _fmt(new), _delta(old, new) if inst.legacy_quality() else "0",
		aff_text, bless, ench, "锁" if inst.is_locked_by_player() else "-", ItemAffixes.compat_problem(inst), mapping])


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("用法：-- <输出目录>")
		quit(2)
		return
	c = TestSupport.load_content("free_mode", ["faiths"])
	var rows: Array[String] = ["sample\twhere\tuid\tdef\trarity\tsource\tvalue\tquality\tquality_kind\told_numbers\tnew_numbers\tdelta_if_new\taffixes\tblessing\tenchant\tlock\tcompat\tmapping"]
	var counts := {"rows": 0, "legacy": 0}
	for name in SAMPLES:
		var sdir := SAVES + String(name) + "/"
		var mtext := FileAccess.get_file_as_string(sdir + "meta.json")
		var m := MetaSave.from_text(mtext, c.items, c.meta_rules, [])
		if m == null:
			bad += 1
			printerr("%s 局外档读不回" % name)
			continue
		if MetaSave.to_text(m) != mtext and JSON.stringify(JSON.parse_string(MetaSave.to_text(m))) != JSON.stringify(JSON.parse_string(mtext)):
			bad += 1
			printerr("%s 局外档读后写出变了" % name)
		var places := {"warehouse": m.warehouse.items()}
		if m.board != null:
			places["settle_board"] = m.board.items()
		if m.rack != null:
			places["rack"] = m.rack.items()
		for where in places:
			for inst in places[where]:
				var it := inst as ItemInstance
				if _rights(it):
					rows.append(_row(String(name), String(where), it, "局外"))
		if FileAccess.file_exists(sdir + "run.json"):
			var run := RunSave.from_text(FileAccess.get_file_as_string(sdir + "run.json"), c.items, c.enemies, null)
			if run == null:
				bad += 1
				printerr("%s 局内档读不回" % name)
				continue
			var rplaces := {"bag": run.board.items(), "storage": run.storage.items()}
			for where in rplaces:
				for inst in rplaces[where]:
					var it := inst as ItemInstance
					if _rights(it):
						var src: Dictionary = run.item_sources.get(str(it.uid), {})
						rows.append(_row(String(name), String(where), it, String(src.get("source", "局内得到"))))
			run.dispose()
	for r in rows.slice(1):
		counts["rows"] = int(counts["rows"]) + 1
		if String(r).contains("\t旧品质\t"):
			counts["legacy"] = int(counts["legacy"]) + 1
	# 编译差异：全部装备
	var comp: Array[String] = ["def\trarity\tq0\tlegacy1\tlegacy2\tnew1\tnew2\tlegacy2_delta\tnew_equals_q0"]
	var differ := 0
	var ids: Array = c.items.ids(true).map(func(x: Variant) -> String: return String(x))
	ids.sort()
	for id in ids:
		var def := c.items.get_def(StringName(id))
		if def == null or def.combat == null or not (def.has_tag(&"weapon") or def.has_tag(&"armor") or def.has_tag(&"shield")):
			continue
		var nums := {}
		for key in ["q0", "legacy1", "legacy2", "new1", "new2"]:
			var inst := ItemInstance.create(def, 1)
			var q := int(key.right(1))
			if key.begins_with("new"):
				inst.set_new_quality(q)
			else:
				inst.set_quality(q)
			nums[key] = _numbers(inst)
		var same := _fmt(nums["new1"]) == _fmt(nums["q0"]) and _fmt(nums["new2"]) == _fmt(nums["q0"])
		if not same:
			differ += 1
			bad += 1
		comp.append("\t".join([id, str(def.rarity), _fmt(nums["q0"]), _fmt(nums["legacy1"]), _fmt(nums["legacy2"]), _fmt(nums["new1"]), _fmt(nums["new2"]),
			_delta(nums["q0"], nums["legacy2"]), "是" if same else "否"]))
	var dir := args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	for pair in [["quality_trial.tsv", rows], ["quality_compile.tsv", comp]]:
		var f := FileAccess.open(dir.path_join(String(pair[0])), FileAccess.WRITE)
		if f == null:
			printerr("写不了 %s" % pair[0])
			quit(2)
			return
		f.store_string("\n".join(pair[1] as Array[String]) + "\n")
		f.close()
	print("旧物试算：%d 行（旧品质 %d）；编译差异 %d 件装备，新品质和 0 档不同 %d；问题 %d" % [counts["rows"], counts["legacy"], comp.size() - 1, differ, bad])
	quit(1 if bad > 0 else 0)
