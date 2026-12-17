extends SceneTree
## QA-Action-Ledger probe-focus r2（检验线退回：选牌窗开着时键盘还能付）真按键对照与截图。按键走 [method Input.parse_input_event]，
## 跨帧经正常输入管线派发，不直接发 pressed。隔离存档 `user://qa_probe_modal_shot_*`；种子、出生点、十牌同 qa_probe_focus_shot。
## 1 焦点放在「付 1」，Tab → 回车选「付 2」，Tab 两下到「确认」→ 存一次、挡写、再欠一次升级选牌（弹出后先收起，同检验线
##   「欠选牌时先收起」），焦点放回「确认」回车 → 写档失败、整局退回、地图重建，重建的地图自己把选牌窗弹出来
## 2 选牌窗开着：放掉焦点，按六下 Tab（逐次打印焦点落在哪），回车；撤去挡写再回车 —— 都不该付
## 3 选掉这次的牌、收起选牌窗，焦点放到「确认」回车 —— 只付一次。每张打印真实视口、字号倍率、焦点所在、时间与已探
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/qa_probe_modal_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const PREFIX := "qa_probe_modal_shot"
const CARDS := ["01P4", "01S3", "01S5"]
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _tid := -1
var _tmp := ""
var _clock0 := 0
var _keys: Array = []     # [帧, 键]：到那一帧按下，下一帧松开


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


func _focus() -> String:
	var f := root.gui_get_focus_owner()
	if f == null:
		return "-"
	var map = _g.base()
	var where := "外"
	var pick: Control = map._level_pick if map != null else null
	if pick != null and pick.is_ancestor_of(f):
		where = "选牌窗"
	elif map != null and map.is_ancestor_of(f):
		where = "地图背后" if pick != null else "地图"
	return "%s(%s)" % [String(f.name), where]


## 写档失败会整局退回（换成读回的那一局），所以每次都看 flow 现在的 run，不看开头存下的
func _state() -> String:
	var run := _flow.run
	var paid := P07AndreusTen.probe_paid(run, run.map.get_node(_tid))
	return "time+%d paid %d" % [run.travel.clock.total - _clock0, paid]


func shot(n: String) -> void:
	var p := "%s/qa_probe_modal_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p, " viewport ", root.get_visible_rect().size, " text_scale ", UiTheme.text_scale, " focus ", _focus(), " ", _state())


func _seen(ids: Array) -> void:
	for id in ids:
		if String(id) != "" and not _flow.meta.coach_seen.has(String(id)):
			_flow.meta.coach_seen.append(String(id))


func _quiet() -> void:
	var map = _g.base()
	if map != null and map.has_method("notice_layer"):
		map.notice_layer().clear()


func _row() -> Dictionary:
	var box: P07AndreusTenProbe = _g.base().probe_box()
	return box.row_of(_tid) if box != null else {}


func _press(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)


func _queue(at: int, code: Key) -> void:
	_keys.append([at, code])


func _process(_d: float) -> bool:
	_f += 1
	for k in _keys:
		if int(k[0]) == _f:
			_press(k[1], true)
		elif int(k[0]) + 1 == _f:
			_press(k[1], false)
			print("KEY ", OS.get_keycode_string(k[1]), " → focus ", _focus(), " ", _state())
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_seen(["god_pick", "level_pick", "free_mode_map"])
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]))
		_seen([_run.chapter.coach_for(&"prebattle"), _run.chapter.coach_for(&"battle"), _run.chapter.coach_for(&"map"), _run.chapter.coach_for(&"loot")])
		UiText.lang = lang
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		TT._hold(_run, CARDS)
		var tri := TT._triple(_run)
		_tid = (tri[2] as MapNode).id
		TT._put_at(_flow, tri[1])
		_settle()
		_clock0 = _flow.run.travel.clock.total
	if _f in [10, 30, 60, 90, 120]:
		_quiet()
	if _f == 12:
		var row := _row()
		if not row.is_empty():
			(row["keys"][0] as Button).grab_focus()
		_queue(14, KEY_TAB)
		_queue(17, KEY_ENTER)
		_queue(20, KEY_TAB)
		_queue(23, KEY_TAB)
	if _f == 27:
		shot("1_on_confirm")
		print("SAVE ", _flow.save())
		_tmp = ProjectSettings.globalize_path(AtomicFile.tmp_path(_flow.save_path))
		print("BLOCK ", DirAccess.make_dir_recursive_absolute(_tmp))
		var lv := LevelModule.of(_flow.run)
		var guard := 0
		while lv != null and lv.pending() <= 0 and guard < 40:
			lv.gain(50.0, &"test")
			guard += 1
		print("OWE PICK ", lv.pending() if lv != null else -1)
	if _f == 29:
		var map = _g.base()
		print("PICK SHOWN ", map._level_pick != null, " → 收起")
		map.close_level_pick()
	if _f == 31:
		var row := _row()
		if not row.is_empty():
			(row["ok"] as Button).grab_focus()
		print("BEFORE ENTER focus ", _focus(), " ", _state(), " map ", _g.base().get_instance_id())
		_queue(33, KEY_ENTER)
	if _f == 40:
		var map = _g.base()
		print("REBUILT map ", map.get_instance_id(), " level_pick ", map._level_pick != null, " shade_open ", map.shade_open())
		shot("2_failed_pick_open")
		root.gui_release_focus()
		for i in 6:
			_queue(42 + i * 3, KEY_TAB)
		_queue(62, KEY_ENTER)
	if _f == 66:
		shot("3_pick_open_after_keys")
		if DirAccess.dir_exists_absolute(_tmp):
			print("UNBLOCK ", DirAccess.remove_absolute(_tmp))
		_queue(68, KEY_ENTER)
	if _f == 72:
		print("AFTER UNBLOCK + ENTER UNDER PICK ", _state())
		_settle()
	if _f == 80:
		var row := _row()
		if not row.is_empty():
			(row["ok"] as Button).grab_focus()
		_queue(82, KEY_ENTER)
	if _f == 92:
		shot("4_closed_paid_once")
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false


## 欠着的选牌选掉、持回十牌、收起选牌窗（挪位、加经验都会攒下选牌）
func _settle() -> void:
	var lv := LevelModule.of(_flow.run)
	var guard := 0
	while lv != null and lv.pending() > 0 and guard < 12 and lv.pick(0) != &"":
		guard += 1
	TT._hold(_flow.run, CARDS)
	var map = _g.base()
	map._drop_level_pick()
