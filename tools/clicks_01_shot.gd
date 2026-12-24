## CLICKS-01 截图：搜索屏、战利品、事件结果页上的新键
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/clicks_01_shot.gd -- <目录> zh|en [字号]
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "clicks_01_shot"
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go.call_deferred(StringName(a[2]) if a.size() > 2 else &"medium")


func _shot(name: String, frames := 60) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _ready_for(game: Node) -> void:
	for i in 400:     # 棋子走到、落地了才开那一屏
		if game._overlay != null and game.held_screen().is_empty():
			return
		await process_frame


func _go(size: StringName) -> void:
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	f.settings.text_size = size
	UiText.apply(f.settings)
	UiText.lang = _lang
	S.pass_tutorials(f)
	NodeTrial.enter(f, {"kind": "search", "seed": 3})
	UiText.lang = _lang
	await _ready_for(game)
	game._overlay.choose(0)
	await _shot("search", 200)
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "seed": 3})
	UiText.lang = _lang
	await _ready_for(game)
	f.run.events.smite_pending_battle()
	f._flush()
	if f.screen == GameFlow.Screen.BATTLE:
		f.resume()
	await _shot("loot", 200)
	NodeTrial.enter(f, {"kind": "event", "id": "event_supply_bundle", "seed": 3})
	UiText.lang = _lang
	await _ready_for(game)
	game._overlay.choose(0)
	await _shot("result", 90)
	f.meta.set_flag(&"brief_search_done")
	NodeTrial.enter(f, {"kind": "search", "seed": 3, "finds": "salve/salve/salve/salve/salve"})
	UiText.lang = _lang
	await _ready_for(game)
	game._overlay.choose(0)
	for i in 9:
		var key: Button = game._overlay.find_child("QuickAgain", true, false) if game._overlay != null else null
		if key != null:
			key.pressed.emit()
	if game._overlay != null and f.screen == GameFlow.Screen.SEARCH:
		game._overlay.close_search()
	await _shot("brief", 60)
	NodeTrial.leave(f)
	quit()
