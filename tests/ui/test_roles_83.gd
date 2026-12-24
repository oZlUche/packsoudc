extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"astrologer"]:
		t.begin("地图三解与避忌 %s" % id)
		var prefix := "roles83_%s" % id
		S.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		_play(t, game, id)
		game.free()
		S.cleanup(prefix)


static func _play(t: TestCase, game: Variant, id: StringName) -> void:
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.meta.funds = 300
	f.meta.grant_unlock(&"ascension_3")
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	var ch := f.character_of(id)
	t.check(ch != null and ch in s._characters, "可选 %s" % id)
	if ch == null or ch not in s._characters:
		return
	var index: int = s._characters.find(ch)
	s.choose_character(index)
	s.choose_preset(-1)
	s.show_page(1)
	s.set_carry_funds(100)
	s.show_page(2)
	s.choose_scale(&"small")
	s.choose_difficulty(3)
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not S.depart(s):
		t.check(false, "无法正式出征 %s" % id)
		return
	var r := f.run
	t.eq(r.character_id, id, "出征角色")
	var lv := LevelModule.of(r)

	const Guard := preload("res://tests/ui/test_q115_guardian_rack.gd")
	const Pick := preload("res://tests/ui/test_roles_80.gd")
	const AVOID := &"card_astrologer_avoid"
	t.check(not lv.eligible(AVOID), "次生需三解")
	Pick._take(t, game, lv, &"card_astrologer_triad")
	Pick._take(t, game, lv, AVOID)
	if lv.pending() == 0:
		lv.gain(lv.rules().cost_at(lv.level()), &"test")
	var avoid_index := S.offer_slot(lv, AVOID)
	if avoid_index >= 0:
		var panel := LevelPickPanel.new(lv)
		game.add_child(panel)
		panel.choose(avoid_index)
		panel.free()
	t.eq(lv.count_of(AVOID), 2, "复选避忌")
	t.check(not lv.eligible(AVOID), "二级封顶")
	Guard._finish_map(game)
	var m: Variant = game.base()
	var target := -1
	for n in AstrologerChart.targets(r):
		if AstrologerChart.star_pool(r, r.map.get_node(n)).size() >= 4:
			target = n
			break
	t.check(target >= 0, "地图有后备候选")
	if target < 0:
		return
	# 只留一个合法类型，扩大覆盖到不持观星时的单项情况。
	var original_weights := r.events.rules.random_weights
	var solo := String(AstrologerChart.star_pool(r, r.map.get_node(target))[0])
	r.events.rules.random_weights = {solo: 1.0}
	t.eq(AstrologerChart.options(r, r.map.get_node(target)).size(), 1, "只有一张合法候选")
	m._role_menu()
	t.check(m._view.star_forecast.is_empty(), "单项三解仍须确认后揭晓")
	m.cancel_extract()
	r.events.rules.random_weights = original_weights
	var charges := AstrologerChart.stars(r)
	var pool := AstrologerChart.star_pool(r, r.map.get_node(target))
	var prefix := "地点 %d　" % target
	m._role_menu()
	if not m.confirm_open():
		t.check(false, "打开改星")
		return
	for b in m._confirm.find_children("*", "Button", true, false):
		if b.text.begins_with(prefix):
			t.check(b.text.ends_with("确认后选一"), "无观星不提前揭晓")
	t.check(m._view.star_forecast.is_empty(), "未选观星无图标")
	m.cancel_extract()
	lv.taken["card_astrologer_oracle"] = 1
	m._role_menu()
	t.eq(m._view.star_forecast.get(target, []), pool.slice(0, 3), "观星只预告初始三张")
	m.cancel_extract()
	t.check(m._view.star_forecast.is_empty(), "退出预览清除图标")
	lv.taken.erase("card_astrologer_oracle")
	t.eq(AstrologerChart.stars(r), charges, "取消不收费")
	m._role_menu()
	if not preload("res://tests/ui/test_roles_74.gd")._click(t, m._confirm, prefix):
		return
	if not r.map.layout_meta.has(AstrologerChart.REVEALED):
		t.check(false, "确认后锁定")
		return
	var row: Dictionary = r.map.layout_meta.triad_revealed.row
	for i in 3:
		t.eq(String(row.cards[i]), String(pool[i]), "初始牌序")
	t.eq(int(row.left), mini(2, pool.size() - 3), "按后备数量可换")
	if not _press(m, "roll", 0):
		t.check(false, "第一张可换")
		return
	var after: Array = r.map.layout_meta.triad_revealed.row.cards.duplicate()
	t.eq(String(after[0]), String(pool[3]), "不重复刷新")
	t.eq(after.slice(1), row.cards.slice(1), "保留另两项")
	t.eq(AstrologerChart.stars(r), charges, "刷新不消耗改星")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "待选续玩")
		return
	r = f.run
	m = game.base()
	Guard._finish_map(game)
	m._process(0.0)
	t.eq(r.map.layout_meta.triad_revealed.row.cards, after, "保存已换牌序")
	if pool.size() >= 5 and not _press(m, "roll", 0):
		t.check(false, "续玩同位第二次刷新")
		return
	t.check(not _press(m, "roll", 0), "次数耗尽")
	t.check(_press(m, "pick", 0), "点卡提交")
	t.eq(NodeEvents.effective_type(r.map.get_node(target)), pool[-1], "选中最后一种")
	t.eq(AstrologerChart.stars(r), charges - 1, "只扣一次")
	t.check(not r.map.layout_meta.has(AstrologerChart.REVEALED), "提交清待选")
	Roles._extract(t, game, f)


static func _press(m: Variant, key: String, index: int) -> bool:
	if m.confirm_open():
		for b in m._confirm.find_children("*", "Button", true, false):
			if b.get_meta(key, -1) == index and not b.disabled:
				b.pressed.emit()
				return true
	return false
