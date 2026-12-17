## MOD-03 A2：实局背包里的「信仰战术预设」窗（背包浮窗的「战术预设」签打开）。只改这一趟的意向（[method GameFlow.bag_plan_set]），
## 不花费、不提交效果；遇敌后开战那一刻才按「本场改动 → 背包预设 → 原规则」交给原模块（[method GameFlow.bag_plan_apply]）。
## 借明按实例指定（名字后写 #编号区分同名件，换成同名另一件不继承）；分标的主 / 副目标偏好按按下先后排序。可撤销、可清空。
## 另给战前屏用：键上的字（[method key_hint]）和弹出选择里「本场不用 / 恢复背包预设」那一枚（[method off_key]）。
class_name P07BagPlanRun
extends Window

const DESIGN := Vector2i(720, 560)
const KEY_SIZE := Vector2(0, 34)
const INK_LIGHT := Color("f6e8cd")     # 深石板上的字（同试摆窗）
const INK_DIM := Color("d9c7a6")

const TEXT := {
	"zh": {"title": "信仰战术预设", "open": "战术预设", "none": "不指定", "main": "主目标偏好", "second": "副目标偏好",
		"undo": "撤销", "clear": "清空", "close": "收起", "note": "按下先后就是偏好顺序。遇敌时逐场重验，失效照原规则，不花费任何东西。",
		"bag": "（背包预设）", "off": "本场不用", "back": "恢复背包预设", "plan_sun": "接收借明：%s", "plan_hunt": "主目标 %s · 副目标 %s",
		"rule": "照原规则", "any": "原推荐", "gone": "（不在背包里了）"},
	"en": {"title": "Faith tactics plan", "open": "Tactics", "none": "None", "main": "Main mark order", "second": "Second mark order",
		"undo": "Undo", "clear": "Clear", "close": "Close", "note": "Press order is preference order. Each fight re-checks it; if it no longer holds, the usual rule applies. Nothing is spent.",
		"bag": " (bag plan)", "off": "Not this fight", "back": "Use bag plan", "plan_sun": "Receives the light: %s", "plan_hunt": "Main %s · second %s",
		"rule": "Usual rule", "any": "recommended", "gone": " (no longer in the bag)"},
}

var flow: GameFlow = null
var intents: Dictionary = {}
var _undo: Array = []
var _body: VBoxContainer = null


static func tx(key: String) -> String:
	var t: Dictionary = TEXT.get(UiText.lang, TEXT["zh"])
	return String(t.get(key, key))


## 这一趟有没有要预设的能力（日神借明或狩猎分标接受了试用）
static func available(run: RunState) -> bool:
	return run != null and not run.is_over() and (P07SunRun.active(run) or P07HuntRun.active(run))


## 在 [param host] 上开预设窗（独立窗口，开着时背包不收拖放）
static func open(host: Node, p_flow: GameFlow) -> P07BagPlanRun:
	var w := P07BagPlanRun.new()
	w.flow = p_flow
	host.add_child(w)
	w._start()
	return w


func _start() -> void:
	name = "BagPlanRun"
	title = tx("title")
	transient = true
	exclusive = true
	unresizable = true
	content_scale_size = DESIGN
	content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	close_requested.connect(close)
	var stone := PanelContainer.new()
	UiTheme.stone(stone, UiTheme.ART_STONE_SLATE, 0)
	add_child(stone)
	stone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 22)
	stone.add_child(pad)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pad.add_child(scroll)
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	intents = flow.bag_plan_intents()
	_build()
	size = DESIGN
	popup_centered(DESIGN)


func close() -> void:
	hide()
	queue_free()


#region editing（每一下都存档；撤销回到上一下）
func _change(next: Dictionary) -> void:
	_undo.append(intents.duplicate(true))
	intents = flow.bag_plan_set(next)
	_build()


func pick_sun(uid: int) -> void:
	var name_of := ""
	var id := ""
	for row in P07SunRun.receivers(flow.run)["rows"]:
		if int(row["uid"]) == uid:
			name_of = String(row["name"])
			var it := flow.run.board.get_item(uid)
			id = String(it.def.id) if it != null and it.def != null else ""
	_change(P07BagPlan.set_sun(intents, uid, id, name_of))


## 主 / 副目标偏好：没按过 = 排到最后，按过 = 拿掉
func toggle_mark(seconds: bool, mark: String) -> void:
	var h: Dictionary = intents.get(P07BagPlan.HUNT, {})
	var mains: Array = (h.get("mains", []) as Array).duplicate()
	var secs: Array = (h.get("seconds", []) as Array).duplicate()
	var list := secs if seconds else mains
	if list.has(mark):
		list.erase(mark)
	else:
		list.append(mark)
	_change(P07BagPlan.set_hunt(intents, mains, secs))


func clear_all() -> void:
	_change(P07BagPlan.empty_intents())


func undo() -> bool:
	if _undo.is_empty():
		return false
	intents = flow.bag_plan_set(_undo.pop_back())
	_build()
	return true
#endregion


#region building
func _build() -> void:
	if _body == null:
		return
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_body.add_child(_label(tx("note"), 15, INK_DIM, "Note"))
	var run := flow.run
	if P07SunRun.active(run):
		_body.add_child(_label(P07BagPlan.text(P07BagPlan.SUN, UiText.lang), 18, INK_LIGHT, "SunHead"))
		var row := _flow_row("SunRow")
		var chosen := int((intents.get(P07BagPlan.SUN, {}) as Dictionary).get("uid", 0))
		row.add_child(_key(tx("none"), chosen == 0, pick_sun.bind(0), "Sun_0"))
		for r in P07SunRun.receivers(run)["rows"]:
			var uid := int(r["uid"])
			var k := _key("%s #%d" % [String(r["name"]), uid], chosen == uid, pick_sun.bind(uid), "Sun_%d" % uid)
			if String(r["why"]) != "":
				k.tooltip_text = P07SunRunText.why_text(String(r["why"]))
			row.add_child(k)
		_body.add_child(row)
	if P07HuntRun.active(run):
		_body.add_child(_label(P07BagPlan.text(P07BagPlan.HUNT, UiText.lang), 18, INK_LIGHT, "HuntHead"))
		var h: Dictionary = intents.get(P07BagPlan.HUNT, {})
		for seconds in [false, true]:
			var list: Array = h.get("seconds" if seconds else "mains", [])
			_body.add_child(_label(tx("second" if seconds else "main"), 15, INK_LIGHT, "HuntSub%d" % int(seconds)))
			var row := _flow_row("HuntRow%d" % int(seconds))
			for m in HuntDismantle.MARKS:
				var mark := String(m)
				if mark == String(HuntDismantle.EXPOSED):
					continue
				var at := list.find(mark)
				var text := P07BagPlan.mark_name(mark) if at < 0 else "%d · %s" % [at + 1, P07BagPlan.mark_name(mark)]
				row.add_child(_key(text, at >= 0, toggle_mark.bind(seconds, mark), "Hunt%d_%s" % [int(seconds), mark]))
			_body.add_child(row)
	for line in summary(run, intents):
		_body.add_child(_label(line, 15, INK_LIGHT, "Plan"))
	var foot := _flow_row("Foot")
	var u := _key(tx("undo"), false, func(): undo(), "Undo")
	u.toggle_mode = false
	u.disabled = _undo.is_empty()
	foot.add_child(u)
	var c := _key(tx("clear"), false, clear_all, "Clear")
	c.toggle_mode = false
	c.disabled = intents == P07BagPlan.empty_intents()
	foot.add_child(c)
	var x := _key(tx("close"), false, close, "Close")
	x.toggle_mode = false
	foot.add_child(x)
	_body.add_child(foot)


## 预设现在写的是什么（不看敌情；遇敌后的实际结果在战前键上）
static func summary(run: RunState, p_intents: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if P07SunRun.active(run):
		var s: Dictionary = p_intents.get(P07BagPlan.SUN, {})
		if s.is_empty():
			out.append("%s：%s" % [P07BagPlan.text(P07BagPlan.SUN), tx("rule")] if UiText.lang == "zh" else "%s: %s" % [P07BagPlan.text(P07BagPlan.SUN, "en"), tx("rule")])
		else:
			var here := run.board != null and run.board.get_item(int(s["uid"])) != null
			out.append(tx("plan_sun") % ("%s #%d" % [String(s.get("name", "")), int(s["uid"])]) + ("" if here else tx("gone")))
	if P07HuntRun.active(run):
		var h: Dictionary = p_intents.get(P07BagPlan.HUNT, {})
		var secs: Array = h.get("seconds", [])
		if secs.is_empty():
			out.append("%s：%s" % [P07BagPlan.text(P07BagPlan.HUNT), tx("rule")] if UiText.lang == "zh" else "%s: %s" % [P07BagPlan.text(P07BagPlan.HUNT, "en"), tx("rule")])
		else:
			var mains: Array = h.get("mains", [])
			out.append(tx("plan_hunt") % [_marks(mains) if not mains.is_empty() else tx("any"), _marks(secs)])
	return out


static func _marks(list: Array) -> String:
	var names: Array[String] = []
	for m in list:
		names.append(P07BagPlan.mark_name(String(m)))
	return " > ".join(names)


func _label(text: String, px: int, color: Color, id: String) -> Label:
	var l := UiTheme.make_label(text, px, color)
	l.name = id
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(DESIGN.x - 70, 0)
	return l


func _flow_row(id: String) -> HFlowContainer:
	var r := HFlowContainer.new()
	r.name = id
	r.add_theme_constant_override("h_separation", 8)
	r.add_theme_constant_override("v_separation", 6)
	return r


func _key(text: String, on: bool, call: Callable, id: String) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.custom_minimum_size = KEY_SIZE
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(call)
	return b
#endregion


#region prebattle helpers
## 战前「借明 / 分标」键上的字：本场选定的照原样（调用方先写）；否则「本场不用」或背包预设的结果加注来源；都没有 = 原来的字
static func key_hint(p_flow: GameFlow, ability: String, base: String, set_fmt: String) -> String:
	if p_flow == null or p_flow.run == null:
		return base
	if p_flow.bag_plan_is_off(ability):
		return set_fmt % tx("off")
	var row := P07BagPlan.row_of(p_flow.bag_plan_rows(), ability)
	if row.is_empty() or not bool(row["use"]) or String(row["source"]) != P07BagPlan.SRC_BAG:
		return base
	var v: Dictionary = row["value"]
	var what := String(v.get("name", "")) if ability == P07BagPlan.SUN else P07BagPlan.mark_name(String(v.get("second", "")))
	return set_fmt % what + tx("bag")


## 战前弹出的选择里那一枚「本场不用」（已不用 =「恢复背包预设」）。这一项背包里没预设、也没设本场不用 = null
static func off_key(p_flow: GameFlow, ability: String, after: Callable) -> Button:
	if p_flow == null or p_flow.run == null:
		return null
	var off := p_flow.bag_plan_is_off(ability)
	if not off and (p_flow.bag_plan_intents().get(ability, {}) as Dictionary).is_empty():
		return null
	var b := UiTheme.flat_key(tx("back" if off else "off"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, Vector2(120, 34), 15)     # 同选择面板的键
	b.name = "BagPlanOff"
	b.pressed.connect(func() -> void:
		p_flow.bag_plan_off(ability, not off)
		after.call())
	return b
#endregion
