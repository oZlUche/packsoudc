## ESCAPE-BAG-01 逃生者的背袋：地图和战前屏上「抛包」键什么时候露、确认框逐件写会失去什么、取消什么都没变、按下才扔
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Logic := preload("res://tests/run/test_escape_bag_01.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "escape_bag_ui"


static func open(root: Window) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	flow.new_run()
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	Support.depart(setup)
	var map = game.base()
	if flow.run != null and flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
	Support.skip_opening_pick(map, flow.run)
	if map._rules != null:
		map.close_rules()
	Logic._clear(flow.run)
	flow.run.board.place(ItemInstance.create(flow.run.items.get_def(&"escape_pack")), Vector2i.ZERO, 0)
	return [game, flow, map]


static func frame_map(t: TestCase, root: Window) -> void:
	t.begin("地图：没走够步数不露；够了露「抛包」；取消没变；换「少付 15」扔掉、说一句、键收起")
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var run := flow.run
	var exits := Logic._exits(run, 50)
	t.check(not exits.is_empty(), "图上有撤离点")
	map._refresh_role_actions()
	t.check(map.find_child("EscapeBagKey", true, false) == null, "还没走够：不露")
	Logic._ready_all(run)
	Logic._put(run, 80, Vector2i.ZERO)
	map._refresh_role_actions()
	t.check(map.find_child("EscapeBagKey", true, false) != null, "够了：露出来")
	var before := JSON.stringify(run.to_dict())
	t.check(map.open_escape_bag(), "打开")
	var box: EscapeBagBox = map._confirm.find_children("*", "EscapeBagBox", true, false)[0]
	t.eq((box.find_child("Losses", true, false) as LedgerRows).rows().size(), 2, "逐件列着：包和里面那一件")
	var leave: Button = box.find_child("Do_leave_*", true, false)
	t.check(leave != null and leave.disabled, "离章灰着（不够 150）")
	(box.find_child("Cancel", true, false) as Button).pressed.emit()
	t.check(map._confirm == null, "取消：框收了")
	t.eq(JSON.stringify(run.to_dict()), before, "取消：什么都没变")
	t.check(map.open_escape_bag(), "再打开")
	box = map._confirm.find_children("*", "EscapeBagBox", true, false)[0]
	(box.find_child("Do_cut_*", true, false) as Button).pressed.emit()
	t.check(map._confirm == null, "扔了：框收了")
	t.check(EscapeBag.used(run) and EscapeBag.bags(run).is_empty(), "包没了、次数用掉")
	map._refresh_role_actions()
	var key = map.find_child("EscapeBagKey", true, false)
	t.check(key == null or key.is_queued_for_deletion(), "键收起")
	t.check(not map.open_escape_bag(), "再按没有")
	game.queue_free()
	Support.cleanup(PREFIX)


static func frame_battle(t: TestCase, root: Window) -> void:
	t.begin("战前屏：有「抛包脱身」；框开着时确认键不开战、Esc 只关框；按下退回地图")
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var run := flow.run
	if run.hunters != null:
		run.hunters.has_spawned = true
		run.hunters.hunters.clear()
	Logic._ready_all(run)
	Logic._put(run, 30, Vector2i.ZERO)
	var foe := {}
	for id in run.map.node_ids():
		if run.map.get_node(id).type in [&"battle", &"elite"] and EnemyKit.has_enemy(run.map.get_node(id).content):
			foe = run.map.get_node(id).content.duplicate(true)
	var to: int = run.travel.available_moves()[0]
	run.map.get_node(to).type = &"battle"
	run.map.get_node(to).content = foe
	var from := run.travel.current_id
	flow.step_to(to)
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "停在战前屏")
	var pre = game._overlay
	t.check(pre != null and pre.has_method("open_escape_bag"), "是战前屏")
	if pre == null or not pre.has_method("open_escape_bag"):
		game.queue_free()
		return
	t.check(pre._toss_btn.visible, "键露着")
	t.check(pre.open_escape_bag(), "打开")
	t.check(not pre.confirm_key(false), "框开着：确认键不开战")
	t.check(pre.escape() and pre._toss_shade == null, "Esc 只关框")
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "还在战前屏")
	pre.open_escape_bag()
	(pre._toss_shade.find_child("Do_back_*", true, false) as Button).pressed.emit()
	t.eq(flow.screen, GameFlow.Screen.MAP, "回到地图")
	t.eq(run.travel.current_id, from, "退回原来的点")
	game.queue_free()
	Support.cleanup(PREFIX)
