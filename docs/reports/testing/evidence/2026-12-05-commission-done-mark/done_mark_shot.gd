## 委托能【完成】时左列「委托」+「剧情」挂「可完成」小图：整屏 + 左列放大裁图
extends SceneTree
const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
var d: GameDirector
var f := 0
var out := OS.get_environment("SHOT_OUT") if OS.has_environment("SHOT_OUT") else "user://done_mark"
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
		d.flow.meta.commissions.arrived["growers"] = 1
		d.flow.meta.commissions.arrived["cartographers"] = 1
		d.flow.sync_commissions()
		d.flow.call("_go", GameFlow.Screen.META)
	if f == 50:
		var ms = _find("meta_screen.gd")
		ms.show_tab("commissions")
	if f == 90:
		var img := root.get_texture().get_image()
		img.save_png(out + "/full.png")
		var ms = _find("meta_screen.gd")
		var tab: Button = ms._tab_btns["commissions"]
		var r := Rect2(tab.global_position, tab.size)
		for k in ms._comm_sub_btns:
			var b: Button = ms._comm_sub_btns[k]
			r = r.merge(Rect2(b.global_position, b.size))
		print("RECT ", r)
		var crop := img.get_region(Rect2i(r.grow(16)))
		crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_LANCZOS)
		crop.save_png(out + "/menu.png")
		quit(0)
	return f > 400
