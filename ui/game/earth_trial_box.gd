## P07-1E：普通选牌框下面附的一块「可以试用【分担防护】」（[P07EarthTrial]）。
## 直说当前摆法下每面支柱盾自己的代价和另一面盾的收益（1A 预览，不动棋盘和随机数），下面「试用」「跳过」。
## 不占原来的三张牌，普通选择照常；点哪个都收起这一块。窗口键是附上这一刻的（[method GameFlow.earth_trial_offer]），点下去原样交回
class_name EarthTrialBox
extends VBoxContainer

signal answered(accepted: bool)
## P07-1P：「先试摆」那一扇借用双盾窗关了（真 = 这次改过布局）
signal tried(changed: bool)

## P07-1P 的局部文字（中 / 英）
const TRY_TEXT := {
	"key": {"zh": "先试摆", "en": "Try layout"},
	"title": {"zh": "大地 · 先试摆（借用示例，不影响本局）", "en": "Earth · Try layout (lent example, doesn't affect this run)"},
	"lead": {"zh": "借用示例，不影响本局：两面盾都是借来的，只在这扇窗里摆，不进背包、不进存档，也不会算作发现。真实收益仍看选牌框里写的当前装备。按「返回」或退出键回到选牌。",
		"en": "Lent example, doesn't affect this run: both shields are lent and only live in this window. Not your items, not saved, never a discovery. The real gain is still what the pick box says for your own gear. Back or Esc returns to the pick."},
}

const KEY_SIZE := Vector2(120, 36)
const WIDTH := 560.0

var flow: GameFlow = null
var window := ""
## P07-1P：开着的「先试摆」窗（null = 没开）、那颗键、打开时的局面（局号、窗口键、第几次普通选牌、信仰）
var try_window: P07EarthDemoWindow = null
var try_key: Button = null
var _try_at := {}
var _focus_before: Control = null


func _init(p_flow: GameFlow, p_window: String) -> void:
	flow = p_flow
	window = p_window
	name = "EarthTrial"
	alignment = BoxContainer.ALIGNMENT_CENTER
	var again := flow != null and flow.earth_trial_again()     # P07-1F：发现过、开了偏好 = 「选用」
	var title := UiTheme.make_label(UiText.t("share.again_title" if again else "share.title"), 16, UiTheme.INK)
	title.name = "TrialTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var rows := flow.earth_trial_rows() if flow != null else []
	if rows.is_empty():
		add_child(_line(UiText.t("share.none")))
	for r in rows:
		add_child(_line(line_of(r)))
		_add_block(int(r.get("from", GridInventory.EMPTY_UID)))     # P07-L1-02（1F「选用」提议同一行比较与【为什么】）
	add_child(_line(UiText.t("share.again_note" if again else "share.note"), UiTheme.INK_SOFT))
	var keys := UiTheme.hbox(16)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(keys)
	var yes := UiTheme.flat_key(UiText.t("share.again_accept" if again else "share.accept"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, KEY_SIZE, 15)
	yes.name = "TrialAccept"
	yes.pressed.connect(answer.bind(true))
	keys.add_child(yes)
	var no := UiTheme.flat_key(UiText.t("share.skip"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK_SOFT, KEY_SIZE, 15)
	no.name = "TrialSkip"
	no.pressed.connect(answer.bind(false))
	keys.add_child(no)
	if flow != null and flow.run != null and P07EarthDemo.available(flow.run.items):     # P07-1P：借用定义缺了就不给
		try_key = UiTheme.flat_key(try_tx("key"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK_SOFT, KEY_SIZE, 15)
		try_key.name = "TrialTry"
		try_key.pressed.connect(func(): open_try())
		keys.add_child(try_key)


## 一面支柱盾的一行：「甲【格挡】+1 → +0，乙【格挡】+1 → +2」；两面同名就带格子坐标
static func line_of(r: Dictionary) -> String:
	var a := String(r.get("from_name", r.get("from_def", "")))
	var b := String(r.get("to_name", r.get("to_def", "")))
	if a == b:
		var ca: Array = r.get("from_cell", [0, 0])
		var cb: Array = r.get("to_cell", [0, 0])
		a = UiText.t("fact.earth_at") % [a, int(ca[0]), int(ca[1])]
		b = UiText.t("fact.earth_at") % [b, int(cb[0]), int(cb[1])]
	return UiText.t("share.line") % [a, int(r.get("self_before", 0)), int(r.get("self_after", 0)), b, int(r.get("to_before", 0)), int(r.get("to_after", 0))]


## P07-L1-02：这一来源下面一行「当前有效格挡 8 → 采用后 9」+【为什么】（展开最高那层是哪件、在哪、为什么只看它）。
## 同一布局、同一组出战与休眠，只切换这一来源（[P07EarthBlock]）；没有可比的就不加
func _add_block(source: int) -> void:
	if flow == null or flow.run == null:
		return
	var res := P07EarthBlock.for_run(flow.run, source)
	var text := P07EarthBlock.line(res)
	if text == "":
		return
	var row := UiTheme.hbox(10)
	row.name = "TrialBlock"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	var l := UiTheme.make_label(text, 14, UiTheme.INK)
	l.name = "TrialBlockLine"
	row.add_child(l)
	var why := UiTheme.vbox(2)
	why.name = "TrialWhy"
	why.visible = false
	for s in P07EarthBlock.why_lines(res):
		why.add_child(_line(s, UiTheme.INK_SOFT))
	var key := UiTheme.flat_key(P07EarthBlock.tx("why"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK_SOFT, Vector2(72, 26), 13)
	key.name = "TrialWhyKey"
	key.pressed.connect(func():
		why.visible = not why.visible
		key.text = P07EarthBlock.tx("why_hide" if why.visible else "why"))
	row.add_child(key)
	add_child(why)


func _line(text: String, color: Color = Color.TRANSPARENT) -> Label:
	if color == Color.TRANSPARENT:
		color = UiTheme.INK
	var l := UiTheme.make_wrapped(text, 14, color, WIDTH)
	l.name = "TrialLine"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## 「试用」/「跳过」：交 1B（带附上这一刻的窗口键），然后收起
func answer(accept: bool) -> void:
	if try_window != null:
		return     # 试摆窗开着时只认它的输入
	if flow != null:
		flow.earth_trial_answer(window, accept)
	answered.emit(accept)
	queue_free()


#region P07-1P 先试摆
static func try_tx(key: String) -> String:
	return UiText.pick(TRY_TEXT.get(key, null), key)


## 现在这一刻的局面（局号、窗口键、第几次普通选牌、信仰）。窗关时对不上 = 旧回调，作废
func _situation() -> Dictionary:
	var run := flow.run if flow != null else null
	if run == null:
		return {}
	var lv := LevelModule.of(run)
	return {"run": run.run_id, "window": window, "picks": lv.picks_done if lv != null else -1, "faith": String(run.active_faith_id())}


## 「先试摆」：开一扇只有免费试摆的借用双盾窗（新的一份，不动本局）。已开着就返回它；开不了返回 null
func open_try() -> P07EarthDemoWindow:
	if try_window != null and is_instance_valid(try_window):
		return try_window
	if flow == null or flow.run == null or not is_inside_tree() or is_queued_for_deletion():
		return null
	if not P07EarthDemo.available(flow.run.items):
		if try_key != null:
			try_key.visible = false     # 借用定义缺了：不留一颗点了没用的键
		return null
	var w := PickTry.new()
	w.core = P07EarthDemo.new(flow.run.items, "pick")
	w.free_only = true
	w.allow_goal = false     # P07-L1-06：选牌借盾不出题（1O 裁定，按入口而不是只看 free_only）
	w.demo = true
	w.done_key = "earth_trial.back"
	_try_at = _situation()
	_focus_before = get_viewport().gui_get_focus_owner()
	var host := get_viewport()
	host.add_child(w)
	w.start(w.core.free._run)
	w.on_end = _try_ended.bind(w, _try_at.duplicate())
	try_window = w
	return w


## 试摆窗关了（返回、退出键、关窗）：只结束这次试摆。局面变了（换批、换局、改信、离开）= 旧回调，不碰现在的界面
func _try_ended(changed: bool, from: Window, at: Dictionary) -> void:
	if from != try_window:
		return     # 不是现在开着的那扇
	try_window = null
	if at != _situation() or not is_inside_tree() or is_queued_for_deletion():
		return
	if _focus_before != null and is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()     # 回到打开前的焦点
	tried.emit(changed)


## 选牌框收起（选了牌、离开页面、换局）：开着的试摆窗一起关
func _exit_tree() -> void:
	if try_window != null and is_instance_valid(try_window):
		var w := try_window
		try_window = null
		w.on_end = Callable()
		w._close()


## 「先试摆」的窗：1K 的免费双盾窗（只有免费试摆），标题和开头那句换成选牌这里的说法
class PickTry extends P07EarthDemoWindow:
	func _title_key() -> String:
		return EarthTrialBox.try_tx("title")

	func describe(target: GridInventory) -> String:
		return super.describe(target).replace(P07EarthDemoWindow.tx("lead_pair"), EarthTrialBox.try_tx("lead"))
#endregion
