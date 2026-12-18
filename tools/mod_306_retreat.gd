## MOD-306 战前退回对照表（真一局 free_mode，同种子开两局：一局走原函数、一局走本卡）：
##     godot --headless --path . --script res://tools/mod_306_retreat.gd -- --table
## 退出 0 = 表写完了，能退的每种来路和原函数结果逐项一样、拒绝时本卡不清战斗，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_306/mod306_retreat.gd")
const T := preload("res://tests/run/test_mod_306_retreat.gd")
const SEED := 20263060

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对原函数 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _shape(s: RunState, from: int, to: int, mode: String) -> void:
	var e := T.edge(s, from, to)
	if mode == "one_way":
		e.from_id = from
		e.to_id = to
		e.directed = true
	elif mode == "portal":
		e.kind = MapEdge.PORTAL
		e.action_cost = 2
	s.map.version += 1


static func _route_row(mode: String, held: bool) -> String:
	var a := T.at_battle()
	var b := T.at_battle()
	var sa: RunState = a[0]
	var sb: RunState = b[0]
	var n: MapNode = a[1]
	var from: int = a[2]
	for s in [sa, sb]:
		_shape(s, from, n.id, mode)
		if held:
			s.travel.held = {"intent": MoveIntent.step(0, 0, 1), "first": false}
	var m := Q.make(sb)
	var l := m.look()
	var sig0 := Q.battle_sig(sb.events.pending_battle)
	var o := Q.original(sa)
	var o_lost := sa.events.pending_battle.is_empty() and sa.travel.current_id == n.id
	var r := m.submit(l["ticket"], "t")
	var same := JSON.stringify(r["after"]) == JSON.stringify(o["after"])
	var kept := not sb.events.pending_battle.is_empty()
	var ok := same if not held else (o_lost and kept and not bool(r["ok"]))
	var again := ""
	if bool(r["ok"]):
		sb.step_to(n.id)
		again = "原敌" if Q.battle_sig(sb.events.pending_battle) == sig0 else "变了"
		ok = ok and again == "原敌"
	all_ok = all_ok and ok
	var after: Dictionary = r["after"]
	var before: Dictionary = r["before"]
	return "| %s%s | %s | %s | %d | %s | %s | %d → %d | +%d | %s | %s | %s |" % [mode, "（进点挂起）" if held else "",
		l["code"] if l["code"] != &"" else "可退", l["route"], int(l["cost"]),
		"退了" if bool(o["done"]) else ("没退，战斗丢了" if o_lost else "没退"), "退了" if bool(r["ok"]) else ("没退，战斗留着" if kept else "没退"),
		int(before["at"]), int(after["at"]), int(after["clock"]) - int(before["clock"]),
		",".join((r["signals"] as Array).map(func(x): return String(x[0]))) if not (r["signals"] as Array).is_empty() else "—",
		again if again != "" else "—", "是" if ok else "否"]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 来路 | 本卡判断 | 走法 | 花 | 原函数 | 本卡 | 位置 | 时间 | 信号 | 回踩 | 对 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	for mode in ["edge", "one_way", "portal"]:
		rows.append(_route_row(mode, false))
	rows.append(_route_row("edge", true))
	rows.append("")
	rows.append("| 情形 | 本卡码 | 原判断放行 | 流程层放行 | 拒绝后不动 |")
	rows.append("|---|---|---|---|---|")
	var a := T.at_battle()
	var s: RunState = a[0]
	var n: MapNode = a[1]
	var m := Q.make(s)
	var pb := s.events.pending_battle.duplicate(true)
	var hist := s.travel.history.duplicate()
	var f := GameFlow.new()
	f.run = s
	var cases := [["普通", func(): pass], ["精英", func(): n.type = &"elite"], ["核心", func(): n.type = &"core"],
		["事件点（伏击 / 强制战）", func(): n.type = &"event"], ["搜索遭遇", func(): s.events.pending_battle["kind"] = "search"],
		["无战斗", func(): s.events.pending_battle = {}], ["不在点上", func(): s.travel.current_id = hist[0]],
		["无上一步", func(): s.travel.history = [n.id] as Array[int]], ["原地历史", func(): s.travel.history = [hist[0], n.id, n.id] as Array[int]],
		["序章", func(): s.chapter = _prologue(s)]]
	var ch0 := s.chapter
	for c in cases:
		n.type = &"battle"
		s.events.pending_battle = pb.duplicate(true)
		s.travel.history = hist.duplicate()
		s.travel.current_id = n.id
		s.chapter = ch0
		(c[1] as Callable).call()
		var l := m.look()
		var still := "—"
		if not bool(l["ok"]):
			var before := JSON.stringify(m.snapshot())
			m.submit({}, "")
			still = "是" if JSON.stringify(m.snapshot()) == before else "否"
			all_ok = all_ok and still == "是"
		var orig_ok := s.events.retreat_reason() == "" and not s.chapter.skip_setup
		all_ok = all_ok and orig_ok == bool(l["ok"]) and (f.retreat_reason() == "") == bool(l["ok"])
		rows.append("| %s | %s | %s | %s | %s |" % [c[0], l["code"] if l["code"] != &"" else "可退", "是" if s.events.retreat_reason() == "" else "否",
			"是" if f.retreat_reason() == "" else "否", still])
	s.chapter = ch0
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)


static func _prologue(s: RunState) -> ChapterDef:
	var ch: ChapterDef = s.chapter.duplicate()
	ch.skip_setup = true
	return ch
