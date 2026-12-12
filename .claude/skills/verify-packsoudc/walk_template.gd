## verify-packsoudc 的走查模板。复制到 docs/reports/testing/evidence/<日期>-<主题>/ 再改 exercise()，用 run.sh 跑。
## 存档全写进 user://verify-*，run.sh 给了一次性的 XDG_DATA_HOME，不碰作者存档。
## 截图放在环境变量 VERIFY_SHOTS 指的目录；最后一行打印 VERIFY_OK，退出码 0 = 走通。
extends SceneTree

var game: Node = null
var flow: GameFlow = null


func _initialize() -> void:
	exercise.call_deferred()


## 等界面排版、淡入淡出走完。截图会落后一帧，所以多等几帧。
func settle(frames: int = 12) -> void:
	for i in frames:
		await process_frame


func capture(label: String) -> void:
	await settle()
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("VERIFY_SHOTS").path_join(label + ".png")
	var err := root.get_texture().get_image().save_png(path)
	print("VERIFY_SHOT ", path, " ", root.size, " err=", err)


## 像玩家一样点控件的中心：先移动再按下、松开，走真实的输入路径。
func click(control: Control) -> void:
	var pos := control.get_global_transform_with_canvas() * (control.size / 2)
	var move := InputEventMouseMotion.new()
	move.position = pos
	root.push_input(move, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = down
		root.push_input(event, true)
	await settle()


func press_key(keycode: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.pressed = down
		root.push_input(event, true)
	await settle()


## 失败就打印原因并以 1 退出，后面的步骤不再跑。
func expect(ok: bool, what: String) -> bool:
	print("VERIFY_CHECK ", "ok " if ok else "FAIL ", what)
	if not ok:
		quit(1)
	return ok


## 用一次性的设置、存档路径启动主界面。
func boot(language: String = "zh") -> void:
	var settings := GameSettings.new()
	settings.language = language
	settings.save_to("user://verify-settings.json")
	game = load("res://ui/game/game.tscn").instantiate()
	game.settings_path = "user://verify-settings.json"
	game.save_path = "user://verify-run.json"
	game.meta_path = "user://verify-meta.json"
	root.add_child(game)
	flow = game.flow


## 默认示例：新游戏 → 跳过教程 → 出征准备三页。改这里做别的功能。
func exercise() -> void:
	boot()
	flow.start_new_game()
	flow.choose_event(0)
	await capture("01-tutorial-ask")
	if not expect(game.base().tutorial_ask_open(), "新游戏后弹出教程询问"):
		return
	game.base().decline_tutorial()
	flow.new_run()
	var setup = game.base()
	await capture("02-character")
	if not expect(setup.next_page(), "角色页 → 装备页"):
		return
	await capture("03-kit")
	if not expect(setup.next_page(), "装备页 → 地图页"):
		return
	await capture("04-map")
	print("VERIFY_OK")
	quit(0)
