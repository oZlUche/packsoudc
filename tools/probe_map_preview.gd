## 探针：开局第三页的地图预览，每张图截一张（作者 12-05 改预览：沙漏画全路径、矩形框、淡化点缀、终点）
## xvfb-run godot --path . -s tools/probe_map_preview.gd -- <输出目录>
extends SceneTree
const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
var d: GameDirector
var f := 0
var out := "/tmp/map_preview"
var st
var shots: Array = []
var at := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	for p in ["user://s_run.json", "user://s_meta.json", "user://s_settings.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var s := FileAccess.open("user://s_settings.json", FileAccess.WRITE)
	s.store_string(JSON.stringify({"version": GameSettings.SAVE_VERSION, "language": "zh", "text_size": "medium", "ui_fades": false, "window_mode": "windowed"}))
	s.close()
	GameDirector.fades_allowed = false

func _process(_dt: float) -> bool:
	f += 1
	if f == 2:
		d = (load(GAME) as PackedScene).instantiate()
		d.save_path = "user://s_run.json"
		d.meta_path = "user://s_meta.json"
		d.settings_path = "user://s_settings.json"
		root.add_child(d)
		current_scene = d
	if f == 6:
		DisplayServer.window_set_size(Vector2i(1600, 900))
		root.size = Vector2i(1600, 900)
	if f == 20:
		d.flow.skip_prologue()
		d.flow.meta.set_flag(GameFlow.TUTORIAL_ASKED)
		d.flow.meta.set_flag(GameFlow.PROLOGUE_SKIPPED)
		for dd in d.flow.difficulties:
			dd.requires_unlock = &""
		Support.pass_tutorials(d.flow)
		d.flow.call("_go", GameFlow.Screen.SETUP)
	if f == 80:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and str(sc.resource_path).ends_with("setup_screen.gd"):
				st = n
				break
		st.show_page(2)
		var variants: Array = [""]
		if OS.get_environment("END_MARKS") != "":
			variants = Array(OS.get_environment("END_MARKS").split(",", false))
		for v in variants:
			for i in st._chapters.size():
				for sc in ([&"medium"] if v != "" else [&"small", &"medium", &"large"]):
					shots.append([i, sc, v])
	if f >= 100 and (f - 100) % 30 == 0:
		@warning_ignore("integer_division")
		var k := (f - 100) / 30
		if k > 0:
			var prev: Array = shots[k - 1]
			var c: ChapterDef = st._chapters[prev[0]]
			root.get_texture().get_image().save_png("%s/%s%s_%s.png" % [out, prev[2], c.id, prev[1]])
			print("SHOT ", c.id, " ", prev[1])
		if k >= shots.size():
			return true
		var sh: Array = shots[k]
		if sh[2] != "":
			MapPreview.end_mark_art = "setup/end_mark_" + sh[2]
			MapPreview.end_mark_size = 72.0 if String(sh[2]).begins_with("m") else 48.0     # 第一、二轮样张画 48
			st.preview()._redraw_marks()
		st.choose_chapter(sh[0])
		if st.scale_options().has(sh[1]):
			st.choose_scale(sh[1])
		st.preview().finish()
	return false
