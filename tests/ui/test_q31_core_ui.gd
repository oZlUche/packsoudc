extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Routes := preload("res://tests/run/test_q31_core.gd")
const SLOT := "q31_hover"


static func frame_hover(t: TestCase, root: Window) -> void:
	for chapter in [&"free_mode", &"clockwork_hourglass"]:
		t.begin("Q31 · 正式地图悬停 %s" % chapter)
		var paths := Support.paths(SLOT)
		Support.cleanup(SLOT)
		var game = load("res://ui/game/game.tscn").instantiate()
		game.save_path = paths.run
		game.meta_path = paths.meta
		game.settings_path = paths.settings
		root.add_child(game)
		var f: GameFlow = game.flow
		for ch in f.chapters:
			if ch.grants_unlock != &"":
				f.meta.grant_unlock(ch.grants_unlock)
		f.meta.grant_unlock(&"main:clockwork_hourglass")
		f.new_run()
		var setup = game.base()
		for i in setup._chapters.size():
			if setup._chapters[i].id == chapter:
				setup.choose_chapter(i)
		setup.set_run_seed(5)
		if Support.depart(setup) and f.run != null:
			var map = game.base()
			if f.run.phase == RunState.Phase.PICK_SPAWN:
				map.pick_spawn(f.run.map.entry_ids[0])
			Support.skip_opening_pick(map, f.run)
			t.eq(f.run.chapter.id, chapter, "选图")
			_hover(t, f, map)
		else:
			t.check(false, "正式出征")
		game.free()
		Support.cleanup(SLOT)


static func _hover(t: TestCase, f: GameFlow, map) -> void:
	var core := Routes._core(f.run)
	f.settings.node_tooltips_preview = true
	var lang := UiText.lang
	for code in ["zh", "en"]:
		UiText.lang = code
		var original := NodeTooltip.text_for(f.run, f.run.chapter, core)
		var intel := Routes._read(t, f.run, core)
		map._update_tooltip(core.id)
		var shown: String = map.tooltip_text()
		t.check(intel != "" and shown.contains(intel), "显示防御")
		t.check(Glossary.strip_bbcode(shown).contains(Glossary.strip_bbcode(original)), "保留模板")
		print("Q31 UI ", code, " ", shown)
	UiText.lang = lang
	core.state = MapNode.State.VISITED
	t.eq(Routes._read(t, f.run, core), "", "已结清")
