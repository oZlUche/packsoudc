## HIDDEN-05 云上驿站的窗：四个格子连成一张小图，点相邻的格子走过去；吊篮在下面一层的点里挑一个，栈道一键上去。
## 没进门时（[constant CloudStation.OUTSIDE]）只写两边各通往哪一层。规则都在 [CloudStation]，这里只画和转交
class_name CloudStationBox
extends VBoxContainer

const MAP_SIZE := Vector2(780, 200)
const KEY_SIZE := Vector2(120, 48)
const SPOTS: Array[Vector2] = [Vector2(100, 100), Vector2(330, 100), Vector2(620, 154), Vector2(620, 46)]
const NAMES := [{"zh": "入口", "en": "Entrance"}, {"zh": "驿站", "en": "Station"}, {"zh": "吊篮", "en": "Basket"}, {"zh": "栈道", "en": "Plank Road"}]
const LINES := {
	CloudStation.HALL: {"zh": "驿站的钟停在开饭的时候。锅还是热的，或者说，你希望它是热的。",
		"en": "The station clock stopped at mealtime. The pot is still warm, or you would like it to be."},
	CloudStation.BASKET: {"zh": "篮子只够坐一个人。绳子响了一路，像在数数。", "en": "The basket holds one. The rope creaks all the way, as if it were counting."},
	CloudStation.PLANK: {"zh": "木板隔一块少一块。你没有往下看。", "en": "Every other plank is missing. You do not look down."},
}

var _run: RunState = null
var _act: Callable     # func(act: StringName, arg: int)


func setup(run: RunState, act: Callable) -> void:
	_run = run
	_act = act
	add_theme_constant_override("separation", 12)
	_build()


#region 文字
static func title() -> String:
	return UiText.pick({"zh": "云上驿站", "en": "Station in the Clouds"})


static func clue() -> String:
	return UiText.pick({"zh": "一根绳子从云里垂下来，绳头是新磨断的。", "en": "A rope hangs down out of the cloud. Its end is freshly frayed."})


static func enter_text() -> String:
	return UiText.pick({"zh": "顺着绳子上去", "en": "Follow the rope up"})


## 地图上那个点的记号；没认出来、已经走掉就没有
static func label(run: RunState, id: int, detail := false) -> String:
	if run == null or run.cloud.is_empty() or not run.cloud.found or run.cloud.done or run.cloud.node != id:
		return ""
	var known: bool = run.cloud.entered or run.cloud_learned
	if not detail:
		return "✦ " + (title() if known else UiText.pick({"zh": "垂下的绳子", "en": "Hanging rope"}))
	return "✦ " + (title() + UiText.pick({"zh": "：到了就能进去", "en": ": enter once you arrive"}) if known else clue())


static func journal() -> String:
	return UiText.pick({"zh": "云上驿站 · 藏在雷鸣山径半山的云里。吊篮下到下面一层，落在哪个点自己挑；栈道往上越过一层。两边只能走一边。再次遇到时，不搜也认得出 ✦ 入口。",
		"en": "Station in the Clouds · Hidden in the clouds halfway up Thunder Ridge. The basket goes down one level to a point you pick; the plank road climbs past a level. You can only take one. From now on you recognize the ✦ entrance without searching."})


## 这一边通往哪一层、要付什么；走不了就写原因
static func route_line(run: RunState, slot: int) -> String:
	var row := CloudStation.row_of(run.map.get_node(run.cloud.node))
	var head := UiText.pick(NAMES[slot]) + UiText.pick({"zh": "：", "en": ": "})
	if CloudStation.locked(run, slot):
		return head + UiText.pick({"zh": "断了", "en": "broken"})
	match CloudStation.blocked(run, slot):
		&"row":
			return head + UiText.pick({"zh": "上面没有那么多层", "en": "the mountain has no level that far up"})
		&"spot":
			if slot == CloudStation.BASKET:
				return head + UiText.pick({"zh": "下面一层没有还能去的点", "en": "no point left to visit on the level below"})
			return head + UiText.pick({"zh": "那一层没有落脚的地方", "en": "nowhere to stand on that level"})
		&"life":
			return head + UiText.pick({"zh": "体力只剩 %d 点", "en": "only %d Vitality left"}) % run.vitality.current
	if slot == CloudStation.BASKET:
		return head + UiText.pick({"zh": "往下一层，到第 %d 层，自己挑一个点（倒计时 −%d）", "en": "down one level to level %d, to a point you pick (Countdown −%d)"}) \
			% [row, CloudStation.basket_cost(run, CloudStation.below(run)[0])]
	return head + UiText.pick({"zh": "往上越过一层，到第 %d 层的某个点（失去 %d 点体力）", "en": "up past a level to somewhere on level %d (lose %d Vitality)"}) \
		% [row + 1 + CloudStation.PLANK_ROWS, CloudStation.PLANK_COST]
#endregion


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var at: int = _run.cloud.at
	if at == CloudStation.OUTSIDE:
		_routes()
		var keys := UiTheme.hbox(12)
		keys.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(keys)
		_action("Enter", UiText.pick({"zh": "进去", "en": "Enter"}), &"enter", 0, true, UiPalette.Tier.PRIMARY, keys)
		_action("Stay", UiText.pick({"zh": "先不去", "en": "Not now"}), &"cancel", 0, true, UiPalette.Tier.MINOR, keys)
		return
	var board := Control.new()
	board.name = "Cloud"
	board.custom_minimum_size = MAP_SIZE
	board.draw.connect(_draw_links.bind(board))
	add_child(board)
	for slot in SPOTS.size():
		board.add_child(_spot(slot, at))
	if LINES.has(at):
		var body := UiTheme.rich_block(int(MAP_SIZE.x), 15, UiText.pick(LINES[at]))
		body.name = "Line"
		add_child(body)
	match at:
		CloudStation.ENTRY:
			_routes()
			_action("Leave", UiText.pick({"zh": "退回地图", "en": "Back to the map"}), &"leave", 0, true, UiPalette.Tier.MINOR)
		CloudStation.HALL:
			_routes()
		CloudStation.BASKET:
			_text("Route", route_line(_run, CloudStation.BASKET))
			_landing_row()
		CloudStation.PLANK:
			_text("Route", route_line(_run, CloudStation.PLANK))
			_cut_off()
			_action("Climb", UiText.pick({"zh": "走上栈道", "en": "Take the plank road"}), &"climb", 0, CloudStation.blocked(_run, CloudStation.PLANK) == &"")


func _routes() -> void:
	_text("BasketRoute", route_line(_run, CloudStation.BASKET))
	_text("PlankRoute", route_line(_run, CloudStation.PLANK))
	_cut_off()


## 走完栈道就再也到不了免费撤离点时，先说一声
func _cut_off() -> void:
	if CloudStation.blocked(_run, CloudStation.PLANK) != &"" or CloudStation.locked(_run, CloudStation.PLANK):
		return
	var warn: String = load("res://ui/game/map_screen.gd").oneway_line(OneWayExits.cut_off(_run, CloudStation.plank_node(_run)))
	if warn != "":
		_text("CutOff", UiText.pick(NAMES[CloudStation.PLANK]) + UiText.pick({"zh": "：", "en": ": "}) + CoinLabel.inline_bbcode(warn, 16))


func _text(node_name: String, text: String) -> void:
	var line := UiTheme.rich_block(int(MAP_SIZE.x), 15, text)
	line.name = node_name
	add_child(line)


func _spot(slot: int, at: int) -> Button:
	var text := UiText.pick(NAMES[slot])
	if CloudStation.locked(_run, slot):
		text += UiText.pick({"zh": " · 断", "en": " · Broken"})
	var here := slot == at
	var b := UiTheme.make_button(text, func() -> void: _act.call(&"walk", slot), UiPalette.Tier.SECONDARY, 15)
	b.name = "Spot%d" % slot
	b.custom_minimum_size = KEY_SIZE
	b.size = b.get_combined_minimum_size()
	b.resized.connect(func() -> void: b.position = SPOTS[slot] - b.size * 0.5)     # 字号跟着界面缩放：按实际大小居中
	b.position = SPOTS[slot] - b.size * 0.5
	b.disabled = not here and not CloudStation.can_walk(_run, slot)
	if here:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE     # 人就站在这儿：外面一圈，点了没事
		b.focus_mode = Control.FOCUS_NONE
		b.draw.connect(func() -> void: b.draw_rect(Rect2(Vector2.ZERO, b.size).grow(5.0), UiPalette.STAMINA, false, 4.0))
	return b


func _draw_links(board: Control) -> void:
	for a: int in CloudStation.LINKS:
		for b: int in CloudStation.LINKS[a]:
			if a < b:
				var shut := CloudStation.locked(_run, a) or CloudStation.locked(_run, b)
				board.draw_line(SPOTS[a], SPOTS[b], Color(UiPalette.DIM.darkened(0.4), 0.3 if shut else 0.9), 4.0, true)


func _action(node_name: String, text: String, act: StringName, arg: int, on: bool, tier: int = UiPalette.Tier.PRIMARY, to: Control = self) -> void:
	var b := UiTheme.make_button(text, func() -> void: _act.call(act, arg), tier, 16)
	b.name = node_name
	b.disabled = not on
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	to.add_child(b)


## 下面那一层照地图上的左右次序排开：能落的亮着，别的灰着
func _landing_row() -> void:
	var row := CloudStation.row_of(_run.map.get_node(_run.cloud.node)) - 1
	var nodes: Array[MapNode] = []
	for id in _run.map.node_ids():
		if CloudStation.row_of(_run.map.get_node(id)) == row:
			nodes.append(_run.map.get_node(id))
	nodes.sort_custom(func(a: MapNode, b: MapNode) -> bool: return int(a.layout.get("col", 0)) < int(b.layout.get("col", 0)))
	var open := CloudStation.below(_run)
	var line := UiTheme.hbox(6)
	line.name = "Landings"
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(line)
	for n in nodes:
		var key := MapNodeStyle.kind_key(n)
		if key == &"":
			key = n.type
		var id := n.id
		var b := UiTheme.make_button(NodeText.label_of(key), func() -> void: _act.call(&"ride", id), UiPalette.Tier.SECONDARY, 13)
		b.name = "Land%d" % id
		b.icon = MapNodeStyle.icon(key)
		b.expand_icon = false
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 32)
		b.custom_minimum_size = Vector2(64, 72)
		b.disabled = id not in open
		line.add_child(b)
