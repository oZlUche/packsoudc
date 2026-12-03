## 探针：截一张「系统菜单」三颗纸卷键（第一颗带键盘焦点）的图，看焦点框画成什么样。
##     godot --path . --script res://tools/probe_focus_ring.gd -- <输出.png>
extends CliTool

var _frames := 0
var _bg: Control
var _out := "user://focus_probe.png"


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	var bg := ColorRect.new()
	bg.color = Color("d8d0c0")
	bg.size = Vector2(1600, 1000)
	root.add_child(bg)
	var col := VBoxContainer.new()
	col.position = Vector2(60, 60)
	col.custom_minimum_size = Vector2(300, 0)
	col.add_theme_constant_override("separation", 12)
	bg.add_child(col)
	for t in ["返回主菜单", "设置", "百科"]:
		col.add_child(ScrollKey.make(t, func(): pass))
	_bg = bg


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		ModalFocus.open(_bg)     # run() 时还没进树，开窗要等一帧
	if _frames == 6:
		var f := root.find_children("*", "ScrollKey", true, false)[0] as Control
		print("focus: ", f.text if f is Button else str(f), " style ", f.get_theme_stylebox("focus"))
		if f != null:
			# xvfb 里窗口拿不到系统焦点，Godot 不画焦点框：照焦点框的样子在焦点键上盖一层，等于它真画出来
			var over := Panel.new()
			over.add_theme_stylebox_override("panel", f.get_theme_stylebox("focus"))
			over.position = f.global_position
			over.size = f.size
			root.add_child(over)
			# 盖层会挡住字；Button 自己是先画焦点框再写字，所以再把字照原色写回盖层上
			var lab := Label.new()
			lab.text = (f as Button).text
			lab.add_theme_font_override("font", f.get_theme_font("font"))
			lab.add_theme_font_size_override("font_size", f.get_theme_font_size("font_size"))
			lab.add_theme_color_override("font_color", f.get_theme_color("font_focus_color"))
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			over.add_child(lab)
		return false
	if _frames < 10:
		return false
	root.get_texture().get_image().save_png(_out)
	print("saved ", _out)
	finish(0)
	return true
