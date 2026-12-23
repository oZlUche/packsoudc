## HIDDEN-03 冰下的路的窗：下去之前写明到对岸会冷到几级；下去以后一条路四格，冻箱那格二选一。
## 规则都在 [IceRoad]，这里只画和转交
class_name IceRoadBox
extends VBoxContainer

const WIDTH := 640
const STRIP := Vector2(640, 92)
const NAMES := [{"zh": "洞口", "en": "Hole"}, {"zh": "冻箱", "en": "Frozen Chest"}, {"zh": "深处", "en": "Depths"}, {"zh": "对岸", "en": "Far Bank"}]
const LINES := {
	IceRoad.HOLE: {"zh": "冰面在头顶上，有人的脚印从上面走过去。鞋底朝着你。",
		"en": "The ice is overhead. Someone's footprints cross it. The soles are facing you."},
	IceRoad.CHEST: {"zh": "箱子冻在水里，锁是开的。只差一点火。", "en": "A chest, frozen in the water. The lock is open. All it needs is a little fire."},
	IceRoad.EXIT: {"zh": "你推开一块冰。风一下子灌进来，你觉得暖和。", "en": "You push a slab of ice aside. The wind pours in. It feels warm."},
}

var _run: RunState = null
var _act: Callable     # func(act: StringName, arg: int)


func setup(run: RunState, act: Callable) -> void:
	_run = run
	_act = act
	add_theme_constant_override("separation", 12)
	if IceRoad.inside(run):
		_build_inside()
	else:
		_build_ask()


static func title() -> String:
	return UiText.pick({"zh": "冰下的路", "en": "The Road Under the Ice"})


static func clue() -> String:
	return UiText.pick({"zh": "冰是白的，只有这一块发黑。底下有空。", "en": "The ice is white, except for this one dark patch. It is hollow underneath."})


static func enter_text() -> String:
	return UiText.pick({"zh": "钻到冰下", "en": "Go under the ice"})


## 地图上那个点的记号；没认出来、已经走过就没有
static func label(run: RunState, id: int, detail := false) -> String:
	if run == null or run.ice_road.is_empty() or not run.ice_road.found or run.ice_road.done or run.ice_road.node != id:
		return ""
	var known: bool = run.ice_road.entered or run.ice_road_learned
	if not detail:
		return "✦ " + (title() if known else UiText.pick({"zh": "黑冰", "en": "Dark ice"}))
	return "✦ " + (title() + UiText.pick({"zh": "：到了就能下去，通到对岸", "en": ": go down once you arrive, it leads to the far bank"}) if known else clue())


static func journal() -> String:
	return UiText.pick({"zh": "冰下的路 · 冰封渡口的冰面底下有一条路通到对岸，不能回头。每走一格花 1 步倒计时、升 1 级寒意。半路有只冻住的箱子，带一件木料或布料就能烤开。再次遇到时，不搜也认得出 ✦ 入口。",
		"en": "The Road Under the Ice · A path beneath the Frozen Ford leads to the far bank, with no turning back. Each step costs 1 countdown and adds 1 level of chill. Halfway there is a frozen chest: bring a piece of wood or cloth to thaw it. From now on you recognize the ✦ entrance without searching."})


## 走到对岸会冷到几级、扣几点体力
static func cost_text(open: Dictionary, skip: Dictionary, level: int) -> String:
	var out := UiText.pick({"zh": "寒意 %d → %d 级", "en": "Chill %d → %d"}) % [level, skip["level"]]
	if int(skip["vitality"]) > 0:
		out += UiText.pick({"zh": "，体力 −%d", "en": ", Vitality −%d"}) % skip["vitality"]
	if open["level"] != skip["level"] or open["vitality"] != skip["vitality"]:
		out += UiText.pick({"zh": "；停下来烤箱子：%d 级", "en": "; if you stop to thaw the chest: %d"}) % open["level"]
		if int(open["vitality"]) > 0:
			out += UiText.pick({"zh": "，体力 −%d", "en": ", Vitality −%d"}) % open["vitality"]
	return out


func _build_ask() -> void:
	var skip := IceRoad.forecast(_run, false)
	_text("Line", clue(), 15)
	_text("Chill", cost_text(IceRoad.forecast(_run, true), skip, _level()), 17)
	var steps := UiText.pick({"zh": "通到对岸，不能回头。", "en": "It leads to the far bank. There is no turning back."})
	if int(skip["left"]) >= 0:
		steps += UiText.pick({"zh": "倒计时 −%d，到时还剩 %d", "en": " Countdown −%d, %d left on arrival"}) % [skip["steps"], skip["left"]]
	_text("Steps", steps, 15)
	var row := _row("Keys")
	_key(row, "Enter", enter_text(), &"enter", 0, UiPalette.Tier.PRIMARY)
	_key(row, "Cancel", UiText.pick({"zh": "先不去", "en": "Not now"}), &"cancel", 0, UiPalette.Tier.SECONDARY)


func _build_inside() -> void:
	var at: int = _run.ice_road.at
	var strip := Control.new()
	strip.name = "Road"
	strip.custom_minimum_size = STRIP
	strip.draw.connect(_draw_road.bind(strip, at))
	add_child(strip)
	for i in NAMES.size():
		var l := UiTheme.rich_block(int(STRIP.x / NAMES.size()), 15, "[center]%s[/center]" % UiText.pick(NAMES[i]))
		l.name = "Spot%d" % i
		l.position = Vector2(STRIP.x / NAMES.size() * i, 54)
		strip.add_child(l)
	if LINES.has(at):
		_text("Line", UiText.pick(LINES[at]), 15)
	var row := _row("Keys")
	if IceRoad.can_melt(_run):
		_melt_keys(row)
	if at == IceRoad.EXIT:
		_key(row, "Depart", UiText.pick({"zh": "推开冰面，上岸", "en": "Push the ice aside"}), &"depart", 0, UiPalette.Tier.PRIMARY)
		return
	var next := ChillModule.of(_run).climb_forecast(1 if IceRoad.next_climbs(_run) else 0)
	var walk := UiText.pick({"zh": "不管它，赶紧走", "en": "Leave it and hurry on"} if IceRoad.can_melt(_run) else {"zh": "往前走", "en": "Walk on"})
	walk += UiText.pick({"zh": "（寒意 %d → %d", "en": " (Chill %d → %d"}) % [_level(), next["level"]]
	if int(next["vitality"]) > 0:
		walk += UiText.pick({"zh": "，体力 −%d", "en": ", Vitality −%d"}) % next["vitality"]
	_key(row, "Walk", walk + UiText.pick({"zh": "）", "en": ")"}), &"walk", 0, UiPalette.Tier.SECONDARY if IceRoad.can_melt(_run) else UiPalette.Tier.PRIMARY)


## 每种能烧的材料一个键；一件都没有就一个灰键
func _melt_keys(row: HFlowContainer) -> void:
	var fuel := IceRoad.fuel(_run)
	if fuel.is_empty():
		_key(row, "Melt", UiText.pick({"zh": "烤化它（要一件木料或布料）", "en": "Thaw it (needs a piece of wood or cloth)"}), &"melt", 0, UiPalette.Tier.SECONDARY).disabled = true
	for inst in fuel:
		var b := _key(row, "Melt_%s" % inst.def.id, UiText.pick({"zh": "烤化它：%s ×1", "en": "Thaw it: %s ×1"}) % Names.of(inst.def), &"melt", inst.uid, UiPalette.Tier.SECONDARY)
		b.icon = ItemPainter.art_of(inst.def, 32.0)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 32)


func _level() -> int:
	return ChillModule.of(_run).level


func _text(node_name: String, text: String, px: int) -> void:
	var l := UiTheme.rich_block(WIDTH, px, text)
	l.name = node_name
	add_child(l)


func _row(node_name: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = node_name
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 8)
	add_child(row)
	return row


func _key(row: HFlowContainer, node_name: String, text: String, act: StringName, arg: int, tier: int) -> Button:
	var b := UiTheme.make_button(text, func() -> void: _act.call(act, arg), tier, 16)
	b.name = node_name
	row.add_child(b)
	return b


func _draw_road(strip: Control, at: int) -> void:
	var gap := STRIP.x / NAMES.size()
	var ink := UiPalette.DIM.darkened(0.4)
	for i in NAMES.size():
		var p := Vector2(gap * (i + 0.5), 30)
		if i > 0:
			strip.draw_line(p - Vector2(gap - 16, 0), p - Vector2(16, 0), Color(ink, 0.9 if i <= at else 0.35), 4.0, true)
		strip.draw_circle(p, 11.0, Color(ink, 0.9 if i <= at else 0.35), true, -1.0, true)
		if i == at:
			strip.draw_circle(p, 18.0, UiPalette.STAMINA, false, 4.0, true)     # 人在这儿
