## 清单 170–175（12-30 夜里那轮存档和界面检查）：写盘核对长度、【今天的路】的档坏了能走、存不上不悄悄走、
## 坏掉的一局点一下就说、关窗后的方向键、空战报本换页签
extends RefCounted

const Road := preload("res://tests/run/test_road_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const ROOT := "user://test_170_slots"


static func _spoil(p: String) -> void:
	for q: String in [p, AtomicFile.prev_path(p)]:
		var f := FileAccess.open(q, FileAccess.WRITE)
		f.store_string("{坏")
		f.close()


static func run_put(t: TestCase) -> void:
	t.begin("清单 170 · 写完核对落盘长度：按字节算，汉字和空串都不误报；打不开给错误、不碰原来那份")
	var p := "user://test_170.json"
	for text: String in ["", "一局 abc", "长".repeat(5000)]:
		t.eq(AtomicFile.put(p, text), OK, "%d 字写得进" % text.length())
		t.eq(FileAccess.get_file_as_string(p), text, "一字不差")
	AtomicFile.write(p, "甲")
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(AtomicFile.tmp_path(p)))
	t.check(AtomicFile.write(p, "乙") != OK, "写不进报错")
	t.eq(FileAccess.get_file_as_string(p), "甲", "原来那份还在")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AtomicFile.tmp_path(p)))
	AtomicFile.remove(p)


static func run_road_broken(t: TestCase) -> void:
	t.begin("清单 171 · 【今天的路】的档读不出来：备份挪开，再点【继续】回营地，不会一直卡着；普通存档不动")
	var f := Road._flow()
	f.save_meta()
	f.start_road(SameRoad.DAY)
	f.save_and_quit()
	var funds := f.meta.funds
	_spoil(RoadTrip.path_of(f.save_path))
	f.continue_game()
	t.check(f.run_backup != "" and FileAccess.file_exists(f.run_backup), "坏的那份备份了")
	t.check(not AtomicFile.exists(RoadTrip.path_of(f.save_path)), "原位空了")
	t.check(f.road == null and not f.has_save(), "不再当它有一局没走完（主菜单那颗【继续】就进营地）")
	t.eq(f.meta.funds, funds, "主存档的钱没动")


static func frame_leave(t: TestCase, root: Window) -> void:
	t.begin("清单 172 · 存不上：头一次【回主菜单】留在图上说一句，再点一次才走；存得上就直接走")
	var game: GameDirector = Setup._game(root, "leave170")
	Support.pass_tutorials(game.flow)
	NodeTrial.enter(game.flow, {"kind": "search", "seed": 3})
	var f := game.flow
	f.save()
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.save_path))
	DirAccess.make_dir_absolute(tmp)
	var map: Variant = game.base()
	map.toggle_pause()
	map.leave_to_menu()
	t.check(f.run != null and f.screen != GameFlow.Screen.MAIN_MENU, "没走，这一局还在手里")
	t.check(str(NoticeLayer.history()).contains(UiText.t("map.leave_unsaved")), "说了那一句")
	map.leave_to_menu()
	t.eq(f.screen, GameFlow.Screen.MAIN_MENU, "再点一次就走")
	DirAccess.remove_absolute(tmp)
	f.continue_game()
	map = game.base()
	map.toggle_pause()
	map.leave_to_menu()
	t.eq(f.screen, GameFlow.Screen.MAIN_MENU, "存得上：一次就走")
	game.free()


static func frame_broken_run(t: TestCase, root: Window) -> void:
	t.begin("清单 173 · 一局的档读不出来：点一下【继续】，主菜单当场把备份的事说出来")
	var game: GameDirector = Setup._game(root, "broken170")
	Support.pass_tutorials(game.flow)
	var f := game.flow
	f.slots = SaveSlots.new(ROOT)
	f.slots.remove(1)
	f.use_slot(1)
	Support.pass_tutorials(f)
	f.save_meta()
	NodeTrial.enter(f, {"kind": "search", "seed": 3})
	f.save()
	f.to_main_menu()
	_spoil(f.slots.run_path(1))
	var menu: Variant = game.base()
	var before: int = menu.notices().get_child_count()
	(menu.lines()[0] as Button).pressed.emit()
	t.eq(f.screen, GameFlow.Screen.MAIN_MENU, "还在主菜单")
	t.check(f.run_backup != "", "备份了")
	t.check(game.base().notices().get_child_count() > before, "多了一句")
	f.slots.remove(1)
	game.free()


static func frame_keys(t: TestCase, root: Window) -> void:
	t.begin("清单 174、175 · 停着的键没了以后按方向键不报错；空战报本换页签不报错")
	var walk := KeyWalk.new()
	root.add_child(walk)
	var gone := Button.new()
	walk.target = gone
	gone.free()
	var ev := InputEventKey.new()
	ev.keycode = KEY_RIGHT
	ev.pressed = true
	walk._do(ev, root)
	t.check(walk.target == null or is_instance_valid(walk.target), "不再指着没了的键")
	walk.free()
	var game: GameDirector = Setup._game(root, "book170")
	Support.pass_tutorials(game.flow)
	NodeTrial.enter(game.flow, {"kind": "search", "seed": 3})
	var book := ReplayBookScreen.new()
	book.flow = game.flow
	root.add_child(book)
	book.open({})
	for id: StringName in ReplayBookScreen.VIEWS:
		book.show_view(id)
		t.eq(book.shown_view, id, "换到 %s" % id)
	book.free()
	game.free()
