extends SceneTree
## MOD-281 截图：真实选牌窗（通用牌，刷新 2、跳过 2、移除 1，欠两次普通选牌），真实鼠标点键和牌：
## 1 摆出来 → 2 点「删除」进删除模式 → 3 点「刷新」：换一批、退出删除模式 → 4 连点两下「跳过」：只跳一轮（第二下回放）→
## 5 再点「刷新」用完：键置灰 → 6 点第一张选牌（过了连点那一会儿）
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_281_offer_shot.gd -- <outdir> [zh|en]
const T224 := preload("res://tests/run/test_mod_224_offer_actions.gd")
var out := ""
var lang := "zh"
var _f := 0
var _bad := 0
var _run: RunState
var _lv: LevelModule
var _panel: LevelPickPanel
var _mark := []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)


func shot(n: String) -> void:
	var p := "%s/mod281_%s_%s.png" % [out, lang, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func check(ok: bool, what: String) -> void:
	print(("OK  " if ok else "BAD ") + what)
	if not ok:
		_bad += 1


func click(c: Control) -> void:
	var pos: Vector2 = root.get_final_transform() * (c.get_screen_transform() * (c.size / 2.0))
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		Input.parse_input_event(e)


func _brief() -> Array:
	return T224.brief(_lv)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		UiText.lang = lang
		_run = T224.start(3, false)
		if _run == null:
			check(false, "开局")
			quit(1)
			return true
		_lv = LevelModule.of(_run)
		var back := ColorRect.new()
		back.color = Color("2b2620")
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(back)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(center)
		_panel = LevelPickPanel.new(_lv)
		center.add_child(_panel)
	if _f == 15:
		check(_lv.offer_ids.size() == _panel._cards.get_child_count() and _lv.draws > 0, "摆出来一批：%s" % [_lv.offer_ids])
		shot("1_offer")
		click(_panel._remove)
	if _f == 22:
		check(_panel.removing, "删除模式")
		shot("2_remove_mode")
		_mark = _brief()
		click(_panel._reroll)
	if _f == 30:
		check(_lv.rerolls_used == 1 and not _panel.removing and _lv.offer_ids != _mark[0], "刷新：换一批 %s，退出删除模式" % [_lv.offer_ids])
		shot("3_rerolled")
	if _f == 50:
		OS.delay_msec(LevelPickPanel.GUARD_MS + 50)
		_mark = _brief()
		click(_panel._skip)
	if _f == 52:
		click(_panel._skip)
	if _f == 58:
		check(_lv.skips_used == 1 and _lv.picks_done == int(_mark[6]) + 1, "连点两下跳过：只跳一轮（已跳 %d）" % _lv.skips_used)
		check(bool(_panel.last_op.get("replayed", false)), "第二下回放")
		shot("4_double_skip")
	if _f == 80:
		OS.delay_msec(LevelPickPanel.GUARD_MS + 50)     # 过了连点那一会儿
		click(_panel._reroll)
	if _f == 88:
		check(_lv.rerolls_used == 2 and _panel._reroll.disabled, "刷新用完：键置灰")
		shot("5_used_up")
		_mark = _brief()
	if _f == 110:
		OS.delay_msec(LevelPickPanel.GUARD_MS + 50)
		click(_panel._cards.get_child(0) as Control)
	if _f == 118:
		check(_lv.picks_done == int(_mark[6]) + 1, "点第一张：选中，这一轮用掉")
		shot("6_picked")
		_run.dispose()
		print("BAD %d" % _bad)
		quit(1 if _bad > 0 else 0)
		return true
	return false
