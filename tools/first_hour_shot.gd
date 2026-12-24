extends SceneTree
## FIRST-HOUR-01：新存档的头一个小时，一屏一屏截下来（序章两段、营地、出发页、第一趟地图和各种点）。
## 用法：xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s res://tools/first_hour_shot.gd -- <输出目录> [zh|en] [medium|large] [all|run|start|hints]
## 最后一格 run = 不走序章，从营地开始；start = 只走到第一场仗；hints = 头一次见的几句：蜂箱、收拾、摆法册
## 只截图和摆东西，不改玩法；存档写在自己的一份里

const SLOTS := "user://first_hour_slots"
const Overlay := preload("res://ui/widgets/coach_overlay.gd")
var out := ""
var lang := "zh"
var game = null
var f: GameFlow = null
var n := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	lang = args[1] if args.size() > 1 else "zh"
	if args.size() > 2:
		UiTheme.pinned_text_size = StringName(args[2])
		UiTheme.set_text_size(StringName(args[2]))
	_go.call_deferred()


func _wait(k: int) -> void:
	for i in k:
		await process_frame


func _shot(name: String, k := 12) -> void:
	await _wait(k)
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, name])
	print("%02d %s" % [n, name])


## 教练的每一步各截一张，看完为止
func _coach(name: String) -> void:
	for step in 8:
		var up: Array = root.find_children("*", "CoachOverlay", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion() and c.is_visible_in_tree())
		if up.is_empty():
			return
		await _shot("%s_coach%d" % [name, step], 14)
		up[0].next()
		await _wait(6)


## 包先放，再放别的；放不下的留在地上
func _pack() -> void:
	var rows := f.run.storage.items().duplicate()
	rows.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.def.is_bag and not b.def.is_bag)
	for it: ItemInstance in rows:
		f.run.storage.remove(it.uid)
		if not f.run.board.try_add(it, true):
			f.run.storage.admit(it)


## 序章里的那一次合成：毒药瓶拖到匕首上（这里直接换成合好的那把）
func _mix() -> void:
	for it: ItemInstance in f.run.board.items().duplicate() + f.run.storage.items().duplicate():
		if it.def.id in [&"knife", &"poison_vial"]:
			if f.run.board.has_item(it.uid):
				f.run.board.remove(it.uid)
			else:
				f.run.storage.remove(it.uid)
	var made := ItemInstance.create(f.run.items.get_def(&"poisoned_knife"))
	if not f.run.board.try_add(made, true):
		f.run.storage.admit(made)


## 欠着的升级选牌：截下来，每次挑第一张
func _levels(tag: String) -> void:
	for guard in 8:
		await _wait(8)
		var up: Array = root.find_children("*", "LevelPickPanel", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion() and c.is_visible_in_tree())
		if up.is_empty():
			return
		await _shot("%s_level%d" % [tag, guard], 20)
		await _coach("%s_level%d" % [tag, guard])
		up[0].choose(0)


## 把现在这一屏截了、点过去，直到回到地图或者结算
func _play(tag: String, most := 40) -> void:
	for guard in most:
		var s: int = f.screen
		var name := "%s_%s" % [tag, String(GameFlow.Screen.keys()[s]).to_lower()]
		await _levels(name)
		if s == GameFlow.Screen.EVENT and f.run.events.pending_event() != null and f.run.events.pending_event().id == &"tut_elite":
			_mix()
		if s in [GameFlow.Screen.MAP, GameFlow.Screen.META, GameFlow.Screen.MAIN_MENU, GameFlow.Screen.SETUP]:
			return
		if s == GameFlow.Screen.PREBATTLE and tag == "p1_n2":     # 留一件在地上：看看没装进包的东西在哪
			var spare: ItemInstance = f.run.board.items().filter(func(it: ItemInstance) -> bool: return not it.def.is_bag).back()
			f.run.board.remove(spare.uid)
			f.run.storage.admit(spare)
		await _shot(name)
		await _coach(name)
		match s:
			GameFlow.Screen.PREBATTLE:
				_pack()
				await _shot(name + "_packed", 20)
				f.start_battle()
			GameFlow.Screen.SEARCH:
				var ss = f.run.events.current_search
				await _shot(name + "_open", 60)
				ss.leave()
				_pack()
			GameFlow.Screen.RESULT:
				f.finish_result()
				return
			_:
				if bool(f.last_payload.get("briefing", false)):
					f.close_briefing()
				else:
					S.settle_one(f)
		await _wait(5)


const S := preload("res://tests/run/flow_support.gd")


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	UiText.lang = lang
	root.size = Vector2i(1280, 720)
	if args.size() > 3 and args[3] == "hints":
		await _hints()
		quit()
		return
	S.cleanup("first_hour")
	var p := S.paths("first_hour")
	var opts := GameSettings.new()     # 主菜单开出来之前就要是这门语言、这档字号
	opts.language = lang
	opts.text_size = StringName(args[2]) if args.size() > 2 else &"medium"
	opts.save_to(p["settings"])
	game = load("res://ui/game/game.tscn").instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	f = game.flow
	f.slots = SaveSlots.new(SLOTS)
	for i in range(1, 4):
		f.slots.remove(i)
	f.use_slot(1)
	f.to_main_menu()
	UiText.lang = lang
	await _shot("menu", 90)
	if args.size() > 3 and args[3] == "run":
		S.pass_tutorials(f)
		f.show_meta()
		await _first_run()
		return
	f.start_new_game()
	await _play("p1_start")
	await _shot("p1_ask")
	game.base().accept_tutorial()
	await _shot("p1_map", 60)
	await _coach("p1_map")
	game.base().toggle_bag()
	await _shot("p1_bag")
	await _coach("p1_bag")
	game.base().toggle_bag()
	if args.size() > 3 and args[3] == "start":
		await _walk("p1", [1, 2])
		quit()
		return
	await _walk("p1", [1, 2, 6, 3, 4, 5])
	await _camp("camp1")
	f.new_run()
	await _play("p2_start")
	await _shot("p2_map", 60)
	await _coach("p2_map")
	await _walk("p2", [1, 2, 4, 9, 5, 7, 8])
	await _camp("camp2")
	for tab in ["warehouse", "tech", "commissions", "market", "smithy", "expedition"]:
		game.base().show_tab(tab)
		await _shot("camp2_" + tab)
	await _first_run()


func _first_run() -> void:
	f.new_run()
	await _setup("go1")
	await _shot("r1_map", 60)
	await _coach("r1_map")
	for kind in ["search", "shop", "rest", "chest", "event", "battle"]:
		var why := NodeTrial.enter(f, {"kind": kind, "seed": 4})
		if why != "":
			print(kind, " ", why)
			continue
		await _play("r1_" + kind, 2)
	quit()


func _walk(tag: String, ids: Array) -> void:
	for id: int in ids:
		if f.run == null or f.screen != GameFlow.Screen.MAP:
			print("stopped before %s %d on %s" % [tag, id, GameFlow.Screen.keys()[f.screen]])
			return
		await _levels("%s_n%d_map" % [tag, id])
		f.step_to(id)
		await _play("%s_n%d" % [tag, id])


func _camp(tag: String) -> void:
	if f.screen != GameFlow.Screen.META:
		print("%s: not at camp but on %s" % [tag, GameFlow.Screen.keys()[f.screen]])
		quit(1)
		return
	await _shot(tag, 40)
	await _coach(tag)


## 出发页三页，最后出发
func _setup(tag: String) -> void:
	for page in 4:
		if f.screen != GameFlow.Screen.SETUP:
			break
		await _shot("%s_page%d" % [tag, page], 40)
		await _coach("%s_page%d" % [tag, page])
		if page == 2:
			game.base().pick_spawn(game.base()._preview.entry_ids()[0])
			await _shot("%s_picked" % tag)
		if not game.base().next_page():
			game.base().depart()
			break
	await _play(tag)


## 头一次见的几句，各在自己那一屏上
func _hints() -> void:
	Pace.for_new_saves = false     # 这几样都已经开着
	var quiet := TestCase.new()
	game = load("res://tests/ui/test_bee_slope_ui.gd")._enter(quiet, root, "first_hour_bee")
	_speak()
	load("res://tests/ui/test_bee_slope_ui.gd")._walk(game.flow, 1)
	await _shot("hint_bee", 40)
	game.queue_free()
	await _wait(4)
	game = load("res://tests/ui/test_return_01_ui.gd").come_home(root, 8)
	_speak()
	(game.base().find_child("HomeKey", true, false) as Button).pressed.emit()
	await _shot("hint_home", 40)
	game.queue_free()
	await _wait(4)
	game = load("res://tests/ui/test_book_01_ui.gd")._setup(root)
	_speak()
	game.flow.meta.coach_seen.append("met_" + String(CodexMet.RULE))
	game.base().show_page(0)
	await _wait(50)
	game.base().close_guide()
	game.flow.meta.set_flag(&"guide_stash_seen", 1)
	for id: String in ["relics", "stacking", "strapping", "staggering", "instruments", "star_lines", "throwing", "changing"]:
		game.flow.meta.coach_seen.append("met_" + id)
	game.flow.meta.coach_seen.erase("met_" + String(CodexMet.BOOK))     # 上面摆场子时已经翻过一回这一页
	game.base().show_page(1)
	await _shot("hint_book", 40)


func _speak() -> void:
	game.flow.settings.language = lang
	UiText.lang = lang
