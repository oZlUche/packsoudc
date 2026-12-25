extends SceneTree
## 局内几处界面的截图（升级、节点事件、结算、战斗、回放），一次一种，直接进那个环节（[NodeTrial]），不跑整局：
##     xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/run_screens_shot.gd -- <输出目录> <要截的，用 , 隔开> [zh|en]
## 存档写在自己的一份里

const PREFIX := "user://run_screens_shot"
const SIZE := Vector2i(1600, 900)
var out := ""
var game: Node = null
var flow: GameFlow = null


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	if args.size() > 2:
		UiText.lang = args[2]
	var text := OS.get_environment("PACKSDC_TEXT_SIZE")
	if text != "":
		UiTheme.pinned_text_size = StringName(text)
		UiTheme.set_text_size(StringName(text))
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	_go.call_deferred(args[1].split(","))


func _go(names: PackedStringArray) -> void:
	for n in names:
		await call("_" + n)
	quit()


func _wait(k: int) -> void:
	for i in k:
		await process_frame


func _shot(name: String, k := 20) -> void:
	await _wait(k)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.9)
	print("SHOT ", name)


## 开一次试用，人站在那个点上（教程都算看过）
func _enter(spec: Dictionary) -> void:
	if game != null:
		game.queue_free()
		await _wait(2)
	for path in ["_run.json", "_meta.json", "_settings.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PREFIX + path))
	game = load("res://ui/game/game.tscn").instantiate()
	game.save_path = PREFIX + "_run.json"
	game.meta_path = PREFIX + "_meta.json"
	game.settings_path = PREFIX + "_settings.json"
	var lang := UiText.lang
	root.add_child(game)
	current_scene = game
	UiText.lang = lang
	root.size = SIZE
	await _wait(3)
	flow = game.flow
	flow.meta.pace = {}
	for d in DirAccess.get_files_at("res://data/authoring/coach"):
		flow.meta.coach_seen.append(d.get_basename())
	var why := NodeTrial.enter(flow, spec)
	if why != "":
		push_error(why)
	await _wait(20)


## 地图上升级：平常一次、连升几级、质变一屏摊开、选牌时开着背包
func _level() -> void:
	await _enter({"kind": "search", "faith": "earth"})
	flow.choose_event(1)
	await _wait(10)
	print("SCREEN ", flow.screen)
	var lv := LevelModule.of(flow.run)
	var map: Control = game.base()
	lv.gain(float(lv.rules().total_for(4)) + 1.0, &"shot")
	map.show_level_pick()
	await _shot("level_normal")
	map.toggle_bag()
	await _shot("level_bag")
	map.toggle_bag()
	lv.gain(float(lv.rules().total_for(7)) - lv.xp + 1.0, &"shot")
	for i in 5:
		var panel: LevelPickPanel = map._level_pick_panel
		if panel == null or bool(lv.current_pick().get("qual", false)):
			break
		panel.choose(0)
		await _wait(3)
		if i == 1:
			await _shot("level_queue")
	await _shot("level_qual")


## 开局那次质变摊开十张（字号照 PACKSDC_TEXT_SIZE）
func _level10() -> void:
	await _enter({"kind": "search", "faith": "earth"})
	flow.choose_event(1)
	await _wait(10)
	var lv := LevelModule.of(flow.run)
	lv.gain(float(lv.rules().total_for(6)) + 1.0, &"shot")
	lv.picks_done = 5
	lv.offer_qual = true
	lv.offer_ids.assign(lv.rules().card_ids().filter(func(c: StringName) -> bool: return lv.rules().is_qual(c) and lv.rules().god_of(c) == &"earth").slice(0, 10).map(func(c: StringName) -> String: return String(c)))
	game.base().show_level_pick()
	await _shot("level10", 30)


## 节点事件：祭坛、投币人偶、两种长字的、撤离点、一页结果
func _event() -> void:
	for id: String in ["event_altar", "event_clock_vendor", "event_wood_ring", "event_letter_home", ""]:
		await _enter({"kind": "event", "id": id, "coins": 85} if id != "" else {"kind": "extract"})
		await _shot("event_" + (id if id != "" else "extract"))
		if id == "event_clock_vendor":
			flow.choose_event(0)
			await _shot("event_result", 40)


## 战前：精英（大棋盘）、两种角色的键最多的样子
func _prebattle() -> void:
	for row: Array in [["elite", "tusk_boar", "andreus"], ["elite", "butcher", "andreus"], ["battle", "", "marcus"], ["elite", "", "collector"]]:
		var spec := {"kind": row[0], "character": row[2], "coins": 85}
		if row[1] != "":
			spec["id"] = row[1]
		await _enter(spec)
		print("SCREEN ", flow.screen)
		await _shot("prebattle_%s_%s" % [row[2], row[1]], 30)


## 开战过场和战斗中
func _battle() -> void:
	await _enter({"kind": "elite", "id": "tusk_boar", "character": "andreus", "coins": 85})
	GameDirector.fades_allowed = true
	game.overlay().start_battle()
	GameDirector.fades_allowed = false
	for i in 4:
		await _shot("battle_intro%d" % i, 6)
	await _shot("battle_start", 20)
	await _shot("battle_run", 90)
	var bubble: BarkBubble = game.overlay().bark_bubble()
	if bubble != null:
		bubble.say("又一个来讨教的？站远些，别弄乱我的阵图。" if UiText.lang == "zh" else "Another one here to learn? Keep back from my wards.")
	await _shot("battle_bark", 3)
	game.overlay().view().skip_to_end()
	await _shot("battle_end", 60)
	game.overlay().damage_meter().set_open(false)
	await _shot("battle_meter_folded", 5)
	game.overlay().view().set_log_open(false)
	game.overlay().damage_meter().set_open(true)
	await _shot("battle_log_folded", 5)
	await _enter({"kind": "battle", "character": "collector", "coins": 85})
	game.overlay().start_battle()
	await _shot("battle_collector", 90)


## 结算：撤离、战败（倒在一场精英战上）
func _result() -> void:
	await _enter({"kind": "extract", "coins": 85, "faith": "earth"})
	var lv := LevelModule.of(flow.run)
	lv.gain(float(lv.rules().total_for(4)) + 1.0, &"shot")
	flow.choose_event(0)
	await _wait(400)
	var page: Node = root.find_children("Page1", "", true, false)[0].get_parent()
	var r: RunResult = flow.result
	r.safe_items = [ItemInstance.create(flow.items.get_def(&"knife"))] as Array[ItemInstance]
	r.safe_layout = [{"def": flow.items.get_def(&"knife"), "origin": Vector2i.ZERO, "rotation": 0}] as Array[Dictionary]
	page.to_step(1)
	await _wait(400)
	await _shot("result_win")
	page.to_step(2)
	await _shot("result_store", 60)
	game.queue_free()
	await _wait(2)
	var lang := UiText.lang
	game = preload("res://tests/ui/test_loss_01.gd").fight(root, 90.0)
	flow = game.flow
	UiText.lang = lang
	root.size = SIZE
	NodeTrial.play(flow)
	await _wait(400)
	await _shot("result_lose")
	flow.result.safe_items = r.safe_items
	flow.result.safe_layout = r.safe_layout
	page = root.find_children("Page1", "", true, false)[0].get_parent()
	page.to_step(1)
	await _wait(400)
	await _shot("result_lose_safe")
