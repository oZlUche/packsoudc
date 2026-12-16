## P07-L1-08 A2：战前屏「抢先一步」（[P07AndreusRushRun]）。拿着 01S1 的安德烈乌斯在战前屏多一枚「抢先一步」键，按下弹这一块。
## 头一句写抢先削多少、提前几秒，下一句写不抢先削多少（暗记两边都照加）；列背包里的武器，一件一键，按间隔自己出手的才能选
## （其余灰着、悬停说原因）；这一场整体不行（偷袭次数用完、不能偷袭）就只写原因、不给确认。
## 「抢先偷袭」发 [signal submitted]（战前屏交给 [method GameFlow.rush_battle]：再核一次、用掉一次偷袭并开战）；「关闭」什么都不动。
class_name P07AndreusRushRunPick
extends VBoxContainer

signal closed
signal submitted(uid: int)

const WIDTH := 460.0
const KEY_SIZE := Vector2(150, 34)

var data: Dictionary = {}
## 正在看的那件（0 = 没有能选的）
var current := 0
## 确认过一次（再按不重发）
var sent := false
var _body: VBoxContainer = null


## [param p_data] = [method P07AndreusRushRun.rush_rows]
func _init(p_data: Dictionary) -> void:
	data = p_data
	name = "RushRunPick"
	_body = UiTheme.vbox(8)
	_body.name = "RushBody"
	add_child(_body)
	select(first())


## 第一件能选的（没有 = 0）
func first() -> int:
	for row in data.get("rows", []):
		if String(row["why"]) == "":
			return int(row["uid"])
	return 0


## 换一件。返回此刻看的那件
func select(uid: int) -> int:
	current = uid
	var had := PickKey.focused_name(_body)     # QA-Faithless-Scout：重建后焦点回到原来那枚签
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_body.add_child(_line(P07AndreusRushRun.tx("lead") % [int(data.get("pct", 0)), TextTemplate.num(P07AndreusOpener.RUSH_SEC)], UiTheme.INK, "RushLead"))
	_body.add_child(_line(P07AndreusRushRun.tx("plain") % int(data.get("plain", 0)), UiTheme.INK_SOFT, "RushPlain"))
	var why := String(data.get("why", ""))
	var open := why == "" and first() > 0
	if why != "":
		_body.add_child(_line(why, UiTheme.INK, "RushClosed"))
	else:
		_body.add_child(_line(P07AndreusRushRun.tx("pick"), UiTheme.INK_SOFT, "RushPickKey"))
		var keys := UiTheme.hflow(10)
		keys.name = "RushKeys"
		keys.alignment = FlowContainer.ALIGNMENT_CENTER
		keys.custom_minimum_size.x = WIDTH
		_body.add_child(keys)
		for row in data.get("rows", []):
			var wid := int(row["uid"])
			var ok := String(row["why"]) == ""
			var k := PickKey.make(String(row["name"]), wid == current and ok, KEY_SIZE, 15)     # 已选深底浅字，悬停只换线，焦点外框（acceptance#star-window-pick）
			k.name = "RushWeapon_%d" % wid
			k.disabled = not ok
			k.tooltip_text = "" if ok else String(row["why"])
			k.pressed.connect(select.bind(wid))
			keys.add_child(k)
		if not open:
			_body.add_child(_line(P07AndreusRushRun.tx("none"), UiTheme.INK, "RushNone"))
	var foot := UiTheme.hbox(16)
	foot.name = "RushFoot"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(foot)
	if open:
		var ok_key := UiTheme.flat_key(P07AndreusRushRun.tx("confirm"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, Vector2(120, 34), 15)
		ok_key.name = "RushConfirm"
		ok_key.disabled = not _can(current) or sent
		ok_key.pressed.connect(confirm)
		foot.add_child(ok_key)
	var shut := UiTheme.flat_key(P07AndreusRushRun.tx("close"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK_SOFT, Vector2(120, 34), 15)
	shut.name = "RushClose"
	shut.pressed.connect(func() -> void: closed.emit())
	foot.add_child(shut)
	PickKey.refocus(_body, had)
	return current


func _can(uid: int) -> bool:
	if String(data.get("why", "")) != "" or uid <= 0:
		return false
	for row in data.get("rows", []):
		if int(row["uid"]) == uid:
			return String(row["why"]) == ""
	return false


## 「抢先偷袭」：发一次 [signal submitted]（再按不重发）
func confirm() -> void:
	if sent or not _can(current):
		return
	sent = true
	submitted.emit(current)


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
