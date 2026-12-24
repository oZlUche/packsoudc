## RETURN-01 截图：结算第二页的【收拾】键、单子、选了卖和炼、仓库放不下、做完的小结。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/return_01_shot.gd -- <输出目录> <zh|en>
extends SceneTree

const Ui := preload("res://tests/ui/test_return_01_ui.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames: int = 40) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _press(id: String, under: Node) -> void:
	(under.find_child(id, true, false) as Button).pressed.emit()


func _go() -> void:
	await process_frame
	UiText.lang = _lang
	var game: Node = Ui.come_home(root, 8)
	UiText.lang = _lang
	var page: Node = game.base()
	page.to_step(2)
	await _shot("page", 60)
	_press("HomeKey", page)
	await _shot("sheet")
	var sheet: Control = page.home_sheet()
	_press("Way_sell", sheet.find_child("Pile_treasure", true, false))
	_press("Way_dust", sheet.find_child("Pile_material", true, false))
	for b: Button in sheet.find_children("Way_*", "Button", true, false):
		if b.name in ["Way_sell", "Way_dust"] and str(b.get_parent().get_parent().name) in ["Pile_treasure" if b.name == "Way_sell" else "Pile_material"]:
			b.button_pressed = true
	await _shot("picked")
	var meta: MetaState = game.flow.meta
	var fill: Array[int] = []
	while true:
		var it := ItemInstance.create(game.flow.items.get_def(&"copper_ore"), 0)
		it.uid = meta.allocate_uid()
		if not meta.warehouse.try_add(it, true):
			break
		fill.append(it.uid)
	_press("HomeGo", sheet)
	await _shot("full")
	for uid in fill:
		meta.warehouse.remove(uid)
	_press("HomeGo", sheet)
	await _shot("done")
	quit()
