## P07-1E 正式背包路线（acceptance#earth-events 3）：安德烈乌斯 7×6，出发页奉大地、候选开关开。
## 种子 38 出生点 7 → 旁边普通搜索点 16 第 1 次就翻出带词条的铆接护板（本趟第一件合规入包的守护盾，挂上大地守护）
## → 横放进左上皮革包 (1,1)（包里原来占着的挪到地上）→ 走到普通搜索点 13 翻出钢圆盾 → 放进右边皮革包 (3,1) 贴着护板
## → 实战（普通传递：护板 1、钢圆盾 1）→ 普通选牌附试用、跳过 → 下次普通选牌接受 → 存档退出、从盘上继续 → 实战（护板 0、钢圆盾 2，首次）
## → 结束。每一步按两件各自的实际贡献核对。种子、来源、拿取顺序见 tools/p07/earth_trial_route.gd 的扫描。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const PREFIX := "p07_1e_route"
const ROUTE := {"seed": 38, "entry": 7, "source_node": 16, "source": "brass_plating", "source_at": Vector2i(1, 1),
	"receiver_node": 13, "receiver": "steel_round_shield", "receiver_at": Vector2i(3, 1)}


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO
	HeartBreak.owed = 0


## 在当前搜索点一直搜，翻出 [param def] 就停；走开（落地）。返回那一件和第几次
static func _search_for(flow: GameFlow, run: RunState, def: String) -> Dictionary:
	if flow.screen == GameFlow.Screen.EVENT and run.events.pending_event() != null:
		flow.choose_event(0)
	var session := run.events.current_search
	var k := 1
	var got: ItemInstance = null
	while session != null and session.active and k <= 4:
		for raw in session.last_new:
			flow.seen_loot[(raw as ItemInstance).uid] = true
			if got == null and String((raw as ItemInstance).def.id) == def:
				got = raw as ItemInstance
		if got != null or not session.can_search():
			break
		session.search()
		k += 1
	if session != null and session.active:
		session.leave()
	Support.settle(flow)
	return {"item": got, "nth": k}


## 用 P03 试摆把 [param uid] 放到 [param at]（两种朝向里挑让它整件落在 [param cells] 上的那一种），
## 挡着的先挪到地上，确认摆放。返回是否放好
static func _place(run: RunState, uid: int, at: Vector2i, cells: Array) -> bool:
	var want := {}
	for c in cells:
		want[c] = true
	var blockers: Array[int] = []
	for c in cells:
		var u := run.board.cell_uid(c)
		if u != GridInventory.EMPTY_UID and u != uid and not run.board.acts_as_bag(run.board.get_item(u).def) and not blockers.has(u):
			blockers.append(u)
	var tri := Trial.new(run)
	for u in blockers:
		var p := run.board.get_item(u)
		if not tri.move(u, p.origin, p.rotation, [] as Array[int], true):
			return false
	for rot in 2:
		var next := tri.preview(uid, at, rot)
		if next == null:
			continue
		var it := next.get_item(uid)
		var ok := it != null and it.cells().size() == cells.size()
		for local in (it.cells() if it != null else []):
			ok = ok and want.has(it.origin + local)
		if ok:
			return tri.move(uid, at, rot) and tri.confirm()
	return false


static func _grants(run: RunState, a: int, b: int) -> Array:
	var got := {}
	for g in run.compile_player(true).earth_grants:
		got[int(g["to"])] = int(got.get(int(g["to"]), 0)) + int(g["amount"])
	return [int(got.get(a, 0)), int(got.get(b, 0))]


## 地图上离当前点最近的一处有敌人的普通战斗：真打一场，把结果交给 GameFlow、看完战斗屏
static func _battle(g: Node, flow: GameFlow, run: RunState) -> Dictionary:
	var node: MapNode = null
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if node == null and n.type == &"battle" and not n.is_visited() and EnemyKit.has_enemy(n.content):
			node = n
	if node == null:
		return {}
	var payload := {}
	var grab := func(s: int, p: Dictionary) -> void:
		if s == GameFlow.Screen.BATTLE and payload.is_empty():
			payload.merge(p)
	flow.screen_changed.connect(grab)
	run.events.fight_content(node, &"battle", node.content)
	flow._flush()
	flow.screen_changed.disconnect(grab)
	var screen = g.overlay()
	if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null:
		screen.view().skip_to_end()
	return payload


## 先把排着的质变 / 非普通选牌选掉，再加经验到正好多一次普通选牌
static func _to_normal_pick(lv: LevelModule) -> void:
	var guard := 0
	while lv.pending() > 0 and P07EarthTrial.window_of(lv) == "" and guard < 10:
		guard += 1
		lv.pick(0)
	guard = 0
	while lv.pending() <= 0 and guard < 400:
		guard += 1
		lv.gain(5.0, &"test")


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("P07-1E · 正式背包：安德烈乌斯 7×6 奉大地，铆接护板（搜到的第一件守护盾）横放 (1,1)、钢圆盾 (3,1) → 普通传递 → 跳过 → 下次接受 → 存退继续 → 实战护板 0、钢圆盾 2，首次发现")
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	Formal.open_temple(flow, TempLayers.EARTH)
	var run := Formal.depart(g, int(ROUTE["seed"]), &"", -1, TempLayers.EARTH)
	t.not_null(run, "出发页奉大地、出发")
	if run == null:
		_free(g)
		return
	t.eq([String(run.character.id) if run.character != null else "", run.board.size, run.active_faith_id()], ["andreus", Vector2i(7, 6), TempLayers.EARTH], "安德烈乌斯 7×6，有效奉大地")
	t.check(not run.earth_trial.is_empty(), "候选开关开着：建了试用状态")
	# 来源：出生点 7 旁边的普通搜索点 16
	t.check(flow.pick_spawn(int(ROUTE["entry"])) and flow.step_to(int(ROUTE["source_node"])), "出生点 %d → 普通搜索点 %d" % [ROUTE["entry"], ROUTE["source_node"]])
	var s1 := _search_for(flow, run, String(ROUTE["source"]))
	var a: ItemInstance = s1["item"]
	t.not_null(a, "第 %d 次搜索翻出 %s" % [int(s1["nth"]), ROUTE["source"]])
	if a == null:
		_free(g)
		return
	t.eq(String(run.item_sources.get(str(a.uid), {}).get("source", "")), "search", "来源：普通搜索")
	var a_cells := [Vector2i(1, 1), Vector2i(2, 1)]
	t.check(_place(run, a.uid, ROUTE["source_at"], a_cells), "护板横放进左上皮革包 (1,1)-(2,1)")
	var bag_a := run.board.bag_of(a.uid)
	t.check(bag_a != GridInventory.EMPTY_UID and run.board.get_item(bag_a).origin == Vector2i(0, 0), "在左上那只皮革包里")
	t.check(TempLayers.held(a), "第一件合规入包的守护盾：挂上大地守护")
	# 接收者：普通搜索点 13
	t.check(Support.walk_to(flow, int(ROUTE["receiver_node"]), GameFlow.Screen.EVENT), "走到普通搜索点 %d" % ROUTE["receiver_node"])
	var s2 := _search_for(flow, run, String(ROUTE["receiver"]))
	var b: ItemInstance = s2["item"]
	t.not_null(b, "第 %d 次搜索翻出 %s" % [int(s2["nth"]), ROUTE["receiver"]])
	if b == null:
		_free(g)
		return
	var b_at: Vector2i = ROUTE["receiver_at"]
	t.check(_place(run, b.uid, b_at, [b_at, b_at + Vector2i(1, 0), b_at + Vector2i(0, 1), b_at + Vector2i(1, 1)]), "钢圆盾放进右边皮革包 (3,1)")
	t.check(not TempLayers.held(b), "钢圆盾是第二件：不挂层，只当接收者")
	var roles := EarthHeaven.roles(run.board, true)
	t.eq(roles.get(a.uid, &""), EarthHeaven.PILLAR, "护板在支柱位")
	t.eq(_grants(run, a.uid, b.uid), [1, 1], "编译：护板自得 1、钢圆盾 1")
	# 普通传递
	var p1 := _battle(g, flow, run)
	var ev1: Array = p1.get("earth", [])
	t.eq(ev1.size(), 1, "实战：一条普通传递")
	if ev1.size() == 1:
		t.eq([ev1[0]["mode"], ev1[0]["from"], ev1[0]["to"], ev1[0]["from_gain"], ev1[0]["to_gain"], ev1[0]["from_cell"], ev1[0]["to_cell"]],
			["normal", a.uid, b.uid, 1, 1, [1, 1], [3, 1]], "普通：护板 (1,1) 自得 1，钢圆盾 (3,1) 得 1")
	t.check(bool(run.earth_trial["offerable"]), "1B：记可试用")
	Support.settle(flow)
	# 普通选牌：附试用 → 跳过
	var map = g.base()
	var lv := LevelModule.of(run)
	_to_normal_pick(lv)
	t.check(map.show_level_pick() or map.level_pick_open(), "普通选牌打开")
	var box: EarthTrialBox = map.earth_trial_box()
	t.not_null(box, "选牌框下附试用")
	var offer_before := lv.offer()
	if box != null:
		t.check(box.find_children("TrialLine", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("+1 → +0") and l.text.contains("+1 → +2")), "直说：护板 +1 → +0、钢圆盾 +1 → +2")
		box.answer(false)
	t.eq(lv.offer(), offer_before, "跳过：三张牌不变")
	t.eq(String(run.earth_trial["skipped_window"]), P07EarthTrial.window_of(lv), "记下跳过的这一时机")
	map.close_level_pick()
	map.show_level_pick()
	t.is_null(map.earth_trial_box(), "同一时机重开：不再弹")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	# 下一次普通选牌：接受
	_to_normal_pick(lv)
	map.show_level_pick()
	box = map.earth_trial_box()
	t.not_null(box, "下一次普通选牌：再附")
	var w_before := P07EarthTrial.window_of(lv)
	var rng_before := run.rng.to_dict()
	if lv.rerolls_left() > 0:
		lv.reroll()
		t.eq(P07EarthTrial.window_of(lv), w_before, "重选三张牌：试用时机不变、不刷新次数")
	t.eq(P07EarthTrial.offer(run), w_before, "重选后还是这一次的试用")
	t.eq(run.rng.to_dict(), rng_before, "附试用、预览不动局内随机流")
	if box != null:
		box.answer(true)
	t.check(P07EarthTrial.active(run), "接受：本趟生效")
	t.eq(_grants(run, a.uid, b.uid), [0, 2], "编译：护板 0、钢圆盾 2")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	# 存档退出、从盘上继续
	t.check(flow.save(), "存档")
	_free(g)
	var g2 := Formal.game(root, PREFIX, true)
	var flow2: GameFlow = g2.flow
	flow2.settings.earth_trial = true
	t.check(flow2.continue_run(), "从盘上继续")
	var run2 := flow2.run
	t.check(run2 != null and P07EarthTrial.active(run2), "读回来照样生效")
	if run2 == null:
		_free(g2)
		Support.cleanup(PREFIX)
		return
	var a2 := run2.board.get_item(a.uid)
	t.check(a2 != null and TempLayers.held(a2), "护板还挂着大地守护")
	# 试用后的实战
	var p2 := _battle(g2, flow2, run2)
	var ev2: Array = p2.get("earth", [])
	t.eq(ev2.size(), 1, "实战：一条传递")
	if ev2.size() == 1:
		t.eq([ev2[0]["mode"], ev2[0]["from_gain"], ev2[0]["to_gain"], ev2[0]["extra"]], ["trial", 0, 2, 1], "试用后：护板 0、钢圆盾 2（多得 1）")
	t.check(bool(p2.get("earth_found", false)), "首次：交 1B 记新发现")
	var screen = g2.overlay()
	var rows: Array = []
	if screen != null and screen.view() != null and screen.view().earth_box() != null:     # QA-Earth-Facts：大地反馈在「继续」右边那一块
		rows = screen.view().earth_box().find_children("Earth*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	t.check(rows.size() == 2 and String(rows[0]).contains("+0") and String(rows[0]).contains("+2") and rows[1] == UiText.t("fact.earth_found"), "战后反馈：护板自得 +0、钢圆盾 +2，下面一行首次（%s）" % str(rows))
	Support.settle(flow2)
	# 结束（撤离）：本趟清掉，留发现
	run2.force_extract()
	flow2.resume()
	t.eq([run2.earth_trial.get("trial_run", "?"), run2.earth_trial.get("discovered", false)], ["", true], "结束：清本趟试用，留发现")
	_free(g2)
	Support.cleanup(PREFIX)
