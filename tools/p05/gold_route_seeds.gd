## P05-3 金档准备（Codex acceptance.md「P05-3 金档准备裁决」、tasks.md「P05-3 金档准备」）：追踪大魔导师（grand_magus）的招牌大魔导杖
## 到实际战利品、拾取和撤离。走法：GameFlow 开局（标准章节、标准套装、玩家血量 10000 = 控制项，只为能打赢），
## 地图上找大魔导师所在的点 → 走过去（路上照常结算）→ 开打 → 战利品里有没有大魔导杖（新提交 = fresh）→ 放进背包 → 走到付得起的撤离点真实撤离 → 结算认证。
## 用法：godot --headless --path . -s res://tools/p05/gold_route_seeds.gd -- <输出 tsv 绝对路径> <起始种子> <终止种子>
extends SceneTree

const P := preload("res://tests/run/test_p05_purple.gd")
const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "p05_gold_seeds"
const ENEMY := "grand_magus"
const DEF := &"grand_magus_staff"


func _init() -> void:
	call_deferred("_main")


static func enemy_nodes(s: RunState) -> Array[int]:
	var out: Array[int] = []
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if String(n.content.get("enemy", "")) == ENEMY:
			out.append(id)
	return out


static func staff_in(box: GridInventory) -> ItemInstance:
	if box == null:
		return null
	for inst in box.items():
		if (inst as ItemInstance).def.id == DEF:
			return inst
	return null


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("用法：<输出 tsv> <起始种子> <终止种子>")
		quit(2)
		return
	var c := P00._content()
	var lines: Array[String] = ["种子\t大魔导师所在点\t结果"]
	var maps := 0
	for seed_value in range(int(args[1]), int(args[2]) + 1):
		var f := S.flow(c, SLOT)
		f.smith_recipes = SmithRecipeDef.load_all()
		f.chapters = GameFlow.load_chapters()
		f.skip_prologue()
		var s := f.begin(c.chapter, load(P.KIT) as LoadoutDef, seed_value)
		if s == null:
			S.cleanup(SLOT)
			continue
		if s.phase == RunState.Phase.PICK_SPAWN:
			f.pick_spawn(s.map.entry_ids[0])
		S.settle(f)
		var nodes := enemy_nodes(s)
		if nodes.is_empty():
			S.cleanup(SLOT)
			continue
		maps += 1
		var why := ""
		var target := nodes[0]
		if not S.walk_to(f, target, GameFlow.Screen.PREBATTLE) or s.is_over():
			why = "没走到（%s）" % (String(s.end_reason) if s.is_over() else "路不通")
		elif f.screen != GameFlow.Screen.PREBATTLE:
			why = "到了没开打（屏 %d）" % f.screen
		else:
			f.start_battle()
			var g := 0
			while f.screen != GameFlow.Screen.LOOT and GameFlow.is_overlay(f.screen) and g < 10 and not s.is_over():
				g += 1
				if f.screen == GameFlow.Screen.PREBATTLE:
					f.start_battle()
				else:
					f.resume()
			var staff := staff_in(s.pending_loot)
			if s.is_over():
				why = "战败（%s）" % s.end_reason
			elif staff == null:
				why = "打赢了，战利品里没有大魔导杖"
			else:
				var mark := String(s.found_marks.get(str(staff.uid), ""))
				P._take(s, staff)
				if not P._put(s, staff):
					why = "掉了（编号 %d、按件记 %s），放不进背包" % [staff.uid, mark]
				else:
					S.settle(f)
					var ex := P._reachable_extract(s)
					if ex < 0:
						why = "掉了（编号 %d），没有付得起的撤离点" % staff.uid
					elif not S.walk_to(f, ex, GameFlow.Screen.EVENT) or s.is_over() or not s.board.has_item(staff.uid):
						why = "掉了（编号 %d），没走到撤离点" % staff.uid
					elif not f.extract():
						why = "掉了（编号 %d），撤离失败" % staff.uid
					else:
						var r: RunResult = f.result
						why = "掉了（编号 %d、按件记 %s），认证 %s" % [staff.uid, mark, ",".join(r.extracted_found) if r != null else "无"]
		lines.append("%d\t%s\t%s" % [seed_value, str(nodes), why])
		print("%d %s %s" % [seed_value, str(nodes), why])
		S.cleanup(SLOT)
	lines.append("有大魔导师的地图\t%d\t" % maps)
	var fh := FileAccess.open(args[0], FileAccess.WRITE)
	fh.store_string("\n".join(lines) + "\n")
	fh.close()
	quit(0)
