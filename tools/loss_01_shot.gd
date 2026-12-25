## LOSS-01 截图：战败结算的【看看这一场】、回放、出力、等耐力各一张、拖到一半、没有对手棋盘的一场
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 --script res://tools/loss_01_shot.gd -- <目录> zh|en small|medium|large
extends SceneTree

const T := preload("res://tests/ui/test_loss_01.gd")
var _dir := "/tmp"
var _tail := "zh_large"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_tail = a[1] + "_" + a[2]
	_go.call_deferred(a[1], a[2])


func _shot(name: String, frames := 20) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _tail])


func _go(lang: String, size: String) -> void:
	UiText.lang = lang
	var game := T.fight(root, 90.0)
	UiText.lang = lang
	UiTheme.set_text_size(StringName(size))
	var f: GameFlow = game.flow
	NodeTrial.play(f)
	await _shot("result", 90)
	var page: Node = root.find_children("RecapKey", "", true, false)[0]
	while not page is GameScreen:
		page = page.get_parent()
	page.recap_key.pressed.emit()
	var book: ReplayBookScreen = game.replays()
	for id in ReplayBookScreen.VIEWS:
		book.show_view(id)
		await _shot(String(id))
	book.show_view(FightRecap.POWER)
	book.view.seek(StatMath.to_float(book.recap.duration) * 0.5)
	await _shot("half")
	T.done(game)
	quit()
