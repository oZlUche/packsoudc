## MOD-03 A2 截图：真实正式局奉日神、接受借明，地图背包「战术预设」窗（指定同名第二把）→ 战前屏键上写背包预设 →
## 展开改本场（「本场不用」）→ 本场不用后的键。
## xvfb-run -a -s '-screen 0 1920x1200x24' godot --path . --rendering-driver opengl3 --audio-driver Dummy -s res://tools/mod03/bag_plan_shot.gd -- <目录> <zh|en> [宽x高] [sun|hunt]
extends SceneTree

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_sun_run_flow.gd")
const PREFIX := "mod03_bag_plan_shot"

var out := ""
var lang := "zh"
var tier := "medium"
var win_size := Vector2i(1600, 1000)
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _map
var _pre
var _pw: P07BagPlanRun
var _second := 0
var god := &"sun"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	if args.size() > 2 and "x" in args[2]:
		win_size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	if args.size() > 3:
		god = StringName(args[3])
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(win_size)
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String, w: Viewport = null) -> void:
	var p := "%s/mod03_%s_%s_%s_%dx%d_%s.png" % [out, god, lang, tier, win_size.x, win_size.y, n]
	(w if w != null else root).get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _key() -> Button:
	return _pre.sun_button() if god == &"sun" else _pre.hunt_button()


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		Formal.open_temple(_flow, &"sun")
		for k in ["god_pick", "level_pick", "prologue_bag"]:
			if not _flow.meta.coach_seen.has(k):
				_flow.meta.coach_seen.append(k)
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]), &"", -1, &"sun")
		if god != &"sun":
			Support.follow(_run, god)     # 截图控制：同一张图改奉狩猎
		UiText.lang = lang
		_map = _g.base()
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		if god == &"sun":
			P07SunRun.start(_run)
			_run.sun_run["trial_run"] = _run.run_id
		else:
			P07HuntRun.start(_run)
			_run.hunt_run["trial_run"] = _run.run_id
		for it in _run.board.items():
			var inst := it as ItemInstance
			if not inst.def.is_bag and not inst.def.has_faith():
				_run.board.remove(inst.uid)
		for _i in 2:
			var s := ItemInstance.create(_run.items.get_def(&"longsword"))
			if _run.board.try_add(s, true):
				_second = s.uid
		_map.refresh()
		_map.toggle_bag()
	if _f == 15:
		var win: BagWindow = null
		for ch in _map._bag.get_children():
			if ch is BagWindow:
				win = ch
		shot("1_bag")
		_pw = win.open_bag_plan() if win != null else null
	if _f == 25 and _pw != null:
		if god == &"sun":
			(_pw.find_child("Sun_%d" % _second, true, false) as Button).pressed.emit()
		else:
			for id in ["Hunt1_regen", "Hunt1_armor", "Hunt1_tempo", "Hunt0_armor"]:
				var k := _pw.find_child(id, true, false) as Button
				if k != null:
					k.pressed.emit()
	if _f == 35 and _pw != null:
		shot("2_plan", _pw)
		_pw.close()
		_map.toggle_bag()
		var target := Flow._next_battle(_run)
		print("WALK ", target, " ", Support.walk_to(_flow, target, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
	if _f == 50 and _pre != null:
		print("KEY ", _key().text)
		shot("3_prebattle")
		if god == &"sun":
			_pre.open_sun_pick()
		else:
			_pre.open_hunt_pick()
	if _f == 60 and _pre != null:
		shot("4_pick_off")
		var off := _pre.find_child("BagPlanOff", true, false) as Button
		if off != null:
			off.pressed.emit()
	if _f == 70 and _pre != null:
		print("KEY ", _key().text)
		shot("5_off")
		_g.free()
		quit(0)
	if _f > 90:
		quit(1)
	return false
