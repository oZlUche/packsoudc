extends RefCounted
## ROLE-GAMBLER-01：下注窗、搜索选项上的净赚、再搜前先押、撤离提醒，都从正式选人页走进来

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const T := preload("res://core/run/roles/gambler_table.gd")
const PREFIX := "gambler_ui"


static func frame_table(t: TestCase, root: Window) -> void:
	t.begin("赌徒 · 从选人到搜索、再搜、撤离提醒")
	S.cleanup(PREFIX)
	var game: Variant = Setup._game(root, PREFIX, false)
	_play(t, game)
	game.free()
	S.cleanup(PREFIX)


static func _panel(host: Node) -> GamblerPanel:
	for x in host.find_children("*", "", true, false):
		if x is GamblerPanel and not x.is_queued_for_deletion() and x.is_visible_in_tree():
			return x
	return null


static func _screen(game: Node) -> Variant:
	for x in game.find_children("*", "", true, false):
		if x is GameScreen and x.has_method("close_bet") and not x.is_queued_for_deletion():
			return x
	return null


static func _has(n: Node, text: String) -> bool:
	return Setup._texts(n).any(func(x: String) -> bool: return x.contains(text))


static func _play(t: TestCase, game: Variant) -> void:
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.playtest_all_characters = false
	f.meta.chapter_extractions["free_mode"] = 1
	f.meta.funds = 300
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	var ch := f.character_of(&"gambler")
	t.check(ch in s._characters, "从废墟撤离过一次，选人页有赌徒")
	s.choose_character(s._characters.find(ch))
	s.choose_preset(-1)
	s.show_page(1)
	s.set_carry_funds(100)
	s.show_page(2)
	s.choose_scale(&"small")
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not S.depart(s):
		t.check(false, "出征")
		return
	var r := f.run
	t.eq(r.character_id, &"gambler", "出征角色")
	var m: Variant = game.base()
	if m.revealing():
		m.finish_reveal()
	S.skip_opening_pick(m, r)
	if m.rules_open():
		m.close_rules()

	# 教程没看过：先讲教程；收起教程才轮到下注窗，而且不再跳出来
	m._maybe_bet()
	if m.coach() != null:
		t.check(_panel(m) == null, "教程在讲，下注窗不叠上去")
		var talk: CoachOverlay = m.coach()
		m._coach = null
		talk.free()
	m._maybe_bet(false)
	var p := _panel(m)
	t.check(p != null and m.coach() == null, "教程收起后弹出下注窗")
	if p == null:
		return
	m.cancel_extract()
	m._maybe_bet(false)
	t.check(not m.confirm_open(), "先看看：这一手不再自己弹")
	t.check(T.due(r), "还没押")
	t.check(m.show_bet(), "从按钮再打开")
	p = _panel(m)
	p.pick_game(T.ROAD)
	var road := T.road(r).duplicate()
	t.check(_has(p, "到地图上看位置"), "赌赶路可以先看目的地在哪")
	p.look.emit(int(road["id"]))
	t.check(not m.confirm_open() and int(m._view.bet_goal["id"]) == int(road["id"]) and String(m._view.bet_goal["label"]).contains("限 %d 步" % int(road["limit"])), "收起窗口，目的地标在地图上")
	m.show_bet()
	p = _panel(m)
	p.pick_kind(T.HEART)
	p.pick_game(T.FIGHT)
	p.set_stake(9)
	t.eq(p.stake, 2, "体力最多押 2 点")
	t.check(p._rows.rows().any(func(x: Dictionary) -> bool: return String(x.values()[1]).contains("体力 −2")), "写着猜错扣 2 点体力")
	p.pick_kind(T.COIN)
	p.pick_game(T.SEARCH)
	p.pick_side(T.HIGH)
	p.set_stake(20)
	p.confirm()
	t.eq(r.wallet.balance, 80, "押定：先扣押金")
	t.check(not m.confirm_open(), "押定后窗收起")
	t.check(not m.show_bet(), "桌上有一手，不能再押")

	t.check(_has(game, "押大 · 2 件以上 · 20 金"), "左上石板写着桌上这一手")

	var node := _nearest(r, &"search")
	r.map.get_node(node).content["search_curve"] = [0.1, 0.5, 0.5]
	t.check(S.walk_to(f, node, GameFlow.Screen.EVENT), "走到搜索点")
	var ev: Variant = _screen(game)
	t.check(ev != null and _has(ev, "净赚 2"), "搜之前写着猜中净赚 2")
	t.check(ev.choose(0), "搜")
	f.close_search()
	t.check(T.due(r), "结了，该押下一手")
	var after := r.wallet.balance
	t.eq(int(T.result(r)["back"]), after - 80, "到账和结果一致")
	ev = _screen(game)
	var runs := T.searched(r.map.get_node(node))
	t.check(ev.choose(0), "再搜")
	p = _panel(ev)
	t.check(p != null, "再搜前先押")
	t.eq(T.searched(r.map.get_node(node)), runs, "还没押，没有开搜")
	if p == null:
		return
	p.pick_side(T.LOW)
	p.set_stake(10)
	p.confirm()
	t.ne(T.searched(r.map.get_node(node)), runs, "押定就接着搜")
	S.settle(f)


static func _nearest(r: RunState, type: StringName) -> int:
	var dist := MapNavigator.distance_map(r.map, r.travel.current_id)
	var best := -1
	for id in r.map.node_ids():
		if r.map.get_node(id).type == type and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
			best = id
	return best
