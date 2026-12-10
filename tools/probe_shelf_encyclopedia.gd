## 探针：书架第五格百科（作者 12-10「把百科加到书架里」）—— 书架页一张、点开百科一张
## xvfb-run godot --path . -s tools/probe_shelf_encyclopedia.gd -- <输出目录>
extends SceneTree
const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
var d: GameDirector
var f := 0
var out := "/tmp/shelf_encyclopedia"
var ms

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
		Support.pass_tutorials(d.flow)
		d.flow.call("_go", GameFlow.Screen.META)
	if f == 80:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and str(sc.resource_path).ends_with("meta_screen.gd"):
				ms = n
				break
		ms.toggle_tab("shelf")
	if f == 110:
		root.get_texture().get_image().save_png(out + "/1-书架.png")
		ms.open_shelf("encyclopedia")
	if f == 140:
		root.get_texture().get_image().save_png(out + "/2-点开百科.png")
		return true
	return false
