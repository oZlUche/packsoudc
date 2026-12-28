## 羊皮纸底的样板页：从小纸签到整页，几种大小排在一起看（接缝、毛边、装饰有没有压着字）
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/parchment_shot.gd -- <输出目录> <torn|page|stitched>
extends SceneTree


func _initialize() -> void:
	_go()


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	await process_frame
	root.theme = UiTheme.current()
	var back := ColorRect.new()
	back.color = Color("5b4a3a")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	for spec: Array in [[Rect2(30, 30, 310, 420), 24], [Rect2(370, 30, 700, 420), 34], [Rect2(1100, 30, 460, 200), 22], [Rect2(1100, 260, 460, 120), 14],
			[Rect2(1100, 410, 220, 40), 6], [Rect2(1350, 410, 130, 30), 4], [Rect2(30, 480, 1040, 490), 40], [Rect2(1100, 480, 110, 490), 12],
			[Rect2(1240, 480, 320, 60), 10], [Rect2(1240, 570, 180, 180), 24], [Rect2(1450, 570, 110, 110), 10], [Rect2(1240, 780, 320, 190), 14]]:
		var r: Rect2 = spec[0]
		var m: int = spec[1]
		var p := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, m, m, m, m)
		(p.get_theme_stylebox("panel") as ParchmentStyle).trim = StringName(a[1])
		p.position = r.position
		p.size = r.size
		back.add_child(p)
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png("%s/sheet_%s.png" % [a[0], a[1]])
	quit()
