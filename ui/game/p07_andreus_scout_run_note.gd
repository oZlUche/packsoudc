## P07-L1-07：战前屏自己那列底下的一行【藏身】（[P07AndreusScoutRun]）。只有这一趟选了藏身才建；整包时跟着棋盘变：
## 开战这样摆就生效 / 没有哪只包留着 2×2 / 两只包拼的不算 / 改信暂停
class_name P07AndreusScoutRunNote
extends VBoxContainer

const WIDTH := 420.0

var run: RunState = null
var line: Label = null


## 这一趟没选藏身 = null
static func make(p_run: RunState) -> P07AndreusScoutRunNote:
	if p_run == null or not P07FaithlessRun.chosen(p_run).has(P07AndreusScoutRun.HIDE):
		return null
	return P07AndreusScoutRunNote.new(p_run)


func _init(p_run: RunState) -> void:
	run = p_run
	name = "HideNote"
	alignment = BoxContainer.ALIGNMENT_CENTER
	line = UiTheme.make_wrapped("", 14, UiPalette.DIM, WIDTH)
	line.name = "HideLine"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(line)
	refresh()


## 现在的原因（"" = 生效）
func why() -> String:
	return P07AndreusScoutRun.why(run)


func refresh() -> void:
	var w := why()
	line.text = P07AndreusScoutRun.tx("w_ready" if w == "" else "w_" + w)
	line.theme_type_variation = UiTheme.LABEL_DIM if w == "" else UiTheme.LABEL_WARN     # 生效写淡字，不生效写提醒色
