## HIDDEN-07 晃货舱的窗：没进门先写清代价；进去是一块地板，四边各一个键，点一边先看箱子会停在哪，再点一次（或按「往这边压」）才真压。
## 规则都在 [RollingHold]，这里只画和转交
class_name RollingHoldBox
extends VBoxContainer

const WIDTH := 560
const ARROWS := ["↑", "↓", "←", "→"]
const SIDES := ["Up", "Down", "Left", "Right"]

var _run: RunState = null
var _act: Callable     # func(act: StringName, dir: int)
var _floor: RollingHoldFloor = null
var _key: Button = null
var _sides: Array[Button] = []


func setup(run: RunState, act: Callable) -> void:
	_run = run
	_act = act
	UiTheme.spacing(self, 12)
	if RollingHold.inside(run):
		_room()
	else:
		_door()


#region 文字
static func title() -> String:
	return UiText.pick({"zh": "晃货舱", "en": "The Rolling Hold"})


static func clue() -> String:
	return UiText.pick({"zh": "门是平的。整条船只有这扇门是平的。", "en": "The door is level. It is the only level thing on this ship."})


## 在最底层歪着的时候搜索过一次
static func hint() -> String:
	return UiText.pick({"zh": "墙后头有东西跟着一起滑过去了。", "en": "Something slid along behind the wall when the ship did."})


static func bye() -> String:
	return UiText.pick({"zh": "身后又响了一声，这回没有滑过来。", "en": "One more thud behind you. This time nothing slides your way."})


static func enter_text() -> String:
	return UiText.pick({"zh": "推开舱门", "en": "Open the door"})


## 地图上那个点的记号；走过了就没有
static func label(run: RunState, id: int, detail := false) -> String:
	if not RollingHold.found(run) or run.rolling_hold.done or run.rolling_hold.node != id:
		return ""
	return "✦ " + title() + (UiText.pick({"zh": "：回到这里就能进去", "en": ": come back here to enter"}) if detail else "")


static func journal() -> String:
	return UiText.pick({"zh": "晃货舱 · 搁浅船骸最底层墙后的一间货舱。站在最底层的低舷上，等船从歪变平，脚下就会露出门，每局一次。里面最多压 %d 次，箱子一起往那边滑，滑进开着的舱口才拿得走。",
		"en": "The Rolling Hold · A cargo hold behind the wall on the lowest deck of the Stranded Hulk. Stand on the low side of the lowest deck until the ship levels out, and a door appears where you stand, once per run. You can tilt the hold %d times. Every crate slides that way together, and the ones that slide through the open hatch are yours."}) % RollingHold.PUSHES


static func short_of(run: RunState, good: Dictionary) -> String:
	return UiText.pick({"zh": "金币", "en": "Coins"}) if String(good.id) == "" else Names.of(run.items.get_def(StringName(String(good.id))))


static func name_of(run: RunState, good: Dictionary) -> String:
	return short_of(run, good) + (" ×%d" % good.n if int(good.n) > 1 else "")


static func coins_text(n: int) -> String:
	return UiText.pick({"zh": "箱子里是 %d 金", "en": "%d coins in the crate"}) % n


func cost_text() -> String:
	return UiText.pick({"zh": "还能压 %d 次，每次倒计时 −%d", "en": "%d tilts left, Countdown −%d each"}) % [RollingHold.pushes_left(_run), RollingHold.PUSH_COST]
#endregion


func _door() -> void:
	_text("Line", clue())
	_text("Cost", cost_text())
	_text("Once", UiText.pick({"zh": "出来以后门就关上，剩下的拿不到了", "en": "Once you come out the door shuts, and whatever is left is lost"}))
	var keys := _keys()
	_action("Enter", UiText.pick({"zh": "进去", "en": "Enter"}), &"enter", UiPalette.Tier.PRIMARY, keys)
	_action("Stay", UiText.pick({"zh": "先不去", "en": "Not now"}), &"cancel", UiPalette.Tier.MINOR, keys)


func _room() -> void:
	if int(_run.rolling_hold.pushes) == 0:
		_text("Line", UiText.pick({"zh": "货单钉在柱子上，最后一行写着：『小心轻放』。", "en": "The cargo list is nailed to a post. The last line reads: \"Handle with care.\""}))
	var grid := GridContainer.new()
	grid.name = "Room"
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(grid)
	_floor = RollingHoldFloor.of(_run)
	_floor.name = "Floor"
	for d in RollingHold.DIRS.size():
		_sides.append(_side(d))
	for cell: Control in [Control.new(), _sides[0], Control.new(), _sides[2], _floor, _sides[3], Control.new(), _sides[1], Control.new()]:
		grid.add_child(cell)
	_text("Cost", cost_text())
	var keys := _keys()
	_key = UiTheme.make_button(UiText.pick({"zh": "往这边压", "en": "Tilt this way"}), func() -> void: _act.call(&"push", _floor.dir), UiPalette.Tier.PRIMARY, 16)
	_key.name = "Push"
	_key.disabled = true
	keys.add_child(_key)
	_action("Leave", UiText.pick({"zh": "带上门离开", "en": "Shut the door and leave"}), &"leave", UiPalette.Tier.MINOR, keys)


func _side(d: int) -> Button:
	var b := UiTheme.make_button(ARROWS[d], choose.bind(d), UiPalette.Tier.MINOR, 18)
	b.name = SIDES[d]
	b.disabled = not RollingHold.can_push(_run, d)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## 点一边：先画出会停在哪；同一边再点一次就压过去
func choose(d: int) -> void:
	if not RollingHold.can_push(_run, d):
		return
	if _floor.dir == d:
		_act.call(&"push", d)
		return
	_floor.aim(d)
	_key.disabled = false


func board() -> RollingHoldFloor:
	return _floor


func _text(node_name: String, text: String) -> void:
	var l := UiTheme.rich_block(WIDTH, 15, text)
	l.name = node_name
	add_child(l)


func _keys() -> HBoxContainer:
	var keys := UiTheme.hbox(12)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(keys)
	return keys


func _action(node_name: String, text: String, act: StringName, tier: int, to: Control) -> void:
	var b := UiTheme.make_button(text, func() -> void: _act.call(act, 0), tier, 16)
	b.name = node_name
	to.add_child(b)
