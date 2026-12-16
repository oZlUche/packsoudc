## P07-L1-03：战前屏「狩猎 · 分标」选择预览（[P07HuntRun]）。本趟接受了分标试用、还奉狩猎时，战前屏多一枚「分标」键，按下弹这一块。
## 主目标默认照原推荐，对手有两样以上本领时可在这里改（L1-03 第三段；换了主目标副目标跟着刷新，已定的分标立即作废）；副目标一枚一键，只列对手此刻实有的（护甲 / 恢复 / 攻击节奏，暴露不算）；下面列清保留、放弃、改为。
## 「确认分标」发 [signal submitted]（战前屏交给 [method GameFlow.hunt_run_submit]，绑到这一场）；定了以后写一句、给「取消分标」。
## [constant P07HuntRun.SUBMIT_OPEN] 关着时确认键灰着、写「本场仍照原拆解。」
class_name P07HuntRunPick
extends VBoxContainer

signal closed
signal submitted(second: String)
signal cancelled

const WIDTH := 420.0
const KEY_SIZE := Vector2(120, 34)

var run: RunState = null
var foe: CombatantRuntime = null
var stage1 := 3
var stage2 := 6
var current: Dictionary = {}
## 这一场已定的副目标（空 = 还没定）
var chosen := ""
## 现在选的主目标（空 = 原推荐）
var main := ""
var _body: VBoxContainer = null


func _init(p_run: RunState, p_foe: CombatantRuntime, p_stage1: int = 3, p_stage2: int = 6, p_chosen: String = "", p_main: String = "") -> void:
	run = p_run
	chosen = p_chosen
	main = p_main
	foe = p_foe
	stage1 = p_stage1
	stage2 = p_stage2
	name = "HuntRunPick"
	_body = UiTheme.vbox(8)
	_body.name = "HuntRunBody"
	add_child(_body)
	select(chosen)


## 换副目标（空 = 默认第一个）。返回这一刻的预览
func select(second: String) -> Dictionary:
	current = P07HuntRun.plan(foe, second, stage1, stage2, main)
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var lines := P07HuntRun.plan_lines(current)
	if not lines.is_empty():
		_body.add_child(_line(lines[0], UiTheme.INK, "HuntMain"))
	var mains: Array = current.get("mains", [])
	if mains.size() > 1:     # 对手有两样以上本领：主目标可改（默认原推荐）
		_body.add_child(_line(P07HuntRun.tx("mains"), UiTheme.INK_SOFT, "HuntMainKey"))
		var row := UiTheme.hbox(10)
		row.name = "HuntMainKeys"
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		_body.add_child(row)
		for m in mains:
			var on := String(m) == String(current["main"])
			var k := UiTheme.flat_key(UiText.t("hunt.mark_" + String(m)), UiTheme.PAPER, LevelPickPanel.KEY_HOVER if on else LevelPickPanel.KEY_LINE,
				LevelPickPanel.KEY_HOVER, UiTheme.INK if on else UiTheme.INK_SOFT, KEY_SIZE, 15)
			k.name = "HuntMain_" + String(m)
			k.pressed.connect(pick_main.bind(String(m)))
			row.add_child(k)
	if String(current.get("reason", "")) == P07HuntRun.REASON_OK:
		var cap := _line(P07HuntRun.tx("second"), UiTheme.INK_SOFT, "HuntSecondKey")
		_body.add_child(cap)
		var keys := UiTheme.hbox(10)
		keys.name = "HuntSecondKeys"
		keys.alignment = BoxContainer.ALIGNMENT_CENTER
		_body.add_child(keys)
		for m in current["options"]:
			var on := String(m) == String(current["second"])
			var k := UiTheme.flat_key(UiText.t("hunt.mark_" + String(m)), UiTheme.PAPER, LevelPickPanel.KEY_HOVER if on else LevelPickPanel.KEY_LINE,
				LevelPickPanel.KEY_HOVER, UiTheme.INK if on else UiTheme.INK_SOFT, KEY_SIZE, 15)
			k.name = "HuntSecond_" + String(m)
			k.disabled = chosen != ""     # 定了先取消再换
			k.pressed.connect(select.bind(String(m)))
			keys.add_child(k)
	for i in range(1, lines.size()):
		_body.add_child(_line(lines[i], UiTheme.INK, "HuntPlanLine%d" % i))
	if String(current.get("reason", "")) == P07HuntRun.REASON_OK and not P07HuntRun.SUBMIT_OPEN:
		_body.add_child(_line(P07HuntRun.tx("pending"), UiTheme.INK_SOFT, "HuntPending"))
	if chosen != "":
		_body.add_child(_line(P07HuntRun.tx("set") % UiText.t("hunt.mark_" + chosen), UiTheme.INK, "HuntSet"))
	var foot := UiTheme.hbox(16)
	foot.name = "HuntFoot"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(foot)
	if chosen != "":
		var undo := UiTheme.flat_key(P07HuntRun.tx("cancel"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, KEY_SIZE, 15)
		undo.name = "HuntCancel"
		undo.pressed.connect(func() -> void:
			chosen = ""
			cancelled.emit()
			select(String(current.get("second", ""))))
		foot.add_child(undo)
	elif String(current.get("reason", "")) == P07HuntRun.REASON_OK:
		var ok := UiTheme.flat_key(P07HuntRun.tx("confirm"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, KEY_SIZE, 15)
		ok.name = "HuntConfirm"
		ok.disabled = not P07HuntRun.SUBMIT_OPEN
		ok.pressed.connect(confirm)
		foot.add_child(ok)
	var shut := UiTheme.flat_key(P07HuntRun.tx("close"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK_SOFT, KEY_SIZE, 15)
	shut.name = "HuntClose"
	shut.pressed.connect(func() -> void: closed.emit())
	foot.add_child(shut)
	return current


## 改主目标：已定的分标立即作废（发 [signal cancelled]），副目标按新主目标刷新回默认
func pick_main(m: String) -> Dictionary:
	if m == String(current.get("main", "")):
		return current
	if chosen != "":
		chosen = ""
		cancelled.emit()
	main = m
	return select("")


## 「确认分标」：发 [signal submitted]，定下的副目标写在这一块上（换副目标前先取消）
func confirm() -> void:
	if String(current.get("reason", "")) != P07HuntRun.REASON_OK or not P07HuntRun.SUBMIT_OPEN:
		return
	chosen = String(current["second"])
	submitted.emit(chosen)
	select(chosen)


## 测试用：这一块现在的全部字
func text() -> String:
	var out: Array[String] = []
	for l in find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return "\n".join(out)


func _line(t: String, color: Color, id: String) -> Label:
	var l := UiTheme.make_wrapped(t, 14, color, WIDTH)
	l.name = id
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
