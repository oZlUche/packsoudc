## HIDDEN-02 停摆夹层的窗：五个格子连成一张小图，点相邻的格子走过去；停住的钟、发条柜、出口各有自己的一下。
## 规则都在 [StillLoft]，这里只画和转交
class_name StillLoftBox
extends VBoxContainer

const MAP_SIZE := Vector2(780, 220)
const KEY_SIZE := Vector2(120, 48)
const SPOTS: Array[Vector2] = [Vector2(80, 110), Vector2(246, 110), Vector2(462, 48), Vector2(462, 172), Vector2(690, 110)]
const NAMES := [
	{"zh": "入口", "en": "Entrance"}, {"zh": "岔口", "en": "Fork"}, {"zh": "停住的钟", "en": "Stopped Clock"},
	{"zh": "发条柜", "en": "Cabinet"}, {"zh": "出口", "en": "Exit"},
]
const LINES := {
	StillLoft.ENTRY: {"zh": "你侧身挤进去。身后的滴答声，断了。", "en": "You squeeze in sideways. Behind you, the ticking stops."},
	StillLoft.CLOCK: {"zh": "指针停在七点。表盘上有个干净的指印，像是有人试过，又收了手。",
		"en": "The hands stand at seven. There is one clean fingerprint on the dial, as if someone tried, then thought better of it."},
	StillLoft.CABINET: {"zh": "抽屉都贴了签，字迹工整。最后一格写着：别拿这格。里头是空的。",
		"en": "Every drawer is labeled in a neat hand. The last one reads: not this one. It is empty."},
	StillLoft.EXIT: {"zh": "滴答。滴答。你想不起刚才安静了多久。", "en": "Tick. Tick. You can't recall how long it was quiet."},
}

var _run: RunState = null
var _act: Callable     # func(act: StringName, arg: int)


func setup(run: RunState, act: Callable) -> void:
	_run = run
	_act = act
	add_theme_constant_override("separation", 12)
	_build()


static func title() -> String:
	return UiText.pick({"zh": "停摆夹层", "en": "The Still Loft"})


static func clue() -> String:
	return UiText.pick({"zh": "三枚齿轮的齿印，只有中间那枚是新的。", "en": "Three gears left their marks. Only the middle one is fresh."})


static func enter_text() -> String:
	return UiText.pick({"zh": "钻进齿轮缝", "en": "Slip between the gears"})


## 地图上那个点的记号；没认出来、已经走过出口就没有
static func label(run: RunState, id: int, detail := false) -> String:
	if run == null or run.loft.is_empty() or not run.loft.found or run.loft.done or run.loft.node != id:
		return ""
	var known: bool = run.loft.entered or run.loft_learned
	if not detail:
		return "✦ " + (title() if known else UiText.pick({"zh": "新齿印", "en": "Fresh gear marks"}))
	return "✦ " + (title() + UiText.pick({"zh": "：到了就能进去", "en": ": enter once you arrive"}) if known else clue())


static func journal() -> String:
	return UiText.pick({"zh": "停摆夹层 · 机关沙漏的两层齿轮之间，钟是停的，走动不花倒计时。停住的钟和发条柜只能去一边。再次遇到时，不搜也认得出 ✦ 入口。",
		"en": "The Still Loft · Between two layers of gears in the Clockwork Hourglass, the clock has stopped, so walking costs no countdown. You can only visit the Stopped Clock or the Cabinet. From now on you recognize the ✦ entrance without searching."})


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var at: int = _run.loft.at
	var board := Control.new()
	board.name = "Loft"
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
		StillLoft.ENTRY:
			_action("Leave", UiText.pick({"zh": "退回地图", "en": "Back to the map"}), &"leave", 0, true, UiPalette.Tier.MINOR)
		StillLoft.CLOCK:
			var gain: int = _run.loft.wound if _run.loft.wound > 0 else StillLoft.wind_gain(_run)
			var done: bool = _run.loft.wound > 0
			_action("Wind", UiText.pick({"zh": "已拨回：倒计时 +%d", "en": "Turned back: Countdown +%d"} if done else {"zh": "拨回指针（倒计时 +%d）", "en": "Turn the hands back (Countdown +%d)"}) % gain,
				&"wind", 0, StillLoft.can_wind(_run))
		StillLoft.CABINET:
			_drawers()
		StillLoft.EXIT:
			var far := StillLoft.exit_node(_run) >= 0
			_action("Depart", UiText.pick({"zh": "从另一头钻出去", "en": "Climb out the far side"} if far else {"zh": "绕回入口", "en": "Circle back to the entrance"}), &"depart", 0, true)


func _spot(slot: int, at: int) -> Button:
	var text := UiText.pick(NAMES[slot])
	if StillLoft.locked(_run, slot):
		text += UiText.pick({"zh": " · 锁", "en": " · Locked"})
	var here := slot == at
	var b := UiTheme.make_button(text, func() -> void: _act.call(&"walk", slot), UiPalette.Tier.SECONDARY, 15)
	b.name = "Spot%d" % slot
	b.custom_minimum_size = KEY_SIZE
	b.size = b.get_combined_minimum_size()
	b.resized.connect(func() -> void: b.position = SPOTS[slot] - b.size * 0.5)     # 字号跟着界面缩放：按实际大小居中
	b.position = SPOTS[slot] - b.size * 0.5
	b.disabled = not here and not StillLoft.can_walk(_run, slot)
	if here:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE     # 人就站在这儿：外面一圈，点了没事
		b.focus_mode = Control.FOCUS_NONE
		b.draw.connect(func() -> void: b.draw_rect(Rect2(Vector2.ZERO, b.size).grow(5.0), UiPalette.STAMINA, false, 4.0))
	return b


func _draw_links(board: Control) -> void:
	for a: int in StillLoft.LINKS:
		for b: int in StillLoft.LINKS[a]:
			if a < b:
				var shut := StillLoft.locked(_run, a) or StillLoft.locked(_run, b)
				board.draw_line(SPOTS[a], SPOTS[b], Color(UiPalette.DIM.darkened(0.4), 0.3 if shut else 0.9), 4.0, true)


func _action(node_name: String, text: String, act: StringName, arg: int, on: bool, tier: int = UiPalette.Tier.PRIMARY) -> void:
	var b := UiTheme.make_button(text, func() -> void: _act.call(act, arg), tier, 16)
	b.name = node_name
	b.disabled = not on
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(b)


func _drawers() -> void:
	var taken: String = _run.loft.taken
	if taken == "":
		var head := UiTheme.rich_block(int(MAP_SIZE.x), 14, UiText.pick({"zh": "挑一件带走（倒计时 −%d）", "en": "Take one (Countdown −%d)"}) % StillLoft.SEARCH_COST)
		head.name = "Price"
		add_child(head)
	var row := UiTheme.hbox(12)
	row.name = "Drawers"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	for i in _run.loft.items.size():
		var id: String = _run.loft.items[i]
		var def := _run.items.get_def(StringName(id))
		if def == null:
			continue
		var b := UiTheme.make_button(Names.of(def), func() -> void: _act.call(&"take", i), UiPalette.Tier.SECONDARY, 15)
		b.name = "Take%d" % i
		b.icon = ItemPainter.art_of(def, 40.0)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 40)
		b.custom_minimum_size = Vector2(172, 56)
		b.disabled = not StillLoft.can_take(_run)
		b.tooltip_text = Names.of(def)
		if taken == id:
			b.modulate.a = 0.45     # 抽屉空了
		row.add_child(b)
