extends SceneTree
## P06-1 共用托付截图（隔离存档 `user://test_shotp06e_*`，试验开关在本工具里打开，不改设置文件）：
## 新局 → 开局弹窗（信使背囊在地上）→ 背囊放进棋盘、免费撤离点交出甲 → 走开 → 背包右键背囊 →【远程托付】
## → 信使托付屏（没选）→ 选乙（框出落点）→ 取消 → 再选、确认送出 → 用完。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/entrust_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const PREFIX := "shotp06e"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _game: Node
var _flow: GameFlow
var _map: Node
var _run: RunState
var _a: ItemInstance
var _b: ItemInstance


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p06_entrust_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _plain(skip: Array) -> ItemInstance:
	for raw in _run.board.items():
		var inst := raw as ItemInstance
		if not inst.def.is_bag and MetaState.keeps(inst.def) and not skip.has(inst.uid):
			return inst
	return null


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		var c = NodeScreens._content()
		Support.cleanup(PREFIX)
		_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
		_game.save_path = String(Support.paths(PREFIX)["run"])
		_game.meta_path = String(Support.paths(PREFIX)["meta"])
		_game.settings_path = String(Support.paths(PREFIX)["settings"])
		root.add_child(_game)
		UiText.lang = lang
		_flow = _game.flow
		_flow.settings.p06_entrust = true
		_flow.chapters = [c.chapter] as Array[ChapterDef]
		_flow.player_baseline = CombatantBaseline.with_hp(10000.0)
		_flow.meta.coach_seen.append(String(c.chapter.coach_for(&"map")))
		_run = _flow.begin(c.chapter, NodeScreens._kit(c), 1)
		_map = _game.base()
		if _map.rules_open():
			_map.close_rules()
		if _run.phase == RunState.Phase.PICK_SPAWN:
			_map.pick_spawn(_run.map.entry_ids[0])
	if _f == 12:
		var lp = _map.level_pick_panel()
		if lp != null:
			lp.choose(0)
		var co = _map.coach()
		if co != null:
			co.queue_free()
	if _f == 20:
		shot("1_gift")
		_map.close_gifts()
		for raw in _run.storage.items():
			if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID:
				_run.equip((raw as ItemInstance).uid)
		_a = _plain([])
		_b = _plain([_a.uid])
		var free := SafeTests.extract_node(_run, true)
		SafeTests.stand_on(_run, free)
		_flow.open_safe(free)
		InventoryService.transfer_auto(_run.board, _a.uid, SafeModule.of(_run).inventory)
		_flow.close_safe()
		for id in _run.map.node_ids():
			if NodeEvents.effective_type(_run.map.get_node(id)) != &"extract":
				SafeTests.stand_on(_run, _run.map.get_node(id))
				break
		_map = _game.base()
		_map.toggle_bag()
	if _f == 30:
		var bag: ItemInstance = null
		for raw in _run.board.bags():
			if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID:
				bag = raw
		var panel = _map.bag_panel()
		shot("2_bag")
		for a in panel.board_actions(bag.uid):
			if (a as ItemActions.Action).id == &"remote_entrust":
				(a as ItemActions.Action).run.call()
	if _f == 40:
		shot("3_open")
		(_game.overlay() as MessengerScreen).pick(_b.uid)
	if _f == 50:
		shot("4_pick")
		(_game.overlay() as MessengerScreen).cancel()
	if _f == 60:
		shot("5_cancel")
		var ms := _game.overlay() as MessengerScreen
		ms.pick(_b.uid)
		print("SEND ", ms.confirm())
	if _f == 70:
		shot("6_sent")
		Support.cleanup(PREFIX)
		quit(0)
	return false
