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
	var out: GamblerPanel = null
	for x in host.find_children("*", "", true, false):
		if x is GamblerPanel and not x.is_queued_for_deletion() and x.is_visible_in_tree():
			out = x     # 刚收起的那一扇这一帧还没清掉：要最后开的
	return out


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
	m.cancel_extract()
	var gear: Array[int] = []
	var whites: Array = T.Items.pool(r, 0)[0]
	for id: StringName in whites:
		var inst := ItemInstance.create(r.items.get_def(id))
		if gear.size() < 3 and r.board.try_add(inst):
			gear.append(inst.uid)
	t.eq(gear.size(), 3, "背包里放三件白的")
	m.show_bet()
	p = _panel(m)
	p.pick_game(T.FIGHT)
	p.pick_kind(T.ITEM)
	t.check(p._board_box.visible and p._ok.disabled, "押道具：摆出背包棋盘，没选之前押不了")
	for uid in gear:
		p.pick_item(uid)
	t.eq([p.picks, p.stake], [[gear[0], gear[1]] as Array[int], 2], "点选两件，第三件不收")
	t.check(_has(p, "这一手不能再多押") and not p._ok.disabled, "写着为什么不收")
	p.pick_item(gear[0])
	t.eq(p.picks, [gear[1]] as Array[int], "再点一下取消")
	p.pick_game(T.SEARCH)
	p.pick_side(T.HIGH)
	t.check(p.kind == T.COIN and (p._kind_keys[T.ITEM] as Button).disabled and _has(p, "胜算太高，不收物品"), "押大九成中：押道具置灰，写着胜算太高")
	p.pick_side(T.LOW)
	t.check(not (p._kind_keys[T.ITEM] as Button).disabled, "押小收道具")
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
	p.pick_kind(T.COIN)
	p.set_stake(10)
	p.confirm()
	t.ne(T.searched(r.map.get_node(node)), runs, "押定就接着搜")
	S.settle(f)
	if r.is_over():
		return
	if not T.hand(r).is_empty():
		T.hand(r)["status"] = T.TIED
		f._settle_bet()
	var stay := gear.filter(func(uid: int) -> bool: return r.board.has_item(uid))
	t.eq(f.place_bet(T.FIGHT, T.WIN, 1, T.ITEM, [stay[0]]), "", "再押一件道具")
	t.eq([GamblerPanel.items_at_risk(r), GamblerPanel.at_risk(r)], [1, 0], "撤离提醒算的是道具，不是金币")
	t.check(GamblerPanel.hand_line(r).contains("1 件道具"), "桌上写着押了几件道具")
	T.hand(r)["status"] = T.WON
	m = game.base()
	f._settle_bet()
	m._show_gifts()
	t.check(m.gift_popup() != null and _has(m.gift_popup(), "获得"), "赢来的道具弹窗写着，东西在地上")


static func _nearest(r: RunState, type: StringName) -> int:
	var dist := MapNavigator.distance_map(r.map, r.travel.current_id)
	var best := -1
	for id in r.map.node_ids():
		if r.map.get_node(id).type == type and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
			best = id
	return best
