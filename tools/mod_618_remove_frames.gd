## MOD-618：【禁用】次数 —— 真实引擎输入逐步记录 + 截图。
## 两趟（样例同 tests/ui/test_mod_618_remove_charges.gd：老玩家存档、自然之神、开局屏「进攻」、开局质变拿【初种】、走到第一次普通升级）：
##   buy：基地科技页鼠标点「升级」键买【禁用】1 级（见识【直接置位】补到 2；切页签、选节点用方法调用）→ 出发重走样例 →
##        普通批：点禁用键 → 再点取消 → 点禁用键 → 点第 1 张（禁用）→ 再点禁用键（耗尽）→【直接置位】初种待选 →
##        点普通第 1 张 → 初种批：点禁用键 → 点「继续培育」→ 回到普通批：点禁用键
##   set：【直接置位】tech_levels 置 1（不推算）→ 出发重走样例 → 普通批：禁用键在不在
## 每步记：链上各站（科技级数、派生局外 buff、开局 buff、本局记下、次数来源、总 / 用 / 剩）、禁用键 可见 / 可按 / 文字、删除模式、这一批、本局禁用表。
##
##     xvfb-run -a -s "-screen 0 2560x1600x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_618_remove_frames.gd -- --out=目录
extends CliTool

const T := preload("res://tests/ui/test_mod_618_remove_charges.gd")
const R := preload("res://core/run/mod_618/mod618_remove_trace.gd")
const MODES: Array[String] = ["buy", "set"]
const GAP := 4

var _frames := 0
var _sample := {}
var _mode_i := -1
var _game = null
var _flow: GameFlow = null
var _map = null
var _steps: Array = []
var _step_i := 0
var _wait := 0
var _rows: Array[Dictionary] = []
var _out_dir := ""
var _shots: Array[String] = []
var _queue: Array[InputEvent] = []
var _note_s := ""


func run() -> void:
	var args: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_out_dir = str(args.get("out", "user://mod_618"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_sample = T.search(root)["found"]
		if _sample.is_empty():
			_write()
			return true
		_next_mode()
		return false
	if _frames < 2 or _game == null:
		return _frames > 2
	if not _queue.is_empty():
		_send(_queue.pop_front())
		return false
	if _wait > 0:
		_wait -= 1
		return false
	if _step_i >= _steps.size():
		_end_mode()
		return _mode_i >= MODES.size()
	var st: Array = _steps[_step_i]
	_step_i += 1
	_wait = GAP
	call(String(st[0]), st.slice(1))
	return false


func _mode() -> String:
	return MODES[_mode_i]


func _next_mode() -> void:
	_mode_i += 1
	if _mode_i >= MODES.size():
		_write()
		return
	var got := T.open(root, "none" if _mode() == "buy" else "set")
	_game = got[0]
	_flow = got[1]
	_map = null
	_steps = []
	_step_i = 0
	_wait = GAP
	if _mode() == "buy":
		_steps.append(["_insight"])
		_steps.append(["_tech_page"])
		_steps.append(["_hold", 10])
		for k in 3:
			_steps.append(["_dismiss"])
		_steps.append(["_hold", 10])
		_steps.append(["_record", "新档：科技页锁着（拒绝依据）", "tech_locked"])
		_steps.append(["_grant"])
		_steps.append(["_tech_page"])
		_steps.append(["_hold", 10])
		_steps.append(["_record", "科技页选中【禁用】", "tech_before"])
		_steps.append(["_click_upgrade"])
		_steps.append(["_record", "鼠标点「升级」键", "tech_after"])
	_steps.append(["_hold", 20])
	_steps.append(["_go"])
	_steps.append(["_record", "出发重走到普通选牌", "normal"])
	if _mode() == "buy":
		_steps.append(["_click_key"])
		_steps.append(["_record", "点禁用键", "removing"])
		_steps.append(["_click_key"])
		_steps.append(["_record", "再点一下（取消）", ""])
		_steps.append(["_click_key"])
		_steps.append(["_click_card", 0])
		_steps.append(["_record", "点禁用键 → 点第 1 张", "removed"])
		_steps.append(["_click_key"])
		_steps.append(["_record", "耗尽后再点禁用键", ""])
		_steps.append(["_due"])
		_steps.append(["_click_card", 0])
		_steps.append(["_record", "【直接置位】初种待选 → 点普通第 1 张", "seed"])
		_steps.append(["_click_key"])
		_steps.append(["_record", "初种批点禁用键", ""])
		_steps.append(["_click_card", 0])
		_steps.append(["_record", "点「继续培育」", "back_normal"])
		_steps.append(["_click_key"])
		_steps.append(["_record", "回到普通批点禁用键", ""])


func _end_mode() -> void:
	if _game != null:
		_game.queue_free()
	_game = null
	_next_mode()


# ---- 输入 ----

func _send(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		var m := ev as InputEventMouse
		m.position = root.get_final_transform() * m.position
		m.global_position = m.position
		Input.warp_mouse(m.position)
	Input.parse_input_event(ev)


func _click(p: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = p
	_queue.append(mv)
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = p
		if down:
			b.button_mask = MOUSE_BUTTON_MASK_LEFT
		_queue.append(b)


func _insight(_a: Array) -> void:
	_flow.meta.insight = maxi(_flow.meta.insight, 2)
	_note("【直接置位】见识 → %d" % _flow.meta.insight)


func _tech_page(_a: Array) -> void:
	if _flow.screen != GameFlow.Screen.META:
		_flow.show_meta()
	var screen = _game.base()
	screen.show_tab("tech")
	var tech = screen.tech_panel()
	tech.show_tree(&"mechanism")
	tech.select(R.TECH)
	_note("进基地、科技页、机制树、选中【禁用】（方法调用）；科技设施开着 %s；买不了的依据：%s" % [_flow.facility_open(&"tech"),
		str(R.refuse_why(_flow.meta, _flow.tech_of(R.TECH), _flow.tech_defs))])


## 【直接置位】科技设施开放（= 办成《第一份勘察记录》给的 grants "tech"；正经办要出几趟门）
func _grant(_a: Array) -> void:
	_flow.meta.commissions.grants["tech"] = true     # 和办成那份剧情写的一样（Commissions 第 832 行）
	_note("【直接置位】科技设施开放（commissions.grants 加 tech）")


## 基地上盖着的说明窗（万神院到了这类）：鼠标点「知道了」
func _dismiss(_a: Array) -> void:
	for b in root.find_children("*", "Button", true, false):
		var btn := b as Button
		if btn.is_visible_in_tree() and btn.text == "知道了":
			_note("鼠标点说明窗「知道了」")
			_click(btn.get_global_rect().get_center())
			return


func _click_upgrade(_a: Array) -> void:
	var tech = _game.base().tech_panel()
	var b: Button = tech.upgrade_button(R.TECH)
	if b == null:
		_note("【点亮】键不在")
		return
	_note("鼠标点「%s」（disabled=%s）" % [b.text, b.disabled])
	_click(b.get_global_rect().get_center())


func _go(_a: Array) -> void:
	_map = T.depart(_game, _flow, int(_sample["seed"]))
	var path: Array = _sample["path"]
	for i in range(1, path.size()):
		_map.step(int(path[i]))
		T.back_to_map(_game, _flow, _map)
		if i < path.size() - 1:
			T.choose_all(_map)
			T.back_to_map(_game, _flow, _map)
	_note("出发、走样例路径（方法调用，同测试）")


func _click_key(_a: Array) -> void:
	var pan: LevelPickPanel = _map.level_pick_panel() if _map != null else null
	var b: Button = pan.find_child("Remove", true, false) if pan != null else null
	if b == null or not b.is_visible_in_tree():
		_note("禁用键不在")
		return
	_note("鼠标点禁用键（disabled=%s）" % b.disabled)
	_click(b.get_global_rect().get_center())


func _click_card(a: Array) -> void:
	var pan: LevelPickPanel = _map.level_pick_panel()
	var c: Control = pan.find_child("Card%d" % int(a[0]), true, false) if pan != null else null
	if c == null:
		_note("找不到第 %d 张" % (int(a[0]) + 1))
		return
	var lv := LevelModule.of(_flow.run)
	_note("鼠标点第 %d 张（%s）" % [int(a[0]) + 1, lv.offer_ids[int(a[0])] if int(a[0]) < lv.offer_ids.size() else "?"])
	_click(c.get_global_rect().get_center())


func _hold(a: Array) -> void:
	_wait = int(a[0])


func _due(_a: Array) -> void:
	T.make_due(LevelModule.of(_flow.run))
	_note("【直接置位】初种待选")


# ---- 记录 ----

func _note(s: String) -> void:
	_note_s += ("；" if _note_s != "" else "") + s


func _record(a: Array) -> void:
	var c := R.chain(_flow)
	var key := "-"
	var removed := "-"
	var offer := "-"
	if _map != null and _flow.run != null:
		var k := T.key_state(_map)
		key = str(k)
		var lv := LevelModule.of(_flow.run)
		removed = str(lv.removed)
		offer = ", ".join(lv.offer_ids) if _map.level_pick_open() else "（窗关）"
	_rows.append({"mode": _mode(), "step": a[0], "note": _note_s, "chain": c, "key": key, "offer": offer, "removed": removed})
	_note_s = ""
	if String(a[1]) != "":
		_shot("%s_%s" % [_mode(), a[1]])


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var img := root.get_texture().get_image()
	if img == null:
		return
	if img.get_width() > 1600:
		img.resize(1600, int(img.get_height() * 1600.0 / img.get_width()), Image.INTERPOLATE_LANCZOS)
	img.save_jpg(ProjectSettings.globalize_path("%s/%s.jpg" % [_out_dir, name]), 0.85)
	_shots.append(name)


func _write() -> void:
	var lines: Array[String] = ["# MOD-618 真实输入逐步记录", ""]
	if _sample.is_empty():
		lines.append("没有自然样例。")
	else:
		lines.append("自然样例：老玩家存档（万神院、自然之神、声望 %d），开局屏「%s」，种子 %d，开局质变拿【初种】，路径 %s。" % [T.REP, T.PRESET, int(_sample["seed"]), str(_sample["path"])])
		lines.append("【直接置位】：见识补到 2（buy）、tech_levels 写 1（set）、初种待选。「方法调用」：科技页切页签选节点、出发后沿样例路径走。其余是引擎鼠标输入。")
		lines.append("禁用键列 = [可见, 可按, 文字, 删除模式]；总 / 用 / 剩 来自 LevelModule。")
		lines.append("")
		lines.append("| 趟 | 步 | 输入与说明 | 科技级数 | 派生局外 buff | 开局 buff | 本局记下 | 次数来源 | 总 / 用 / 剩 | 禁用键 | 这一批 | 本局禁用表 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for r in _rows:
			var c: Dictionary = r["chain"]
			lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["mode"], r["step"], r["note"], c["科技级数"], c["派生局外 buff"], c["开局 buff"],
				c["本局记下"], c["本局次数来源"], c["选牌 总 / 用 / 剩"], r["key"], r["offer"], r["removed"]])
		lines.append("")
		lines.append("截图：%s" % ", ".join(_shots))
	var text := "\n".join(lines) + "\n"
	var f := FileAccess.open("%s/a1_frames.md" % _out_dir, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
	print(text)
	finish(0)
