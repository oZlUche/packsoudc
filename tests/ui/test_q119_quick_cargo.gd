extends RefCounted

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Meal := preload("res://tests/ui/test_departure_383.gd")


static func _load(s, t: TestCase) -> bool:
	s.set_run_seed(5)
	s.pick_spawn(s.preview().entry_ids()[0])
	if not Support.depart(s):
		t.check(false, "出发")
		return false
	return true


static func _exit(game, f: GameFlow, t: TestCase) -> bool:
	Support.skip_opening_pick(game.base(), f.run)
	for id in f.run.map.node_ids():
		var node := f.run.map.get_node(id)
		if NodeEvents.effective_type(node) == &"extract" and PaidExtracts.fee_of(node) == 0:
			f.run.travel.start_at(f.run.map.neighbors(id)[0])
			if f.step_to(id) and f.extract():
				return true
			break
	t.check(false, "走到免费出口并撤离")
	return false


static func frame_cargo(t: TestCase, root: Window) -> void:
	t.begin("Q119 · 一件同款与退回")
	var game = Fixture._game(root, "q119one", false)
	_cases(t, game)
	game.free()
	Support.cleanup("q119one")


static func _cases(t: TestCase, game) -> void:
	var f: GameFlow = game.flow
	var m := f.meta
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	var ration := f.items.get_def(&"ration")
	for item in m.warehouse.items():
		if item.def == ration:
			m.warehouse.remove(item.uid)
	m.grant([ration])
	var one: ItemInstance = m.warehouse.items().filter(func(it): return it.def == ration)[0]
	s.show_page(1)
	t.check(s.carry_in(one.uid), "手动带一份口粮")
	s.show_page(2)
	if not _load(s, t) or not _exit(game, f, t):
		return
	var old := f.run.run_id
	t.eq(m.last_carry.size(), 1, "一件清单")
	f.finish_result()
	game.base().expedition_board().quick_btn.pressed.emit()
	s = game.base()
	t.eq(s._page, 1, "地上退回")
	s.cancel()
	f.store_all()
	var matches := m.warehouse.items().filter(func(it): return it.def == ration)
	t.eq(matches.size(), 1, "带回一件")
	if matches.size() != 1:
		return
	one = matches[0]
	print("Q119 cargo ", one.state.keys(), " ", m.last_carry)
	m.last_carry_funds = 10
	var funds := m.funds
	var tickets := m.tickets.duplicate()
	for key in ["chapter", "difficulty", "scale"]:
		var saved = m.history[0][key]
		m.history[0][key] = "gone"
		f.new_run(true)
		t.eq(game.base()._page, 0, "失效退回 " + key)
		game.base().cancel()
		m.history[0][key] = saved
	f.new_run()
	s = game.base()
	t.eq(s._page, 0, "普通起步")
	var cargo := m.last_carry.duplicate(true)
	for fault in ["missing", "locked", "favorite", "state", "many", "position", "rotation"]:
		match fault:
			"missing": m.last_carry.append({"id":"missing", "origin":[1, 2], "rot":0})
			"locked": one.set_locked(true)
			"favorite": m.toggle_favorite(ration.id)
			"state": one.state["affixes"] = ["different"]
			"many": m.grant([ration])
			"position": m.last_carry[0].origin = [-2, -2]
			"rotation": m.last_carry[0].rot = 4
		s._prepare_quick()
		t.check(s._page == 1 and m.warehouse.has_item(one.uid) and s.carried().is_empty(), fault)
		m.last_carry = cargo.duplicate(true)
		one.set_locked(false)
		one.state.erase("affixes")
		if m.is_favorite(ration.id):
			m.toggle_favorite(ration.id)
		for item in m.warehouse.items():
			if item.def == ration and item != one:
				m.warehouse.remove(item.uid)
	s.cancel()
	game.base().expedition_board().quick_btn.pressed.emit()
	s = game.base()
	t.check(s._page == 2 and s.board.has_item(one.uid) and s.carry_funds == 0 and s._quick_note.visible, "仓库同款在包中，无现金")
	if s._page != 2:
		return
	s.prev_page()
	s.set_carry_funds(1)
	s.show_page(2)
	t.check(not s._quick_note.visible, "返回配装不留旧摘要")
	s.cancel()
	t.check(m.warehouse.has_item(one.uid), "取消还回")
	f.new_run(true)
	s = game.base()
	s.set_run_seed(5)
	s.pick_spawn(s.preview().entry_ids()[0])
	# 在选点后临时禁止仓库带入，触发真实 start_refusal。
	var c: ChapterDef = s.chapter()
	var allowed := c.allow_carry_in
	c.allow_carry_in = false
	var refused: bool = s.depart()
	c.allow_carry_in = allowed
	t.check(not refused and s._page == 1 and m.last_carry_funds == 10, "启动失败未改上回")
	s.cancel()
	t.check(m.warehouse.has_item(one.uid) and m.funds == funds and m.tickets == tickets, "退还完整")
	f.new_run(true)
	s = game.base()
	if not _load(s, t):
		return
	t.check(f.run.run_id != old and not m.warehouse.has_item(one.uid) and m.last_carry == cargo and m.last_carry_funds == 0, "新局原位且未续带现金")
	t.check(m.funds == funds and m.tickets == tickets, "无额外开销")
	if not _exit(game, f, t):
		return
	f.store_all()
	f.finish_result()
	t.eq(m.warehouse.items().filter(func(it): return it.def == ration).size(), 1, "两次出征后仍一份")
	var cn := Meal._two_menus(f)
	var yam: ItemInstance = cn.store.items().filter(func(it): return it.def.id == &"mountain_yam")[0]
	cn.store.remove(yam.uid)
	cn.pot.place(yam, Vector2i.ZERO, 0)
	f.new_run(true)
	t.check(game.base()._page == 0 and game.base().meal_unconfirmed() and cn.pot.has_item(yam.uid), "未确认餐食退回")
