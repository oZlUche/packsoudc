## 界面统一的样板页截图：四种按钮的各个状态、标题牌、字号阶梯，摆在五种底上。
##     xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/ui_kit_sheet_shot.gd -- <输出文件.png>
extends SceneTree

const BASES := [
	[UiKit.STONE, Color("d9d5cb"), "石"], [UiKit.WOOD, Color("6f4a2a"), "木"], [UiKit.LEATHER, Color("6e3526"), "皮"],
	[UiKit.PAPER, Color("dccb9f"), "纸"], [UiKit.DARK, Color("2f2a25"), "深底"]]


func _initialize() -> void:
	_go(OS.get_cmdline_user_args()[0])


func _go(out: String) -> void:
	await process_frame
	UiTheme.install()
	var bg := ColorRect.new()
	bg.color = Color("1c1814")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var row := UiTheme.hbox(12)
	row.position = Vector2(20, 20)
	bg.add_child(row)
	for base in BASES:
		row.add_child(_column(base[0], base[1], base[2]))
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(out)
	print("SHOT ", out)
	quit()


func _column(material: StringName, color: Color, title: String) -> Control:
	var light: bool = (UiKit.MATERIALS[material][1] as Color) == UiKit.INK
	var p := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", box)
	p.custom_minimum_size = Vector2(300, 860)
	UiTheme.set_tone(p, UiTheme.TONE_LIGHT if light else UiTheme.TONE_DARK)
	var v := UiTheme.vbox(12)
	p.add_child(v)
	var none := Callable()
	if material == UiKit.STONE:
		v.add_child(_left(StoneKit.tag(title + "刻题额", UiKit.SIZE_NAME)))
	elif material == UiKit.DARK:
		v.add_child(_left(UiKit.plate("铜名牌", UiKit.BRONZE_PLATE)))
	else:
		v.add_child(_left(UiKit.plate(title + "牌", material)))
	v.add_child(_left(UiKit.primary("确认拜访", none)))
	if material != UiKit.DARK:
		var keys := UiTheme.hbox(8)
		keys.add_child(UiKit.secondary("免费试摆", none, material))
		var off := UiKit.secondary("不可用", none, material)
		off.disabled = true
		keys.add_child(off)
		v.add_child(keys)
	v.add_child(_left(UiKit.primary("放弃本局", none, true)))
	var small := UiTheme.hbox(8)
	for word in ["筛选", "一键收获"]:
		small.add_child(UiKit.small(word, none, not light))
	v.add_child(small)
	var knobs := UiTheme.hbox(8)
	for word in ["◂", "▸", "？"]:
		knobs.add_child(UiKit.knob(word, none))
	v.add_child(knobs)
	for pair in [[UiKit.LABEL_TITLE, "万神院"], [UiKit.LABEL_SUBTITLE, "核心机制"], [UiKit.LABEL_NAME, "大地之神"],
			[UiKit.LABEL_BODY, "边缘贴近棋盘边界"], [UiKit.LABEL_NOTE, "声望 75 开放"], [UiKit.LABEL_BIG, "2997"], [UiKit.LABEL_READOUT, "3 / 6"]]:
		v.add_child(UiKit.label(pair[1], pair[0]))
	return p


func _left(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return c
