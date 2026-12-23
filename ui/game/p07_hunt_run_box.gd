## P07-L1-03：普通选牌框下面附的一块「可以试用【分标】」（[P07HuntRun]）。复述上次见到的第一档线索、说清分标做什么，下面「试用」「跳过」。
## 不占原来的三张牌、不多给一张；点哪个都收起这一块。窗口键是附上这一刻的（[method GameFlow.hunt_run_offer]），点下去原样交回
class_name P07HuntRunBox
extends VBoxContainer

signal answered(accepted: bool)

const KEY_SIZE := Vector2(120, 36)
const WIDTH := 560.0

var flow: GameFlow = null
var window := ""


func _init(p_flow: GameFlow, p_window: String) -> void:
	flow = p_flow
	window = p_window
	name = "HuntRun"
	alignment = BoxContainer.ALIGNMENT_CENTER
	var again := flow != null and P07HuntRun.preferred(flow.run)     # 发现过、开了偏好：这一次是「选用」
	var title := UiTheme.make_label(P07HuntRun.tx("title_again" if again else "title"), 16, UiTheme.INK)
	title.name = "HuntTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var c: Dictionary = flow.run.hunt_run.get("clue", {}) if flow != null and flow.run != null else {}
	if not c.is_empty():
		add_child(_line(P07HuntRun.tx("clue") % P07HuntRun.clue_line(c), UiTheme.INK, "HuntClue"))
	add_child(_line(P07HuntRun.tx("lead"), UiTheme.INK, "HuntLead"))
	add_child(_line(P07HuntRun.tx("note"), UiTheme.INK_SOFT, "HuntNote"))
	var keys := UiTheme.hbox(16)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(keys)
	var yes := UiTheme.flat_key(P07HuntRun.tx("use" if again else "accept"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, KEY_SIZE, 15)
	yes.name = "HuntAccept"
	yes.pressed.connect(answer.bind(true))
	keys.add_child(yes)
	var no := UiTheme.flat_key(P07HuntRun.tx("skip"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK_SOFT, KEY_SIZE, 15)
	no.name = "HuntSkip"
	no.pressed.connect(answer.bind(false))
	keys.add_child(no)


func _line(t: String, color: Color, id: String) -> Label:
	var l := UiTheme.make_wrapped(t, 14, color, WIDTH)
	l.name = id
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## 「试用」/「跳过」：交回窗口键，然后收起
func answer(accept: bool) -> void:
	if flow != null:
		flow.hunt_run_answer(window, accept)
	answered.emit(accept)
	queue_free()
