## P07-1E：普通选牌框下面附的一块「可以试用【分担防护】」（[P07EarthTrial]）。
## 直说当前摆法下每面支柱盾自己的代价和另一面盾的收益（1A 预览，不动棋盘和随机数），下面「试用」「跳过」。
## 不占原来的三张牌，普通选择照常；点哪个都收起这一块。窗口键是附上这一刻的（[method GameFlow.earth_trial_offer]），点下去原样交回
class_name EarthTrialBox
extends VBoxContainer

signal answered(accepted: bool)

const KEY_SIZE := Vector2(120, 36)
const WIDTH := 560.0

var flow: GameFlow = null
var window := ""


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


func _line(text: String, color: Color = Color.TRANSPARENT) -> Label:
	if color == Color.TRANSPARENT:
		color = UiTheme.INK
	var l := UiTheme.make_wrapped(text, 14, color, WIDTH)
	l.name = "TrialLine"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## 「试用」/「跳过」：交 1B（带附上这一刻的窗口键），然后收起
func answer(accept: bool) -> void:
	if flow != null:
		flow.earth_trial_answer(window, accept)
	answered.emit(accept)
	queue_free()
