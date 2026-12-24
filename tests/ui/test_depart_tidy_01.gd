## DEPART-TIDY-01 出发页的选项收成一栏：平时折着；选不了的不列；选了的亮、各写一行；上回的底图记得住，更难的和要花东西的不替选；
## 每样各选一次、各出发一次，带进局里的和直接选的一样
extends RefCounted

const Sl := preload("res://tests/meta/test_sluice_01.gd")


static func _open(root: Window) -> Array:
	var game = Sl._game(root, 100)
	game.flow.meta.pace = {}     # 老存档：新去处都露过面
	for c in game.flow.chapters:
		game.flow.meta.core_clears.append(c.id)
	var setup = Sl._at_map(game, &"clockwork_hourglass")
	setup.choose_scale(&"medium")
	return [game, setup]


static func _press(setup, id: String) -> void:
	var key := setup._extras.find_child(id, true, false) as Button
	key.pressed.emit()


static func _lit(setup) -> Array:
	return setup._extras._marks.get_children().filter(func(n: Node) -> bool: return n is TripExtras.Mark and n.lit).map(func(n: Node) -> StringName: return n.kind)


static func frame_rows(t: TestCase, root: Window) -> void:
	t.begin("DEPART-TIDY-01 · 平时折着四个字；一样一行；小型没有夜里就不列；小地方一行都没有；选了的亮并写进摘要，退掉就没")
	var pair := _open(root)
	var game = pair[0]
	var setup = pair[1]
	var ex: TripExtras = setup._extras
	t.check(ex.visible and not ex.paper.visible, "折着")
	t.eq((ex._marks.get_child(0) as Label).text, UiText.t("extra.title"), "一样没选：四个字")
	t.eq(ex._marks.get_child_count(), 1, "没有记号")
	t.eq(ex.row_ids(), [&"atlas", &"night", &"sluice", &"rule"], "四样")
	t.check(setup._map_list.get_children().all(func(n: Node) -> bool: return n is MapPlaque or n is HBoxContainer and n.find_children("Night_*", "", true, false).is_empty()), "左栏只剩地图和规模")
	setup.open_extras(true)
	t.check(ex.paper.visible, "展开")
	_press(setup, "Night_2")
	_press(setup, "Sluice_1")
	_press(setup, "rule_still_hands")
	t.eq(_lit(setup), [&"night", &"sluice", &"rule"], "亮三个")
	t.eq(setup.extra_lines().size(), 3, "摘要三行：%s" % setup._extra_note.text)
	t.check(setup._extra_note.visible and setup._extra_note.text.contains(str(Sluice.PRICE)), "写着花多少")
	t.check(ex.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return not b.disabled), "没有灰的")
	setup.choose_scale(&"small")
	t.check(not ex.row_ids().has(&"night") and not setup.night_now(), "小型：夜里不列")
	setup.choose_scale(&"medium")
	_press(setup, "Night_1")
	_press(setup, "Rule_none")
	setup.choose_sluice(-1)
	t.check(_lit(setup).is_empty() and not setup._extra_note.visible, "都退掉：又是四个字，摘要没有这几行")
	t.check(setup.escape() and not ex.open and setup.page() == 2, "Esc 先折起来")
	for i in setup._chapters.size():
		if setup._chapters[i].side_area != null:
			setup.choose_chapter(i)
			t.check(not ex.row_ids().has(&"night") and not ex.row_ids().has(&"sluice") and not ex.row_ids().has(&"rule"), "%s：主图才有的都不列" % setup._chapters[i].id)
			t.eq(ex.visible, not ex.row_ids().is_empty(), "没得选就不出现")
			break
	setup.show_page(1)
	t.check(not ex.visible, "别的页没有")
	Sl.F._close(game)


## 每样只选它，出发，看带进局里的
static func frame_each(t: TestCase, root: Window) -> void:
	t.begin("DEPART-TIDY-01 · 每样各选一次、各出发一次；下回进来只记得底图")
	for id: String in ["", "Atlas_2", "Night_2", "Sluice_1", "rule_no_drop"]:
		var pair := _open(root)
		var game = pair[0]
		var setup = pair[1]
		var flow: GameFlow = game.flow
		if id != "":
			_press(setup, id)
		var shown := Sl._roads(setup._preview.graph)
		var run: RunState = Sl.F._depart(t, game, setup)
		if run == null:
			Sl.F._close(game)
			continue
		t.eq(Sl._roads(run.map), shown, "%s：进的就是预览那张" % id)
		t.eq([Night.chosen(run), run.module_inputs.has(Sluice.INPUT), run.module_inputs.has(AtlasPerks.MAP_SEED), RuleRunModule.rule_of(run)],
			[id == "Night_2", id == "Sluice_1", id == "Atlas_2", BoardVow.NO_DROP if id == "rule_no_drop" else &""], "%s：只带上选的这一样" % id)
		var kept: Dictionary = RepeatTrip.from_save(JSON.parse_string(JSON.stringify(flow.meta.last_trip)))
		t.eq(kept.get("second", false), id == "Atlas_2", "%s：存读一遍还记着底图" % id)
		var pair2 := _open(root)
		pair2[0].flow.meta.last_trip = kept
		pair2[1].cancel()
		pair2[0].flow.new_run()
		var again = pair2[0].base()
		again.show_page(2)
		Sl._pick_chapter(again, &"clockwork_hourglass")
		t.eq([again.second_map, again.night_now(), again.sluice_price(), again.rule_now()], [id == "Atlas_2", false, 0, &""], "%s：下回默认" % id)
		Sl.F._close(pair2[0])
		Sl.F._close(game)
