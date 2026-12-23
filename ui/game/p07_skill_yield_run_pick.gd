## P07-L1-12：战前屏「让手」（[P07SkillYieldRun]）。接受了让手的一趟，战前屏多一枚「让手」键，按下弹这一块：
## 先一句让手做什么，再列背包里的武器（格位、第几个出手、耗多少耐力、冷却几秒），选一件「让出」、一件「接手」；
## 下面写「X 让给 Y」或不行的原因（L2-06 的判定原样），可以换方向、定下、取消让手、关闭。
## 「定下」发 [signal submitted]，「取消让手」发 [signal cancelled]（战前屏交给 [GameFlow] 存盘），「关闭」什么都不动。
class_name P07SkillYieldRunPick
extends VBoxContainer

signal closed
signal submitted(yielder: int, receiver: int)
signal cancelled

const WIDTH := 600.0
const KEY_SIZE := Vector2(150, 34)

## [method P07SkillYieldRun.rows]
var rows: Array = []
## 判一对的 Callable(yielder, receiver) -> String（"" = 行，否则原因的字）
var judge: Callable
## 此刻选的两件（0 = 没选）
var yielder := 0
var receiver := 0
## 已定下了一对（给「取消让手」）
var has_plan := false
## 定过的两件挪了或换了（写一句提示）
var stale := false
## 上一场的账一句（空 = 不写）
var last := ""
var _body: VBoxContainer = null


func _init(p_rows: Array, p_judge: Callable, plan: Dictionary = {}, p_stale: bool = false, p_last: String = "") -> void:
	last = p_last
	rows = p_rows
	judge = p_judge
	stale = p_stale
	name = "SkillYieldRunPick"
	has_plan = not plan.is_empty()
	if has_plan:
		yielder = int(plan["yielder"]["uid"])
		receiver = int(plan["receiver"]["uid"])
	elif rows.size() >= 2:
		yielder = int(rows[0]["uid"])
		receiver = int(rows[1]["uid"])
	_body = UiTheme.vbox(8)
	_body.name = "YieldBody"
	add_child(_body)
	_build()


## 这一对行不行（"" = 行）
func why() -> String:
	if yielder == 0 or receiver == 0:
		return P07SkillYieldRun.why_text(String(P07SkillYield.R_MISSING))
	return String(judge.call(yielder, receiver))


func pick_from(uid: int) -> void:
	yielder = uid
	_build()


func pick_to(uid: int) -> void:
	receiver = uid
	_build()


## 换方向
func swap() -> void:
	var y := yielder
	yielder = receiver
	receiver = y
	_build()


func confirm() -> void:
	if why() == "":
		submitted.emit(yielder, receiver)


func cancel_plan() -> void:
	has_plan = false
	cancelled.emit()
	_build()


func _name_of(uid: int) -> String:
	for r in rows:
		if int(r["uid"]) == uid:
			return String(r["label"])
	return "?"


func _build() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_body.add_child(_line(P07SkillYieldRun.tx("pick_lead"), UiTheme.INK, "YieldLead"))
	if last != "":
		_body.add_child(_line(last, UiTheme.INK, "YieldLast"))
	if stale:
		_body.add_child(_line(P07SkillYieldRun.tx("stale"), UiTheme.INK, "YieldStale"))
	if rows.size() < 2:
		_body.add_child(_line(P07SkillYieldRun.tx("none"), UiTheme.INK, "YieldNone"))
	else:
		for r in rows:
			var at: Array = r["at"]
			var t := P07SkillYieldRun.tx("row") % [String(r["name"]), int(at[0]), int(at[1]), int(r["order"]), TextTemplate.num(StatMath.to_float(int(r["cost"]))),
				TextTemplate.num(StatMath.to_float(int(r["cd"]))) if int(r["cd"]) >= 0 else "-"]
			_body.add_child(_line(t, UiTheme.INK_SOFT, "YieldRow_%d" % int(r["uid"])))
		_body.add_child(_keys("YieldFrom", yielder, pick_from))
		_body.add_child(_keys("YieldTo", receiver, pick_to))
		var w := why()
		var head := P07SkillYieldRun.tx("pair") % [_name_of(yielder), _name_of(receiver)]
		_body.add_child(_line(head if w == "" else "%s：%s" % [head, w], UiTheme.INK, "YieldPair"))
	var foot := UiTheme.hbox(12)
	foot.name = "YieldFoot"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(foot)
	if rows.size() >= 2:
		foot.add_child(_key(P07SkillYieldRun.tx("swap"), "YieldSwap", swap))
		var ok := _key(P07SkillYieldRun.tx("confirm"), "YieldConfirm", confirm)
		ok.disabled = why() != ""
		foot.add_child(ok)
	if has_plan:
		foot.add_child(_key(P07SkillYieldRun.tx("cancel"), "YieldCancel", cancel_plan))
	foot.add_child(_key(P07SkillYieldRun.tx("close"), "YieldClose", func() -> void: closed.emit()))


## 一排武器键（[param prefix]_<uid>），[param on] 是选中的那件
func _keys(prefix: String, on: int, act: Callable) -> Control:
	var box := UiTheme.vbox(4)
	box.name = prefix
	box.add_child(_line(P07SkillYieldRun.tx("w_" + prefix), UiTheme.INK_SOFT, prefix + "Head"))
	var keys := UiTheme.hflow(10)
	keys.alignment = FlowContainer.ALIGNMENT_CENTER
	keys.custom_minimum_size.x = WIDTH
	box.add_child(keys)
	for r in rows:
		var uid := int(r["uid"])
		var k := UiTheme.flat_key(String(r["label"]), UiTheme.PAPER, LevelPickPanel.KEY_HOVER if uid == on else LevelPickPanel.KEY_LINE,
			LevelPickPanel.KEY_HOVER, UiTheme.INK if uid == on else UiTheme.INK_SOFT, KEY_SIZE, 15)
		k.name = "%s_%d" % [prefix, uid]
		k.pressed.connect(act.bind(uid))
		keys.add_child(k)
	return box


func _key(t: String, id: String, act: Callable) -> Button:
	var k := UiTheme.flat_key(t, UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, Vector2(120, 34), 15)
	k.name = id
	k.pressed.connect(act)
	return k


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
