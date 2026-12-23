extends SceneTree
## P07-L1-03 截图（隔离存档 `user://test_p07_hunt_run_shot_*`，候选开关在本工具里打开，不改设置文件）：安德烈乌斯种子 38，出发不奉神，
## 出生点 7 上局内改奉狩猎（狩猎神殿尚未落成，出发页选不了）→ 依次打普通战斗到第一档 → 1 战斗屏停在那一刻（战记那一句）→
## 2 普通选牌下面附的「分标」→ 跳过 → 下次接受 → 3 下一处战斗点的战前屏（「分标」键）→ 4 弹预览（这名对手只有一种）→ 开打 →
## 走到精英点 38 的处刑者 → 5 预览（主护甲、副攻击节奏）→ 确认 → 6 已定 → 开战（生命上限调到 10000 只为打到第二档）→
## 7 战斗停在第二档那一刻（战记：分标第二档那一句）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_hunt_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_hunt_run_flow.gd")
const PREFIX := "p07_hunt_run_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _map
var _pre
var _at := 0.0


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
	var p := "%s/p07_hunt_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		UiText.lang = lang
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_flow.settings.p07_faith_runs = true
		_flow.settings.p07_battle_coins = true
		_flow.settings.p07_encounter = true
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]))
		_map = _g.base()
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		print("FAITH ", _run.select_faith(&"hunt"), " ", _run.active_faith_id())
		var clue := {}
		var n := 0
		while clue.is_empty() and n < 4:
			n += 1
			var node: MapNode = null
			for id in _run.map.node_ids():
				var x := _run.map.get_node(id)
				if node == null and x.type == &"battle" and not x.is_visited() and EnemyKit.has_enemy(x.content):
					node = x
			if node == null:
				break
			var got: Array = [null]
			var grab := func(_n: MapNode, r: BattleResult, _w: bool) -> void: got[0] = r
			_run.events.battle_finished.connect(grab)
			_run.events.fight_content(node, &"battle", node.content)
			_run.events.battle_finished.disconnect(grab)
			_flow._flush()
			clue = Flow._clue_of(got[0])
			if clue.is_empty():
				Support.settle(_flow)
			else:
				_at = _key_time(got[0], HuntDismantle.CLUE_KEY)
		print("CLUE ", n, " ", clue, " at ", _at)
		var screen = _g.overlay()
		if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null:
			screen.view().seek(_at + 0.01)     # 停在第一档落下那一刻：战记最后一行就是线索
	if _f == 15:
		_scroll_log("clue")
	if _f == 25:
		shot("1_battle")
		Support.settle(_flow)
		Route._to_normal_pick(LevelModule.of(_run))
		if not _flow.meta.coach_seen.has("level_pick"):
			_flow.meta.coach_seen.append("level_pick")
		_map.refresh()
		_map.show_level_pick()
		print("BOX ", _map.hunt_run_box() != null)
	if _f == 45:
		shot("2_offer")
		var box = _map.hunt_run_box()
		if box != null:
			box.answer(false)
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		var lv := LevelModule.of(_run)
		Route._to_normal_pick(lv)
		_map.show_level_pick()
		box = _map.hunt_run_box()
		if box != null:
			box.answer(true)
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		Support.settle(_flow)
		print("ACTIVE ", P07HuntRun.active(_run))
		var target := Flow._next_battle(_run)
		print("WALK ", target, " ", Support.walk_to(_flow, target, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
	if _f == 65:
		shot("3_prebattle")
		if _pre != null and _pre.has_method("open_hunt_pick"):
			_pre.open_hunt_pick()
	if _f == 85:
		shot("4_pick")
		_pre.close_hunt_pick()
		_pre.start_battle()
		Support.settle(_flow)
		print("WALK38 ", Support.walk_to(_flow, Flow.SPLIT_NODE, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
		if _pre != null and _pre.has_method("open_hunt_pick"):
			_pre.open_hunt_pick()
	if _f == 105:
		shot("5_pick_split")
		var pick: P07HuntRunPick = _pre.hunt_pick() if _pre != null else null
		if pick != null:
			pick.confirm()
	if _f == 125:
		shot("6_set")
		_pre.close_hunt_pick()
		var tough := _run.player_baseline.duplicate() as CombatantBaseline
		tough.base_stats = tough.base_stats.duplicate()
		tough.base_stats["max_hp"] = 10000.0
		_run.player_baseline = tough
		var got: Array = [null]
		var grab := func(_n: MapNode, r: BattleResult, _w: bool) -> void: got[0] = r
		_run.events.battle_finished.connect(grab)
		_pre.start_battle()
		_run.events.battle_finished.disconnect(grab)
		_at = _key_time(got[0], HuntDismantle.SPLIT_KEY)
		print("SPLIT at ", _at, " discovered ", _run.hunt_run.get("discovered", false))
		var screen = _g.overlay()
		if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null:
			screen.view().seek(_at + 0.01)
	if _f == 135:
		_scroll_log("split")
	if _f == 145:
		shot("7_split_log")
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false


## 战记栏滚到写着 [param which]（clue = 线索、split = 分标第二档）那一行
func _scroll_log(which: String) -> void:
	var screen = _g.overlay()
	var box: Control = screen.view().log_box() if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null else null
	if box == null:
		return
	var head := (HuntDismantle.clue_tx("head") if which == "clue" else HuntDismantle.clue_tx("split")).get_slice("%", 0)
	for l in box.find_children("*", "RichTextLabel", true, false):
		var rtl := l as RichTextLabel
		var rows := rtl.get_parsed_text().split("\n")
		for i in rows.size():
			if rows[i].contains(head):
				print("LOGLINE ", i, " ", rows[i])
				rtl.scroll_to_line(i)
				for sc in box.find_children("*", "ScrollContainer", true, false):
					(sc as ScrollContainer).scroll_vertical = int(rtl.get_line_offset(i))


static func _key_time(r: BattleResult, key: String) -> float:
	if r == null:
		return 0.0
	for raw in r.log:
		var e := raw as BattleEvent
		if e.side == 0 and String(e.payload.get("key", "")) == key:
			return StatMath.to_float(e.time)
	return 0.0
