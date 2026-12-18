## MOD-306：战前退回与再次进入同一敌点（真一局 free_mode，布鲁图斯；双份同种子开局，一份走原函数、一份走本卡，逐项对照）。
extends RefCounted

const Q := preload("res://core/run/mod_306/mod306_retreat.gd")
const R248 := preload("res://tests/run/test_retreat_flee_248.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const H := preload("res://tests/run/test_hunters.gd")


## 开局并走上第一步那个战斗点；返回 [run, node, from]
static func at_battle(diff: DifficultyDef = null, defs: Dictionary = {}) -> Array:
	var s := R248._start(CS._content(), diff, defs)
	var n := R248._battle_next(s) if s != null else null
	if n == null:
		return []
	var from := s.travel.current_id
	if not s.step_to(n.id) or s.events.pending_battle.is_empty():
		return []
	return [s, n, from]


static func edge(s: RunState, a: int, b: int) -> MapEdge:
	return s.map.edge_between(a, b)


static func run_routes(t: TestCase) -> void:
	t.begin("MOD-306 · 双向 / 单向 / 传送来路：退回位置、时间、侵蚀、猎手、信号与原函数逐项一样；点不算用过；回踩还是原敌")
	for mode in ["edge", "one_way", "portal"]:
		var a := at_battle()
		var b := at_battle()
		if a.is_empty() or b.is_empty():
			t.check(false, "开局")
			return
		var sa: RunState = a[0]
		var sb: RunState = b[0]
		var n: MapNode = a[1]
		var from: int = a[2]
		for s in [sa, sb]:
			var e := edge(s, from, n.id)
			if mode == "one_way":
				e.from_id = from
				e.to_id = n.id
				e.directed = true
			elif mode == "portal":
				e.kind = MapEdge.PORTAL
				e.action_cost = 2
			s.map.version += 1
		var m := Q.make(sb)
		var l := m.look()
		var want_route: String = {"edge": "edge", "one_way": "teleport", "portal": "portal"}[mode]
		t.check(bool(l["ok"]) and l["route"] == want_route and int(l["back"]) == from, "%s：能退、走 %s 回 %d（花 %d）" % [mode, l["route"], from, l["cost"]])
		var sig0 := Q.battle_sig(sb.events.pending_battle)
		var o := Q.original(sa)
		var r := m.submit(l["ticket"], "r1")
		t.check(bool(o["done"]) and bool(r["ok"]), "%s：两边都退了" % mode)
		t.eq(JSON.stringify(r["after"]), JSON.stringify(o["after"]), "%s：位置、时间、侵蚀、猎手、步数与原函数一样" % mode)
		var a1: Dictionary = r["after"]
		var b0: Dictionary = r["before"]
		t.check(int(a1["at"]) == from and int(a1["clock"]) - int(b0["clock"]) == int(l["cost"]) and int(a1["history"]) == int(b0["history"]) + 1, "%s：回到 %d，时间 +%d" % [mode, from, l["cost"]])
		var kinds: Array = (r["signals"] as Array).map(func(x): return x[0])
		t.eq(kinds, ["battle_retreated", "moved"], "%s：先发退回、再发挪动" % mode)
		t.check(sb.events.pending_battle.is_empty() and not sb.map.get_node(n.id).is_visited(), "%s：等着的一场清掉、点不算用过" % mode)
		t.check(sb.step_to(n.id), "%s：再走上去" % mode)
		t.eq(Q.battle_sig(sb.events.pending_battle), sig0, "%s：回踩还是原敌（内容一样）" % mode)


static func run_gates(t: TestCase) -> void:
	t.begin("MOD-306 · 资格：序章、无战斗、搜索遭遇、核心、事件点上开的一场（伏击 / 强制战）、不在点上、无上一步、原地历史；拒绝时不清战斗、什么都不动；精英能退")
	var a := at_battle()
	if a.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = a[0]
	var n: MapNode = a[1]
	var m := Q.make(s)
	var pb := s.events.pending_battle.duplicate(true)
	var hist := s.travel.history.duplicate()
	var f := GameFlow.new()
	f.run = s
	var cases := [
		["精英", func(): n.type = &"elite", &""],
		["核心", func(): n.type = &"core", Q.NOT_BATTLE_TYPE],
		["事件点（伏击 / 强制战）", func(): n.type = &"event", Q.NOT_BATTLE_TYPE],
		["搜索遭遇", func(): s.events.pending_battle["kind"] = "search", Q.NOT_NODE_KIND],
		["无战斗", func(): s.events.pending_battle = {}, Q.NO_BATTLE],
		["不在点上", func(): s.travel.current_id = hist[0], Q.NOT_HERE],
		["无上一步", func(): s.travel.history = [n.id] as Array[int], Q.NO_BACK],
		["原地历史", func(): s.travel.history = [hist[0], n.id, n.id] as Array[int], Q.SAME_SPOT],
	]
	for c in cases:
		n.type = &"battle"
		s.events.pending_battle = pb.duplicate(true)
		s.travel.history = hist.duplicate()
		s.travel.current_id = n.id
		(c[1] as Callable).call()
		var l := m.look()
		t.eq(l["code"], c[2], "%s：%s" % [c[0], c[2] if c[2] != &"" else "能退"])
		t.eq(bool(l["original_ok"]), s.events.retreat_reason() == "", "%s：和原判断一致" % c[0])
		t.eq(bool(l["original_ok"]), f.retreat_reason() == "", "%s：和流程层一致" % c[0])
		if c[2] != &"":
			var before := JSON.stringify(m.snapshot())
			var r := m.submit({}, "")
			t.check(not bool(r["ok"]) and JSON.stringify(m.snapshot()) == before and (r["signals"] as Array).is_empty(), "%s：提交被拒，战斗、位置、时间都不动" % c[0])
	n.type = &"battle"
	s.events.pending_battle = pb.duplicate(true)
	s.travel.history = hist.duplicate()
	s.travel.current_id = n.id
	var ch: ChapterDef = s.chapter.duplicate()
	ch.skip_setup = true
	s.chapter = ch
	t.eq(m.look()["code"], Q.PROLOGUE, "序章（不走开局屏）：没有退回")
	t.ne(f.retreat_reason(), "", "流程层同样不给")


static func run_refused_move(t: TestCase) -> void:
	t.begin("MOD-306 · 旅程不收这一步（进点挂起中）：原函数清了战斗却没挪（这一场丢了）；本卡先问，拒绝、不清战斗、不发信号")
	var a := at_battle()
	var b := at_battle()
	if a.is_empty() or b.is_empty():
		t.check(false, "开局")
		return
	var sa: RunState = a[0]
	var sb: RunState = b[0]
	for s in [sa, sb]:
		s.travel.held = {"intent": MoveIntent.step(0, 0, 1), "first": false}
	var o := Q.original(sa)
	t.check(not bool(o["done"]) and sa.events.pending_battle.is_empty(), "原函数：没退成，等着的一场却清掉了")
	var m := Q.make(sb)
	var l := m.look()
	t.eq(l["code"], Q.MOVE_REFUSED, "本卡：看一眼就说挪不动")
	t.check(bool(l["original_ok"]), "原判断照样放行（差别就在这里）")
	var r := m.submit({}, "x")
	t.check(not bool(r["ok"]) and not sb.events.pending_battle.is_empty() and (r["signals"] as Array).is_empty(), "提交被拒，战斗留着、不发退回信号")
	sb.travel.held = {}
	var l2 := m.look()
	t.check(bool(m.submit(l2["ticket"], "x")["ok"]), "挂起了结后同一请求号能再提交（失败不留回执）")


static func run_receipt(t: TestCase) -> void:
	t.begin("MOD-306 · 不重复收费：同一请求号再交照回执、不再退第二次；旧凭据过期；退回后重新进点是新的一场凭据")
	var a := at_battle()
	if a.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = a[0]
	var n: MapNode = a[1]
	var m := Q.make(s)
	var l := m.look()
	var stale: Dictionary = (l["ticket"] as Dictionary).duplicate()
	stale["clock"] = int(stale["clock"]) - 1
	t.eq(m.submit(stale, "")["code"], Q.STALE, "凭据和现在对不上：过期，不动")
	t.check(not s.events.pending_battle.is_empty(), "过期不清战斗")
	var r1 := m.submit(l["ticket"], "q")
	var after := JSON.stringify(m.snapshot())
	var r2 := m.submit(l["ticket"], "q")
	t.check(bool(r1["ok"]) and bool(r2["replayed"]) and JSON.stringify(m.snapshot()) == after, "同一请求号：照回执，时间、位置不再变")
	t.check(s.step_to(n.id), "再走上去")
	var l3 := m.look()
	t.check(bool(l3["ok"]) and JSON.stringify(l3["ticket"]) != JSON.stringify(l["ticket"]), "新进点：新凭据")
	t.eq(m.submit(l["ticket"], "q2")["code"], Q.STALE, "拿旧凭据交新的一场：过期")


static func run_hunter(t: TestCase) -> void:
	t.begin("MOD-306 · 猎手：退回照走一步给猎手一个回合，和原函数逐个一样；猎手找上门的那一场不走退回")
	var c := CS._content()
	var hd := H._first_def(c)
	if hd == null:
		t.check(false, "有猎手定义")
		return
	var diff := H._difficulty([hd.id] as Array[StringName], 1, 2.0, 0)
	var a := at_battle(diff, c.hunter_defs)
	var b := at_battle(diff, c.hunter_defs)
	if a.is_empty() or b.is_empty():
		t.check(false, "开局（带猎手）")
		return
	var sa: RunState = a[0]
	var sb: RunState = b[0]
	t.check(sb.hunters != null and not sb.hunters.hunters.is_empty(), "图上有猎手（%d）" % (sb.hunters.hunters.size() if sb.hunters != null else 0))
	var m := Q.make(sb)
	var before := m.snapshot()
	var o := Q.original(sa)
	var r := m.submit(m.look()["ticket"], "h")
	t.eq(JSON.stringify(r["after"]["hunters"]), JSON.stringify(o["after"]["hunters"]), "猎手位置 / 冷却与原函数一样")
	t.check(int(r["after"]["clock"]) > int(before["clock"]), "照算一步")
	var hunter_kind := {"node": sb.travel.current_id, "type": "battle", "content": {}, "kind": "hunter"}
	sb.events.pending_battle = hunter_kind
	t.eq(m.look()["code"], Q.NOT_NODE_KIND if sb.map.get_node(sb.travel.current_id) != null else Q.NO_BATTLE, "猎手那一场（kind 不是 node）：不走退回，走逃跑")
	sb.events.pending_battle = {}
