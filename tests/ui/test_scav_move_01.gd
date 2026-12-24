## SCAV-MOVE-01：地图屏上从【拆分】走到移完
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Guard := preload("res://tests/ui/test_q115_guardian_rack.gd")
const Core := preload("res://tests/run/test_scav_move_01.gd")
const PREFIX := "scav_move_01"


## 拾荒者站在地图上，带着【拆东补西】和一级【物尽其用】，包里一把弯刀、一柄战斧，都带词条；返回那一屏
static func open_map(game: Variant) -> Variant:
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	s.choose_character(s._characters.find(f.character_of(&"scavenger")))
	s.choose_preset(-1)
	s.show_page(2)
	s.choose_scale(&"small")
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not S.depart(s):
		return null
	S.skip_opening_pick(game.base(), f.run)
	Guard._finish_map(game)
	LevelModule.of(f.run).taken["card_scavenger_transfer"] = 1
	LevelModule.of(f.run).taken["card_scavenger_retain"] = 1
	for it: ItemInstance in f.run.board.items():
		if not it.def.is_bag and not it.is_pinned():
			f.run.board.remove(it.uid)
	for i in 2:
		f.run.board.try_add(ItemInstance.create(f.run.items.get_def(&"bag_leather")))
	return game.base()


static func find(m: Variant, part: String) -> Button:
	for b: Button in m._confirm.find_children("*", "Button", true, false):
		if b.text.contains(part):
			return b
	return null


static func frame_flow(t: TestCase, root: Window) -> void:
	t.begin("SCAV-MOVE-01 · 从拆分一路点到移完")
	S.cleanup(PREFIX)
	var game: Variant = Setup._game(root, PREFIX, false)
	var m: Variant = open_map(game)
	if m == null:
		t.check(false, "出得去")
	else:
		var r: RunState = game.flow.run
		var to := Core._put(r, &"scimitar")
		var from := Core._put(r, &"battle_axe", ["flat"])
		t.check(r.board.get_item(from.uid) != null and r.board.get_item(to.uid) != null, "两件都放得下")
		m._role_menu()
		var open := find(m, UiText.t("move.open").get_slice("·", 1).strip_edges())
		t.check(open != null, "拆分里有「取词条」")
		if open != null:
			open.pressed.emit()
			var row := find(m, "→")
			t.check(row != null, "写着数值从多少到多少")
			t.check(r.board.get_item(from.uid) != null, "只是看，还没动")
			if row != null:
				row.pressed.emit()
				t.check(r.board.get_item(from.uid) == null and not MovedAffix.of(to).is_empty(), "点了就移")
				t.check(BuildTip.rows(to, r.board).any(func(x: Dictionary) -> bool: return x["layer"] == BuildTip.RUN and String(x["text"]).contains("+")), "悬停里写在「本局」下面")
				t.check(game.flow.save_and_quit() and game.flow.continue_run(), "存档再继续")
				t.check(not MovedAffix.of(game.flow.run.board.get_item(to.uid)).is_empty(), "读档后还在")
	game.free()
	S.cleanup(PREFIX)
