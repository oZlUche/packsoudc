## P07-L1-05：战前屏「日神 · 借明」（[P07SunRun]）。本趟接受了借明、还奉日神时，战前屏多一枚「借明」键，按下弹这一块。
## 列背包里的武器，一件一键，只有这一战能在夜里自己出手的能选（其余灰着、悬停说原因）；这一场昼夜含混就只写原因、不给确认。
## 「确认借明」发 [signal submitted]（战前屏交给 [method GameFlow.sun_run_submit]，绑到这一场）；定了以后写一句、给「取消借明」。
class_name P07SunRunPick
extends VBoxContainer

signal closed
signal submitted(uid: int)
signal cancelled
## 正在看的那件换了（QA-Sun-Run：战前屏在背包上描出它的原格）
signal looked(uid: int)

const WIDTH := 460.0
const KEY_SIZE := Vector2(150, 34)

var data: Dictionary = {}
## 这一场已定的那件（0 = 还没定）
var chosen := 0
## 正在看的那件
var current := 0
var _last := ""
var _body: VBoxContainer = null


## [param p_data] = [method P07SunRun.receivers]；[param p_last] = 上一场的账一句（没有 = 空）
func _init(p_data: Dictionary, p_chosen: int = 0, p_last: String = "") -> void:
	data = p_data
	chosen = p_chosen
	_last = p_last
	name = "SunRunPick"
	_body = UiTheme.vbox(8)
	_body.name = "SunRunBody"
	add_child(_body)
	select(chosen if chosen > 0 else first())


## 第一件能选的（没有 = 0）
func first() -> int:
	for row in data.get("rows", []):
		if String(row["why"]) == "":
			return int(row["uid"])
	return 0


## 换一件（只认能选的）。返回此刻看的那件
func select(uid: int) -> int:
	current = uid
	var had := PickKey.focused_name(_body)     # QA-Faithless-Scout：重建后焦点回到原来那枚签
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_body.add_child(_line(P07SunRun.tx("plan_lead") % TextTemplate.num(float(data.get("basic", 0.0))), UiTheme.INK, "SunPlanLead"))
	var why := String(data.get("why", ""))
	var open := why == "" and first() > 0
	if why != "":
		_body.add_child(_line(P07SunRunText.why_text(why), UiTheme.INK, "SunClosed"))
	else:
		_body.add_child(_line(P07SunRun.tx("pick"), UiTheme.INK_SOFT, "SunPickKey"))
		var keys := UiTheme.hflow(10)
		keys.name = "SunKeys"
		keys.alignment = FlowContainer.ALIGNMENT_CENTER
		keys.custom_minimum_size.x = WIDTH
		_body.add_child(keys)
		for row in data.get("rows", []):
			var wid := int(row["uid"])
			var ok := String(row["why"]) == ""
			var k := PickKey.make(String(row.get("label", row["name"])), wid == current and ok, KEY_SIZE, 15)     # 已选深底浅字（定了也实心），悬停只换线，焦点外框（acceptance#star-window-pick）
			k.name = "SunWeapon_%d" % wid
			k.disabled = not ok or chosen > 0     # 定了先取消再换
			k.tooltip_text = "" if ok else P07SunRunText.why_text(String(row["why"]))
			k.pressed.connect(select.bind(wid))
			keys.add_child(k)
		if not open:
			_body.add_child(_line(P07SunRun.tx("none"), UiTheme.INK, "SunNone"))
	if chosen > 0:
		_body.add_child(_line(P07SunRun.tx("set") % _name_of(chosen), UiTheme.INK, "SunSet"))
	if _last != "":
		_body.add_child(_line(_last, UiTheme.INK_SOFT, "SunLast"))
	var foot := UiTheme.hbox(16)
	foot.name = "SunFoot"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(foot)
	if chosen > 0:
		var undo := UiTheme.flat_key(P07SunRun.tx("cancel"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, Vector2(120, 34), 15)
		undo.name = "SunCancel"
		undo.pressed.connect(func() -> void:
			chosen = 0
			cancelled.emit()
			select(current))
		foot.add_child(undo)
	elif open:
		var ok_key := UiTheme.flat_key(P07SunRun.tx("confirm"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, Vector2(120, 34), 15)
		ok_key.name = "SunConfirm"
		ok_key.disabled = not _can(current)
		ok_key.pressed.connect(confirm)
		foot.add_child(ok_key)
	var shut := UiTheme.flat_key(P07SunRun.tx("close"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK_SOFT, Vector2(120, 34), 15)
	shut.name = "SunClose"
	shut.pressed.connect(func() -> void: closed.emit())
	foot.add_child(shut)
	PickKey.refocus(_body, had)
	looked.emit(current)
	return current


func _can(uid: int) -> bool:
	if String(data.get("why", "")) != "" or uid <= 0:
		return false
	for row in data.get("rows", []):
		if int(row["uid"]) == uid:
			return String(row["why"]) == ""
	return false


## 那件的叫法：同名的带所在格（[method P07SunRun.label_of]），旧数据没有就用名字
func _name_of(uid: int) -> String:
	for row in data.get("rows", []):
		if int(row["uid"]) == uid:
			return String(row.get("label", row["name"]))
	return "?"


## 「确认借明」：发 [signal submitted]，定下的那件写在这一块上（换之前先取消）
func confirm() -> void:
	if not _can(current):
		return
	chosen = current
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
