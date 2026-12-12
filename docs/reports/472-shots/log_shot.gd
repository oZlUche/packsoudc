extends SceneTree
## 472: current battle log (战记) mid-battle + end, and dump every narrator line.
## xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://docs/reports/472-shots/log_shot.gd -- <outdir>
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const EXTRA := ["flame_fang", "festering_blade"]
## 435 follow-up: KIT=2 = the author's poison + lightning daggers (reactions that do no damage)
var KIT: Array[StringName] = [&"bag_leather", &"bag_leather", &"bag_leather", &"shortsword", &"flame_fang", &"festering_blade"]
var out := ""
var _f := 0
var _game: Node
var _flow: GameFlow
var _shots := 0
var _screen: Node = null


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1 and a[1] == "3":
		KIT.assign([&"bag_leather", &"bag_leather", &"bag_leather", &"flame_fang", &"permafrost_marrow", &"festering_blade", &"poisoned_knife", &"shortsword"])
	if a.size() > 1 and a[1] == "2":
		KIT.assign([&"bag_leather", &"bag_leather", &"bag_leather", &"poisoned_knife", &"poisoned_knife", &"thunder_plume", &"steel_twin_blades", &"bonefang_dagger"])
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false


func shot(n: String) -> void:
	_shots += 1
	root.get_texture().get_image().save_png("%s/m472_%02d_%s.png" % [out, _shots, n])
	print("SHOT ", n)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		var c = NodeScreens._content()
		var kit: LoadoutDef = NodeScreens._kit(c)
		Support.cleanup("shot472")
		_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
		_game.save_path = String(Support.paths("shot472")["run"])
		_game.meta_path = String(Support.paths("shot472")["meta"])
		_game.settings_path = String(Support.paths("shot472")["settings"])
		root.add_child(_game)
		_flow = _game.flow
		_flow.chapters = [c.chapter] as Array[ChapterDef]
		_flow.player_baseline = CombatantBaseline.with_hp(400.0)
		kit = kit.duplicate()
		kit.items = KIT as Array[StringName]
		var found: Dictionary = NodeScreens._seed_with(c, &"battle", kit.items)
		var run := _flow.begin(c.chapter, kit, int(found.get("seed", 1)))
		_flow.slots = SaveSlots.new("user://shot472_slots")
		_flow.slot = 1
		_flow.meta.note_reactions(["fire_bleed"])     # skip the first-reaction explainer so the shot is not dimmed
		if not _flow.characters.is_empty():
			run.set_character(_flow.characters[0])     # 472: a real character name instead of the 「我」 fallback
		_flow.pick_spawn(int(found.get("entry", run.map.entry_ids[0])))
		print("step ", _flow.step_to(int(found["next"])))
	if _f == 30:
		var pre = _game.overlay()
		if OS.get_environment("ENEMY") != "":
			(_flow.run.events.pending_battle["content"] as Dictionary)["enemy"] = OS.get_environment("ENEMY")
		if OS.get_environment("EITEMS") != "":
			var c2 := _flow.run.events.pending_battle["content"] as Dictionary
			var list: Array = []
			for id in OS.get_environment("EITEMS").split(","):
				list.append({"id": id})
			c2["items"] = list
			c2.erase("groups")
			c2["board"] = [6, 5]
		print("start ", pre.start_battle())
	if _f == 40:
		_screen = _game.overlay()
		var v: BattleView = _screen._view
		v.set_speed(1.0)
	if _f == 40 + 60 * 1:
		shot("mid")
	if _f == 40 + 60 * 9:
		var v: BattleView = _screen._view
		v.skip_to_end()
	if _f == 40 + 60 * 9 + 20:
		shot("end")
		var v: BattleView = _screen._view
		for l in v.log_lines():
			print("LINE side=%d t=%.1f g=%d | %s" % [int(l.get("side", -1)), float(l.get("time", 0)) / 10.0, int(l.get("group", 0)), BattleNarrator.plain(l)])
	if _f == 40 + 60 * 9 + 30:
		var key: IconButton = _screen.book_button()
		print("BOOK KEY ", key != null)
		if key != null:
			key.pressed.emit()
	if _f == 40 + 60 * 9 + 45:
		shot("book")
		var book: ReplayBookScreen = _game.replays()
		if book != null:
			for l in book.view.log_lines():
				if int(l["side"]) == 0 and int(l["uid"]) > 0:
					book.set_item(0, int(l["uid"]))
					break
			book.jump_to_shown(2)
	if _f == 40 + 60 * 9 + 60:
		shot("book_item")
		_game.close_replays()
		_screen.proceed()
	if _f == 40 + 60 * 9 + 90:
		shot("map_topbar")
		Support.cleanup("shot472")
		quit(0)
		return true
	return false
