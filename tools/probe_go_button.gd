## 探针：开局第三页右下【出发】放大的几档样图（作者 12-05「出征/开始探索的按钮再放大一些，要更加醒目」）
## xvfb-run godot --path . -s tools/probe_go_button.gd -- <输出目录>
extends SceneTree
const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
## [名字, 宽, 高, 字号]
## 作者 12-06「按钮太宽了，调整比例再加高」：第二轮窄而高
const SIZES := [["now", 280, 84, 40], ["A2", 250, 110, 50], ["B2", 270, 130, 56], ["C2", 290, 150, 64]]
## 作者 12-06 01:00「出发按最大那个来，返回改成同高的左三角竖框」：[名字, 返回宽, 三角下面写不写字（"" / "h" 横 / "v" 竖）]
const BACKS := [["R1", 96, ""], ["R2", 96, "v"], ["R3", 128, "h"]]
var d: GameDirector
var f := 0
var out := "/tmp/go_button"
var st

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
		d.flow.call("_go", GameFlow.Screen.SETUP)
	if f == 80:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and str(sc.resource_path).ends_with("setup_screen.gd"):
				st = n
				break
		st.show_page(2)
		st.choose_chapter(0)
		st.preview().finish()
	if f == 100:
		st.pick_spawn(st.preview().entry_ids()[0])
	if f >= 120 and (f - 120) % 20 == 0:
		@warning_ignore("integer_division")
		var k := (f - 120) / 20
		if k > 0:
			root.get_texture().get_image().save_png("%s/%s.png" % [out, BACKS[k - 1][0]])
			print("SHOT ", BACKS[k - 1][0])
		if k >= BACKS.size():
			return true
		var sz: Array = SIZES[3]
		var b: Button = st.get("_enter_btn")
		b.custom_minimum_size = Vector2(sz[1], sz[2])
		b.add_theme_font_size_override("font_size", sz[3])
		(st.get("_why") as Label).custom_minimum_size.x = sz[1]
		var bk: Array = BACKS[k]
		var back: Button = st.get("_back_btn")
		back.text = ""
		back.custom_minimum_size = Vector2(bk[1], sz[2])
		back.size = back.custom_minimum_size
		for c in back.get_children():
			if c.name == "Tri":
				c.free()
		var tri := Control.new()
		tri.name = "Tri"
		tri.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tri.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var mode: String = bk[2]
		tri.draw.connect(func():
			var w := tri.size.x
			var h := tri.size.y
			var cy := h * (0.5 if mode == "" else (0.3 if mode == "v" else 0.36))
			var r := 22.0
			var pts := PackedVector2Array([Vector2(w * 0.5 - r * 0.9, cy), Vector2(w * 0.5 + r * 0.6, cy - r), Vector2(w * 0.5 + r * 0.6, cy + r)])
			tri.draw_colored_polygon(pts, Color("2a1d14"))
			var font := tri.get_theme_default_font()
			if mode == "h":
				tri.draw_string(font, Vector2(0, h * 0.74), "返回", HORIZONTAL_ALIGNMENT_CENTER, w, 26, Color("2a1d14"))
			elif mode == "v":
				tri.draw_string(font, Vector2(0, h * 0.66), "返", HORIZONTAL_ALIGNMENT_CENTER, w, 24, Color("2a1d14"))
				tri.draw_string(font, Vector2(0, h * 0.86), "回", HORIZONTAL_ALIGNMENT_CENTER, w, 24, Color("2a1d14"))
		)
		back.add_child(tri)
	return false
