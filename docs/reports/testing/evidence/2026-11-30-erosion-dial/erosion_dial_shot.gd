extends SceneTree
const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
var d: GameDirector
var f := 0
var out := OS.get_environment("SHOT_OUT") if OS.has_environment("SHOT_OUT") else "user://erosion_dial"
var shot := -1
var steps := 0
var bf := -1
func _initialize() -> void:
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
		DisplayServer.window_set_size(Vector2i(1600, 900)); root.size = Vector2i(1600, 900)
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
		print("GOD ", st.choose_god(&"brute"))
		print("DIFF ", st.choose_difficulty(3))
		print("DEPART ", Support.depart(st))
		print("FAITH ", d.flow.run.selected_faith, " ", d.flow.run.active_faith_id())
	if f > 80 and shot < 0 and f % 10 == 0:
		_walk2()
	# 三个时刻：刚开局 / 推进过一层且快到下一层（闪）/ 全图。每张都把日晷悬浮窗打开
	if shot > 0 and f in [shot + 40, shot + 60, shot + 80]:
		var e = d.flow.run.travel.erosion
		var cd = _find("countdown_widget.gd")
		var k: int = (f - shot - 40) / 20
		if k == 1:
			d.flow.run.travel.clock.total = e.next_at_action
			e.on_action(d.flow.run.travel.clock, d.flow.run.map)
			d.flow.run.travel.clock.total = e.next_at_action - 2
		elif k == 2:
			e.eroded_bands = e.max_band
		cd.refresh()
		cd.open_tip()
		print("EROSION ", k, " left ", e.actions_left(), " marks ", cd.erosion_marks(), " tip ", cd.tip_plain().replace("\n", " | "))
	if shot > 0 and f in [shot + 50, shot + 70, shot + 90]:
		root.get_texture().get_image().save_png("%s/dial_%d.png" % [out, (f - shot - 50) / 20])
	if shot > 0 and f == shot + 95:
		print("SHOT")
		quit(0)
	return f > 2000


func _walk2() -> void:
	var fl := d.flow
	var r := fl.run
	steps += 1
	if steps > 60: print("GIVEUP"); quit(1); return
	for c in root.find_children("*", "CoachOverlay", true, false):
		(c as CoachOverlay).next(); return
	if fl.screen == GameFlow.Screen.MAP:
		var lm = LevelModule.of(r)
		for pp in root.find_children("*", "LevelPickPanel", true, false):
			(pp as LevelPickPanel).choose(0); return
		if lm != null and lm.pending() > 0:
			return
		if r.phase == RunState.Phase.PICK_SPAWN:
			fl.pick_spawn(r.map.entry_ids[0]); return
		if lm != null: lm.gain(6.0, &"probe")
		shot = f
	elif fl.screen == GameFlow.Screen.EVENT:
		if bool(fl.last_payload.get("briefing", false)): fl.close_briefing()
		else: fl.resume()
	else:
		print("S ", GameFlow.Screen.keys()[fl.screen])
