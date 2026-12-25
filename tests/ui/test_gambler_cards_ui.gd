## GAMBLER-04：反押键在时间轴旁、过半锁死；搜索屏上换牌；差一步的问话；下注窗与牌面写的数
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Bet := preload("res://tests/ui/test_gambler_ui.gd")
const Way := preload("res://tests/run/test_gambler_road.gd")
const T := preload("res://core/run/roles/gambler_table.gd")
const C := preload("res://core/run/roles/gambler_cards.gd")
const PREFIX := "gambler_cards_ui"


## 开好一局，站在出生点上，手里有 [param cards]
static func _open(root: Window, cards: Array) -> Node:
	var game: Variant = Setup._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.meta.funds = 300
	var c: ChapterDef = f.chapters.filter(func(x: ChapterDef) -> bool: return x.id == &"free_mode")[0]
	for k in [&"map", &"battle"]:
		f.meta.coach_seen.append(String(c.coach_for(k)))
	var r := f.begin(c, null, 2, [] as Array[int], f.character_of(&"gambler"), [{"id": "bag_leather", "x": 0, "y": 0, "rot": 0}], null, &"small", 0, -1, 200)
	if r.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(r.map.entry_ids[0])
	var m: Variant = game.base()
	if m.revealing():
		m.finish_reveal()
	S.skip_opening_pick(m, r)
	if m.rules_open():
		m.close_rules()
	m.cancel_extract()
	for key in cards:
		LevelModule.of(r).taken[String(C.card_id(key))] = 1
	return game


static func _done(game: Node) -> void:
	game.free()
	S.cleanup(PREFIX)


## 打一场，停在回放屏
static func _battle(t: TestCase, game: Variant) -> Variant:
	var f: GameFlow = game.flow
	var id := Bet._nearest(f.run, &"battle")
	t.check(S.walk_to(f, id, GameFlow.Screen.PREBATTLE), "走到战斗点")
	if f.screen != GameFlow.Screen.PREBATTLE:
		return null
	f.start_battle()
	return game.overlay()


static func frame_flip(t: TestCase, root: Window) -> void:
	t.begin("临场反押 · 时间轴旁的键：一半之前能按，到线、拖过、跳过、重播、改倍速都锁得住")
	for how in ["use", "line", "drag", "skip", "replay"]:
		var game: Variant = _open(root, [C.FLIP])
		var f: GameFlow = game.flow
		t.eq(f.place_bet(T.FIGHT, T.WIN, 20), "", "押自己赢")
		var screen: Variant = _battle(t, game)
		if screen == null:
			_done(game)
			continue
		screen._end_intro()
		var v: BattleView = screen.view()
		var key: GamblerFlipKey = screen.flip_key()
		var length := v.timeline().duration
		t.check(key != null and key.open() and key.button.text.contains("净赚 10"), "%s：开场就亮，写着改押后净赚" % how)
		t.check(key.get_index() == v.timeline().get_index() + 1, "就在时间轴旁边")
		t.check(not v.timeline().shows(length * 0.5) and v.timeline().shows(length * 0.4), "线后面的刻度先不画")
		var before := f.run.wallet.balance
		match how:
			"use":
				v._playing = false
				v._now = length * 0.4995
				key.use()
				t.eq([String(T.hand(f.run)["side"]), key.button.disabled, key.button.text], [T.LOSE, true, "已反押"], "停在一半之前也能按，按完暗下")
				key.use()
				t.eq(String(T.hand(f.run)["side"]), T.LOSE, "再按没用")
				t.check(not v.timeline().shows(length * 0.6), "按完了，没到线还是不画后半段")
				t.eq(f.run.wallet.balance, before, "回放没看完：不发钱")
				t.check(f.screen == GameFlow.Screen.BATTLE and T.result(f.run).is_empty(), "也不公布")
			"line":
				v._playing = true
				v._now = length * 0.5 - 0.01 * v.speed()
				v._process(0.01)
				t.check(not key.open() and key.button.text == "已过半程", "正好到线：锁")
			"drag":
				v.seek(length * 0.6)
				v.seek(length * 0.15)
				t.check(not key.open() and v.timeline().shows(length * 0.9), "拖过线再拖回来：还是锁着")
				t.eq(f.use_trick(C.flip.bind(f.run)), "stale", "绕过按钮也不行")
			"skip":
				v.skip_to_end()
				t.check(not key.open(), "跳过：锁")
			"replay":
				v.skip_to_end()
				v.toggle_play()
				v.cycle_speed()
				key.use()
				t.check(v.now() == 0.0 and not key.open() and String(T.hand(f.run)["side"]) == T.WIN, "重播、换倍速：还是锁着")
		if how != "use":
			t.check(bool(T.hand(f.run)["shut"]), "锁住记在这一手上")
		screen.proceed()
		S.settle(f)
		if not f.run.is_over():
			t.eq(String(T.result(f.run)["side"]), T.LOSE if how == "use" else T.WIN, "看完按最后押的那边结")
		_done(game)


static func frame_swap(t: TestCase, root: Window) -> void:
	t.begin("偷换底牌 · 东西都亮出来才写件数，先看结果再换")
	var game: Variant = _open(root, [C.SWAP])
	var f: GameFlow = game.flow
	var r := f.run
	var node := Bet._nearest(r, &"search")
	while not SeedDrops.in_search(r.map.get_node(node).content_seed, 0, r.items).is_empty():     # 正好多翻到一颗种子的点，件数就不是两件了
		r.map.get_node(node).content_seed += 1
	r.map.get_node(node).content["search_curve"] = [0.0, 0.0, 0.0]
	t.check(S.walk_to(f, node, GameFlow.Screen.EVENT), "走到搜索点")
	r.map.get_node(node).content["search_curve"] = [0.1, 0.1, 0.1]
	t.eq(f.place_bet(T.SEARCH, T.LOW, 20), "", "押小")
	r.map.get_node(node).content["search_curve"] = [0.0, 0.0, 0.0]
	f.choose_event(0)
	var s: Variant = game.overlay()
	t.check(s != null and s.has_method("swap_row") and s.swap_row() != null, "搜索屏上有换牌键")
	if s == null or not s.has_method("swap_row") or s.swap_row() == null:
		_done(game)
		return
	t.check(not s.swap_row().visible, "还在翻：不写件数")
	s.skip_reveal()
	s._refresh()
	t.check(s.swap_row().visible and Bet._has(s, "算 2 件 · 猜错"), "都亮了：算 2 件，猜错")
	s.ask_swap()
	t.check(Bet._has(s, "少算 1 件：算 1 件 · 猜中") and Bet._has(s, "多算 1 件：算 3 件 · 猜错"), "先看多一件、少一件各怎么算")
	t.check(s.escape() and s._swap_box == null and f.screen == GameFlow.Screen.SEARCH, "Esc 只收起这一问")
	s.ask_swap()
	var found: int = s._container.item_count()
	s.swap(-1)
	t.eq([String(T.hand(r)["status"]), s._container.item_count()], [T.WON, found], "换了，东西一件不少")
	t.check((s.swap_row().get_child(1) as Button).disabled, "每手一次")
	f.close_search()
	t.eq(String(T.result(r)["status"]), T.WON, "按猜中结")
	_done(game)


static func frame_step(t: TestCase, root: Window) -> void:
	t.begin("袖里藏步 · 差一步时先问，动身之前也拦下来问")
	var game: Variant = _open(root, [C.STEP, C.BOOST, C.FLIP])
	var f: GameFlow = game.flow
	var r := f.run
	Way._quiet(r)
	var m: Variant = game.base()
	m.show_bet()
	var p := Bet._panel(m)
	p.pick_game(T.FIGHT)
	p.pick_kind(T.COIN)
	p.set_stake(20)
	t.check(p._rows.rows().any(func(x: Dictionary) -> bool: return String(x.values()[1]).contains("25")) and p._rows.rows().any(func(x: Dictionary) -> bool: return String(x.values()[1]).contains("12")), "下注窗写着净赚 25、反押后 12")
	t.check(not Bet._has(p, "小注不加层"), "20 金够了，不写小注")
	p.set_stake(3)
	t.check(Bet._has(p, "小注不加层、不发经验，输掉仍断连胜"), "3 金：先说清楚")
	m.cancel_extract()
	f.place_bet(T.ROAD, T.GO, 10)
	var h := T.hand(r)
	var path := Way._path(r, int(h["target"]))
	h["limit"] = path.size() - 1
	for i in path.size() - 1:
		r.travel.step_to(path[i])
	m._drop_level_pick()     # 走路攒的升级先放着
	m._level_pick_dismissed = 99
	m._maybe_bet(false)
	t.check(m.confirm_open() and Bet._has(m, "多走 1 步") and Bet._has(m, "输掉 10 金"), "弹窗问用不用")
	m.cancel_extract()
	t.check(m.show_bet(path[-1]) and Bet._has(m, "认输"), "收起了再动身：又问一次")
	for b in m.find_children("*", "Button", true, false):
		if (b as Button).text == "多走 1 步" and not b.is_queued_for_deletion() and b.is_visible_in_tree():
			(b as Button).pressed.emit()
			break
	t.eq([T.steps_left(r), C.can_step(r)], [1, false], "多出一步")
	_done(game)


static func frame_faces(t: TestCase, root: Window) -> void:
	t.begin("八张牌 · 无信者的质变位抽得到，牌面写着现在有多少")
	var game: Variant = _open(root, [])
	var r: RunState = game.flow.run
	var lv := LevelModule.of(r)
	C.book(T.state(r)).merge({"streak": 3, "won": 4, "lost": 2}, true)
	for key in [C.STREAK, C.GRIT, C.LEARN, C.ALTERNATE, C.BOOST, C.SWAP, C.STEP, C.FLIP]:
		t.check(lv.rules().is_qual(C.card_id(key)) and lv.eligible(C.card_id(key)), "%s 能出" % key)
	t.check(lv.card_text(C.card_id(C.STREAK)).contains("连胜 3 手，伤害 +12%"), "常胜之势")
	t.check(lv.card_text(C.card_id(C.GRIT)).contains("输过 2 手，每战 12 点"), "百折不挠")
	t.check(lv.card_text(C.card_id(C.LEARN)).contains("得 20 点经验"), "赌桌见识")
	t.check(lv.card_text(C.card_id(C.ALTERNATE)).contains("现在每次 1 金"), "交替下注")
	_done(game)
