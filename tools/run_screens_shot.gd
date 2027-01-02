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
	await _hover("level_normal_hover", 1)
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


## 停在第 [param i] 张牌上：旁边弹出说明
func _hover(name: String, i: int) -> void:
	var panel: LevelPickPanel = game.base().level_pick_panel()
	panel._point(panel._cards.get_child(i))
	await _shot(name, 3)
	panel._point(null)


## 质变选牌的两种背景：信仰（神殿）、角色（星空），各拍开局摊开和之后的三选一。`PACKSDC_PICKS` = 只拍哪几个（神或角色 id，用 , 隔开）
func _picks() -> void:
	var only := OS.get_environment("PACKSDC_PICKS").split(",", false)
	if only.is_empty():
		only = PackedStringArray(["earth", "sun", "skill", "nature", "brute", "gardener", "astrologer", "marcus", "tamer"])
	for who in only:
		var godly := ResourceLoader.exists("res://assets/ui/faith/%s.png" % who)
		await _enter({"kind": "search", "faith": who} if godly else {"kind": "search", "character": who})
		flow.choose_event(1)
		await _wait(10)
		var lv := LevelModule.of(flow.run)
		var map: Control = game.base()
		flow.run.chapter.opening_qual_pick = true     # 试用台关着开局那次
		lv.qual_done = 0
		lv.offer_ids.clear()
		map.show_level_pick()
		print(who, " ", lv.offer())
		await _shot("pick_open_" + who, 12)
		await _hover("pick_open_%s_hover" % who, lv.offer().size() - 1)
		map._drop_level_pick()
		var trio := lv.offer().slice(0, 3)
		lv.gain(float(lv.rules().total_for(6)) + 1.0, &"shot")
		lv.picks_done = 5
		lv.qual_done = 1
		lv.offer_qual = true
		lv.offer_ids.assign(trio.map(func(c: StringName) -> String: return String(c)))
		map.show_level_pick()
		await _shot("pick_trio_" + who, 12)
		await _hover("pick_trio_%s_hover" % who, 0)
		if who == "mechanist":     # 机关匣进化：标题、说明和两块小棋盘
			var page: LevelPickPanel = map.level_pick_panel()
			page._expand_options(-1, MechanistCase.EXPANSIONS[0])
			await _shot("pick_evolve", 12)
		map._drop_level_pick()


## 背包窗右边的神恩栏：牌少、牌多、翻到底停在最后一张上，各一张
func _favor() -> void:
	await _enter({"kind": "search", "faith": "sun"})
	flow.choose_event(1)
	await _wait(10)
	var lv := LevelModule.of(flow.run)
	lv.taken.clear()
	for row: Array in [["few", {"god_sun_sunbath": 1, "god_sun_eclipse": 1, "god_sun_eclipse_up": 1, "god_sun_longday": 2, "god_sun_noon": 1, "god_sun_stars": 1}],
			["many", {"god_sun_rise": 1, "god_sun_shift": 1, "god_sun_blaze": 1, "god_sun_contrast": 1, "god_sun_dawnlight": 3, "god_sun_faster": 1, "god_sun_veil": 2, "god_sun_humble": 1, "god_sun_miracle": 1, "god_sun_fullmoon": 1}]]:
		lv.taken.merge(row[1])
		game.base().toggle_bag()
		await _shot("favor_" + String(row[0]), 30)
		if row[0] == "many":
			var favor: FavorPanel = root.find_children("Favor", "FavorPanel", true, false)[0]
			for i in 12:
				var wheel := InputEventMouseButton.new()
				wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
				wheel.pressed = true
				favor._gui_input(wheel)
			var over := InputEventMouseMotion.new()
			over.position = favor.slot_rect(favor.slot_ids().size() - 1).get_center()
			favor._gui_input(over)
			await _shot("favor_end", 10)
		game.base().toggle_bag()
		await _wait(20)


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


## 战前：下雨、下雪那一行（英文长，会折行）
func _weather() -> void:
	for kind in ["rainfall", "snowfall"]:
		await _enter({"kind": "elite", "id": "tusk_boar", "character": "andreus", "weather": kind})
		await _shot("prebattle_" + kind, 30)


## 开战过场和战斗中
func _battle() -> void:
	await _enter({"kind": "elite", "id": "tusk_boar", "character": "andreus", "coins": 85})
	GameDirector.fades_allowed = true
	game.overlay().start_battle()
	GameDirector.fades_allowed = false
	for i in 4:
		await _shot("battle_intro%d" % i, 6)
	await _shot("battle_start", 20)
	await _shot("battle_run", 60)
	var bubble: BarkBubble = game.overlay().bark_bubble()
	if bubble != null:
		bubble.say("又一个来讨教的？站远些，别弄乱我的阵图。" if UiText.lang == "zh" else "Another one here to learn? Keep back from my wards.")
	await _shot("battle_bark", 3)


## 打完：战报拉开的过程、摊开、收回看棋盘；再看一场东西多的
func _report() -> void:
	root.size = SIZE
	await _wait(3)
	for lost: bool in [true, false]:
		if game != null:
			game.queue_free()
			await _wait(2)
		var lang := UiText.lang
		game = preload("res://tests/ui/test_loss_01.gd").fight(root, 90.0 if lost else 900.0)
		flow = game.flow
		UiText.lang = lang
		root.size = SIZE
		await _wait(5)
		game.base()._rules.hide()     # 新存档地图上那张规则卡垫在底下，会把顶端栏压暗
		var screen = game.overlay()
		screen.view().skip_to_end()
		await _wait(20)
		screen.report().close()
		screen.report().open(false)
		screen.report()._slide(0.45)
		await _shot("report_grow_%s" % ("lose" if lost else "win"), 3)
		screen.report()._slide(1.0)
		await _shot("report_%s" % ("lose" if lost else "win"), 3)
	game.overlay().toggle_report()
	await _shot("report_boards", 5)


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


## 设置页（战报的两个开关在里面）
func _settings() -> void:
	await _enter({"kind": "search", "character": "andreus", "coins": 85})
	flow.choose_event(1)
	await _wait(20)
	var map: Node = root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.has_method("pause_settings"))[0]
	map.toggle_pause()
	map.pause_settings()
	await _wait(10)
	var key: Control = map._pause_settings._verdict_btn
	var up: Node = key.get_parent()
	while not up is ScrollContainer:
		up = up.get_parent()
	(up as ScrollContainer).ensure_control_visible(key)
	await _shot("settings", 30)


## 回放簿：回放、出力、等耐力
func _replay() -> void:
	root.size = SIZE
	await _wait(3)
	var lang := UiText.lang
	game = preload("res://tests/ui/test_loss_01.gd").fight(root, 900.0)
	flow = game.flow
	UiText.lang = lang
	root.size = SIZE
	await _wait(5)
	game.base()._rules.hide()
	game.overlay().view().skip_to_end()
	game.open_replays("")
	var book: ReplayBookScreen = game.replays()
	await _wait(10)
	book.view.seek(5.4)
	await _shot("replay_play", 5)
	book.view.toggle_play()
	book.show_view(FightRecap.POWER)
	await _shot("replay_power", 5)
	book.show_view(FightRecap.WAIT)
	await _shot("replay_wait", 5)
