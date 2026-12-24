## HIDDEN-06 根下人家的窗：没进门先写清代价；进去是一块盖着根须的地板，先框 2×2，再按键砍。规则都在 [RootHouse]，这里只画和转交
class_name RootHouseBox
extends VBoxContainer

const WIDTH := 560

var _run: RunState = null
var _act: Callable     # func(act: StringName, at: Vector2i)
var _floor: RootHouseFloor = null
var _key: Button = null


func setup(run: RunState, act: Callable) -> void:
	_run = run
	_act = act
	UiTheme.spacing(self, 12)
	if RootHouse.inside(run):
		_room()
	else:
		_door()


#region 文字
static func title() -> String:
	return UiText.pick({"zh": "根下人家", "en": "The House Under the Roots"})


static func clue() -> String:
	return UiText.pick({"zh": "根须连着门框，门框连着门。", "en": "The roots run into a door frame, and the frame still holds a door."})


## 拔到几格老根、还不够深
static func hint() -> String:
	return UiText.pick({"zh": "底下好像连着什么，断了。", "en": "It seemed to be tied to something below. It snapped."})


static func bye() -> String:
	return UiText.pick({"zh": "你把门带上了。根须很快会把它忘掉。", "en": "You pull the door shut. The roots will soon forget it was there."})


static func enter_text() -> String:
	return UiText.pick({"zh": "钻进洞口", "en": "Climb into the hole"})


## 地图上那个点的记号；走过了就没有
static func label(run: RunState, id: int, detail := false) -> String:
	if run == null or run.root_house.is_empty() or run.root_house.done or run.root_house.node != id:
		return ""
	return "✦ " + title() + (UiText.pick({"zh": "：回到这里就能进去", "en": ": come back here to enter"}) if detail else "")


static func journal() -> String:
	return UiText.pick({"zh": "根下人家 · 埋在缠根林海底下的一间屋子。背包里的一片根须长出至少 %d 格老根，在路上拔起来，脚下就会露出洞口，每局一次。里面砍 %d 刀，带着修枝刀多 %d 刀；一件东西全露出来才拿得走。",
		"en": "The House Under the Roots · A room buried beneath the Tangled Wood. Let one patch of roots in your pack reach at least %d old cells, then pull it on the road, and a hole opens at your feet, once per run. You get %d cuts inside, plus %d with a Pruning Knife. An item is yours only once all of it is uncovered."}) \
		% [RootHouse.OPEN_OLD, RootHouse.CUTS, RootHouse.KNIFE_CUTS]


static func name_of(run: RunState, one: Dictionary) -> String:
	var def := run.items.get_def(StringName(String(one.id)))
	return Names.of(def) + (" ×%d" % one.n if int(one.n) > 1 else "")


func cost_text() -> String:
	return UiText.pick({"zh": "还能砍 %d 刀，每刀倒计时 −%d", "en": "%d cuts left, Countdown −%d each"}) % [RootHouse.cuts_left(_run), RootHouse.CUT_COST]
#endregion


func _door() -> void:
	_text("Line", clue())
	_text("Cost", cost_text())
	_text("Once", UiText.pick({"zh": "出来以后洞口就合上，剩下的拿不到了", "en": "Once you come out the hole closes, and whatever is left is lost"}))
	var keys := _keys()
	_action("Enter", UiText.pick({"zh": "进去", "en": "Enter"}), &"enter", UiPalette.Tier.PRIMARY, keys)
	_action("Stay", UiText.pick({"zh": "先不去", "en": "Not now"}), &"cancel", UiPalette.Tier.MINOR, keys)


func _room() -> void:
	if int(_run.root_house.cuts) == 0:
		_text("Line", UiText.pick({"zh": "桌子摆好了，四副碗筷。树是从第五把椅子上长出来的。", "en": "The table is laid for four. The tree grew out of the fifth chair."}))
	_floor = RootHouseFloor.of(_run)
	_floor.name = "Floor"
	_floor.picked.connect(func(_at: Vector2i) -> void: _key.disabled = false)
	add_child(_floor)
	BoardFrame.wrap(_floor, "plain_dark").size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_found()
	_text("Cost", cost_text())
	var keys := _keys()
	_key = UiTheme.make_button(UiText.pick({"zh": "砍开这一块", "en": "Cut here"}), func() -> void: _act.call(&"cut", _floor.cut), UiPalette.Tier.PRIMARY, 16)
	_key.name = "Cut"
	_key.disabled = true
	keys.add_child(_key)
	_action("Leave", UiText.pick({"zh": "带上门离开", "en": "Shut the door and leave"}), &"leave", UiPalette.Tier.MINOR, keys)


## 露出一角、还拿不走的
func _found() -> void:
	var names: Array[String] = []
	for one: Dictionary in _run.root_house.items:
		if not one.got and RootHouse.shown(_run, one) > 0:
			var tone := UiPalette.rarity_color(_run.items.get_def(StringName(String(one.id))).rarity).to_html(false)
			names.append("[color=#%s]%s[/color] %d/%d" % [tone, name_of(_run, one), RootHouse.shown(_run, one), RootHouse.cells_of(_run, one).size()])
	if not names.is_empty():
		_text("Found", UiText.pick({"zh": "露出一角：", "en": "Partly uncovered: "}) + "　".join(names))


func board() -> RootHouseFloor:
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
	var b := UiTheme.make_button(text, func() -> void: _act.call(act, Vector2i.ZERO), tier, 16)
	b.name = node_name
	to.add_child(b)
