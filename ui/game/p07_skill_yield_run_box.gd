## P07-L1-12：普通选牌框下面附的一块「可以试用【让手】」（[P07SkillYieldRun]）。复述上次见到的两件武器与连击，说清让手做什么，
## 下面「试用」「跳过」。账号发现过且开着偏好的一趟写「选用【让手】」、键是「选用」。不占原来的三张牌、不多给一张；点哪个都收起这一块。
## 窗口键是附上这一刻的（[method GameFlow.skill_yield_run_offer]），点下去原样交回
class_name P07SkillYieldRunBox
extends VBoxContainer

signal answered(accepted: bool)

const KEY_SIZE := Vector2(120, 36)
const WIDTH := 560.0

var flow: GameFlow = null
var window := ""


func _init(p_flow: GameFlow, p_window: String) -> void:
	flow = p_flow
	window = p_window
	name = "SkillYieldRun"
	alignment = BoxContainer.ALIGNMENT_CENTER
	var again := flow != null and P07SkillYieldRun.preferred(flow.run)
	var title := UiTheme.make_label(P07SkillYieldRun.tx("title_again" if again else "title"), 16, UiTheme.INK)
	title.name = "YieldTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var c: Dictionary = flow.run.skill_yield_run.get("clue", {}) if flow != null and flow.run != null else {}
	if not c.is_empty():
		add_child(_line(P07SkillYieldRun.tx("clue") % P07SkillYieldRun.clue_line(flow.run, c), UiTheme.INK, "YieldClue"))
	add_child(_line(P07SkillYieldRun.tx("lead"), UiTheme.INK, "YieldLead"))
	add_child(_line(P07SkillYieldRun.tx("note"), UiTheme.INK_SOFT, "YieldNote"))
	var keys := UiTheme.hbox(16)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(keys)
	var yes := UiTheme.flat_key(P07SkillYieldRun.tx("use" if again else "accept"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, KEY_SIZE, 15)
	yes.name = "YieldAccept"
	yes.pressed.connect(answer.bind(true))
	keys.add_child(yes)
	var no := UiTheme.flat_key(P07SkillYieldRun.tx("skip"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK_SOFT, KEY_SIZE, 15)
	no.name = "YieldSkip"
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
		flow.skill_yield_run_answer(window, accept)
	answered.emit(accept)
	queue_free()
