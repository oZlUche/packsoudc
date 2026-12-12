## Top-bar capture probe: rich state (hp lost, money, stars, meal, level, xp), 2560x1440.
## Copy to tools/, run: xvfb-run -a godot --path . --script res://tools/capbar.gd -- outdir
extends SceneTree
const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
var d: GameDirector
var f := 0
var out := "/tmp/topbar"
var shot := -1
var steps := 0
var SHOT_WAIT := int(OS.get_environment("WAIT")) if OS.get_environment("WAIT") != "" else 60
var RES := Vector2i(int(OS.get_environment("W")), int(OS.get_environment("H"))) if OS.get_environment("W") != "" else Vector2i(2560, 1440)
var LVL := int(OS.get_environment("LVL")) if OS.get_environment("LVL") != "" else 3
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	for p in ["user://u_run.json", "user://u_meta.json", "user://u_settings.json"]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var s := FileAccess.open("user://u_settings.json", FileAccess.WRITE)
	s.store_string(JSON.stringify({"version": GameSettings.SAVE_VERSION, "language": "zh", "text_size": "medium", "ui_fades": false, "window_mode": "windowed"}))
	s.close()
	GameDirector.fades_allowed = false
func _find(suffix: String):
	for n in root.find_children("*", "", true, false):
		var sc = n.get_script()
		if sc != null and str(sc.resource_path).ends_with(suffix):
			return n
	return null
func _process(_dt: float) -> bool:
	f += 1
	if f == 2:
		d = (load(GAME) as PackedScene).instantiate()
		d.save_path = "user://u_run.json"; d.meta_path = "user://u_meta.json"; d.settings_path = "user://u_settings.json"
		root.add_child(d); current_scene = d
	if f == 6:
		DisplayServer.window_set_size(RES); root.size = RES
	if f == 20:
		d.flow.skip_prologue()
		d.flow.meta.set_flag(GameFlow.TUTORIAL_ASKED)
		d.flow.meta.set_flag(GameFlow.PROLOGUE_SKIPPED)
		Support.pass_tutorials(d.flow)
		for dd in d.flow.difficulties: dd.requires_unlock = &""
		var book = d.flow.meta.commissions
		book.formal_extractions = 5
		book.arrived["pantheon"] = 1
		book.rep["pantheon"] = 40
		d.flow.call("_go", GameFlow.Screen.SETUP)
	if f == 60:
		var st = _find("setup_screen.gd")
		d.flow.meta.pantheon_choice = &"sun"; print("GOD ", d.flow.meta.pantheon_choice)
		print("DIFF ", st.choose_difficulty(3))
		print("DEPART ", Support.depart(st), " faith ", str(d.flow.run.active_faith_id()) if d.flow.run else "")
	if f > 80 and shot < 0 and f % 10 == 0:
		_walk()
	if shot > 0 and f == shot + SHOT_WAIT:
		root.get_texture().get_image().save_png(out + "/bar_full.png")
		var img := root.get_texture().get_image()
		img.get_region(Rect2i(0, 0, RES.x, int(RES.y * 260.0 / 1440.0))).save_png(out + "/bar_strip.png")
		print("SHOT lv ", LevelModule.of(d.flow.run).level())
		var ms = _find("map_screen.gd")
		var host = ms.get("_hud_host")
		if host != null: host.visible = false
		for n in d.get_children():
			print("CHILD ", n.name, " ", n.get_class(), " vis ", str(n.visible) if n is CanvasItem else "", " ", n.get_script().resource_path if n.get_script() else "")
		for n in root.find_children("*", "GameScreen", true, false):
			if (n as Control).is_visible_in_tree(): print("VISIBLE ", n.name, " ", n.get_script().resource_path)
	if shot > 0 and f == shot + SHOT_WAIT + 10:
		root.get_texture().get_image().save_png(out + "/map_only.png")
		quit(0)
	return f > 3000
func _walk() -> void:
	var fl := d.flow
	steps += 1
	if steps > 80: print("GIVEUP ", GameFlow.Screen.keys()[fl.screen]); quit(1); return
	for c in root.find_children("*", "CoachOverlay", true, false):
		(c as CoachOverlay).next(); return
	for pp in root.find_children("*", "LevelPickPanel", true, false):
		(pp as LevelPickPanel).choose(0); return
	if fl.screen != GameFlow.Screen.MAP:
		print("SCREEN ", GameFlow.Screen.keys()[fl.screen])
		return
	var r := fl.run
	if r.phase == RunState.Phase.PICK_SPAWN:
		var ms = _find("map_screen.gd")
		print("SPAWN ", ms.pick_spawn(r.map.entry_ids[0]))
		return
	var lv := LevelModule.of(r)
	if lv != null and steps < 70 and lv.level() < LVL:
		lv.gain(40.0, &"probe")
		return
	if lv != null:
		lv.taken[String(SunCyclePerk.STARS)] = 1
		lv.god_state[SunCyclePerk.STARS_KEY] = 3
		lv.god_state_changed.emit()
	r.selected_faith = &"sun"
	r.faith_changed.emit()
	var mm := MealModule.of(r)
	if mm != null:
		mm.meal = {"probe": true}
		mm.satiety = 6
		mm.satiety_changed.emit(6)
	r.wallet.earn(137)
	r.vitality.change(-1)
	for w in root.find_children("*", "HudWidget", true, false):
		(w as HudWidget).refresh()
		if (w as HudWidget).id == &"dev_drawer":
			(w as HudWidget).visible = false     # 开发版才有的调试台箭头，给作者看的图里藏掉
	for n in root.get_children():
		if n is CanvasLayer and n.get_script() != null and str(n.get_script().resource_path).ends_with("dev_nav.gd"):
			(n as CanvasLayer).visible = false     # 开发版右上角那个回主界面的键也藏掉
	shot = f
