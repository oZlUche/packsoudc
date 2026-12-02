extends SceneTree
## v10.52 P3：正式档中文、切片档英文时，真实启动场景（带 --profile=slice）启动页用哪种语言
var _f := 0
var _b: Node = null
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://slice"))
	var a := FileAccess.open("user://settings.json", FileAccess.WRITE); a.store_string('{"version":1,"language":"zh","text_size":"normal"}'); a.close()
	var b := FileAccess.open("user://slice/settings.json", FileAccess.WRITE); b.store_string('{"version":1,"language":"en","text_size":"normal"}'); b.close()
	print("BT1052 命令行参数 %s" % str(OS.get_cmdline_user_args()))
	var bs = load("res://ui/boot.gd")
	print("BT1052 settings_file(切片)=%s settings_file(正式)=%s" % [bs.settings_file(true), bs.settings_file(false)])
	process_frame.connect(_tick)
func _tick() -> void:
	_f += 1
	if _f == 2:
		_b = (load("res://ui/boot.tscn") as PackedScene).instantiate()
		root.add_child(_b)
	if _f == 20 and _b != null:
		print("BT1052 启动页语言 = %s" % str(_b.get("lang")))
		var out := OS.get_cmdline_user_args()
		var dir := ""
		for x in out: if x.begins_with("/"): dir = x
		if dir != "": root.get_texture().get_image().save_png(dir + "/boot.png")
		quit(0)
