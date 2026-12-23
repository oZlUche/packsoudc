extends SceneTree
## P04-4（A9）战后事实截图：真实对局 → 跳到底 → 底栏事实 → 点第一条 → 回放簿筛到证据。
## 探针把玩家基线改成耐力 30、不回（逼出「耐力不够」），其余走正式流程。
## xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p04/facts_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
var KIT: Array[StringName] = [&"bag_leather", &"bag_leather", &"bag_leather", &"riposte_buckler", &"vanguard_greatsword", &"shortsword", &"flame_fang"]
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _game: Node
var _flow: GameFlow
var _screen: Node = null


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: lang = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p04_facts_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		var c = NodeScreens._content()
		var kit: LoadoutDef = NodeScreens._kit(c)
		Support.cleanup("shotp04f")
		_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
		_game.save_path = String(Support.paths("shotp04f")["run"])
		_game.meta_path = String(Support.paths("shotp04f")["meta"])
		_game.settings_path = String(Support.paths("shotp04f")["settings"])
		root.add_child(_game)
		UiText.lang = lang
		_flow = _game.flow
		_flow.chapters = [c.chapter] as Array[ChapterDef]
		var base := CombatantBaseline.with_hp(400.0)
		base.base_stats["max_stamina"] = 30.0
		base.base_stats["regen_stamina"] = 0.0
		_flow.player_baseline = base
		kit = kit.duplicate()
		kit.items = KIT as Array[StringName]
		var found: Dictionary = NodeScreens._seed_with(c, &"battle", kit.items)
		var run := _flow.begin(c.chapter, kit, int(found.get("seed", 1)))
		_flow.slots = SaveSlots.new("user://shotp04f_slots")
		_flow.slot = 1
		_flow.meta.note_reactions(["fire_bleed"])
		if not _flow.characters.is_empty():
			run.set_character(_flow.characters[0])
		_flow.pick_spawn(int(found.get("entry", run.map.entry_ids[0])))
		print("step ", _flow.step_to(int(found["next"])))
	if _f == 30:
		print("start ", _game.overlay().start_battle())
	if _f == 40:
		_screen = _game.overlay()
		var v: BattleView = _screen._view
		v.skip_to_end()
	if _f == 60:
		shot("end")
		var v: BattleView = _screen._view
		var box := v.facts_box()
		print("FACTS ", str(box.facts()) if box != null else "none")
		if box != null:
			for b in box.buttons():
				var r := b.get_global_rect()
				print("ROW '%s' rect=%s clipped=%s" % [b.text, r, b.get_combined_minimum_size().x > b.size.x + 0.5])
	if _f == 70:
		var v: BattleView = _screen._view
		var box := v.facts_box()
		if box != null and not box.buttons().is_empty():
			box.buttons()[0].pressed.emit()
	if _f == 90:
		shot("book")
		var book: ReplayBookScreen = _game.replays()
		if book != null:
			print("BOOK FACTS ", book.facts_box().facts())
			print("BOOK SHOWN ", book.shown_lines().slice(0, 3))
			print("BOOK NOW ", book.view.now())
	if _f == 100:
		Support.cleanup("shotp04f")
		quit(0)
		return true
	return false
