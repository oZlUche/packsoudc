## verify-packsoudc 各专项走查的公共底座：启动、等待、点击、截图、断言。
## 专项脚本写 `extends "res://.claude/skills/verify-packsoudc/walks/_base.gd"`，覆写 exercise()。
## 存档全写进 user://verify-*，run.sh 给了一次性的 XDG_DATA_HOME，不碰作者存档。
## 截图放在环境变量 VERIFY_SHOTS 指的目录；走通时打印 VERIFY_OK，退出码 0。
extends SceneTree

const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")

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


## 专项脚本覆写这里
func exercise() -> void:
	print("VERIFY_CHECK FAIL 没有覆写 exercise()")
	quit(1)


func done() -> void:
	print("VERIFY_OK")
	quit(0)


## 跳过新游戏开头：直接用自由模式内容和固定种子开一局，出生点旁边就有 node_type 类型的点（测试用的同一套助手）。
## 返回 {seed, entry, next}；地图屏已打开、出生点已选好。这是「出征准备」之后的捷径，出征准备本身见 setup.gd。
func boot_run(node_type: StringName = &"battle", hp: float = 0.0) -> Dictionary:
	GameDirector.fades_allowed = false
	GameDirector.preloads_allowed = false
	boot()
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, node_type, kit.items)
	if found.is_empty():
		expect(false, "找到出生点旁边有 %s 的种子" % node_type)
		return {}
	if hp > 0.0:
		flow.player_baseline = CombatantBaseline.with_hp(hp)
	flow.chapters = [c.chapter] as Array[ChapterDef]
	Support.pass_tutorials(flow)
	flow.begin(c.chapter, kit, int(found["seed"]), [] as Array[int], null)
	await settle(20)
	var map = game.base()
	map.pick_spawn(int(found["entry"]))
	await settle()
	print("VERIFY_INFO seed=", found["seed"], " entry=", found["entry"], " next=", found["next"])
	return found


## 当前叠在最上面的屏（战前、战斗、战利品……），没有就 null
func overlay_screen() -> int:
	var ov = game.overlay()
	return ov.screen if ov != null else -1
