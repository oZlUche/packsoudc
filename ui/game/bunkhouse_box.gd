## HIDDEN-04 老班房的窗：五格小图、矿车或工具柜、出口。规则都在 [Bunkhouse]，这里只画和转交；装车另开一屏（[CartScreen]）
class_name BunkhouseBox
extends VBoxContainer

const WIDTH := int(HideoutMap.SIZE.x)
const NAMES := [
	{"zh": "入口", "en": "Entrance"}, {"zh": "班房", "en": "Bunkhouse"}, {"zh": "矿车", "en": "Mine Cart"},
	{"zh": "工具柜", "en": "Tool Locker"}, {"zh": "出口", "en": "Exit"},
]
const LINES := {
	Bunkhouse.BUNKS: {"zh": "桌上六副碗筷，摆得整整齐齐。灰也落得整整齐齐。",
		"en": "Six bowls and six pairs of chopsticks, set out neatly. The dust has settled just as neatly."},
	Bunkhouse.TOOLS: {"zh": "每把工具都刻了名字。有一把刻了又划掉。", "en": "Every tool has a name carved in it. On one, the name was carved, then scratched out."},
	Bunkhouse.EXIT: {"zh": "你把门带上。里头传来一声响，像有人挂上了什么。",
		"en": "You pull the door shut. Something clinks inside, as if someone hung a thing back on its hook."},
}
const PUSHED := {"zh": "刹车一松，它自己就动了。像是等了很久。", "en": "You let off the brake and it rolls away by itself, as if it had been waiting a long time."}
const NO_CART := {
	Bunkhouse.NO_EXTRACT: {"zh": "没有免费撤离点，车没处去", "en": "There is no free extraction point to send it to"},
	Bunkhouse.CLOSED: {"zh": "免费撤离点已经关闭", "en": "The free extraction point has closed"},
	Bunkhouse.FLOODED: {"zh": "免费撤离点已经被淹", "en": "The free extraction point is flooded"},
}

var _run: RunState = null
var _act: Callable     # func(act: StringName, arg: int)


func setup(run: RunState, act: Callable) -> void:
	_run = run
	_act = act
	add_theme_constant_override("separation", 12)
	_build()


static func title() -> String:
	return UiText.pick({"zh": "老班房", "en": "The Old Bunkhouse"})


static func clue() -> String:
	return UiText.pick({"zh": "岩壁上钉着一排挂钩，只有一个空着。", "en": "A row of hooks is nailed to the rock. Only one is empty."})


static func enter_text() -> String:
	return UiText.pick({"zh": "推开暗门", "en": "Push the hidden door"})


## 地图上那个点的记号；没认出来、已经走过出口就没有
static func label(run: RunState, id: int, detail := false) -> String:
	if run == null or run.bunkhouse.is_empty() or not run.bunkhouse.found or run.bunkhouse.done or run.bunkhouse.node != id:
		return ""
	var known: bool = run.bunkhouse.entered or run.bunkhouse_learned
	if not detail:
		return "✦ " + (title() if known else UiText.pick({"zh": "空挂钩", "en": "Empty hook"}))
	return "✦ " + (title() + UiText.pick({"zh": "：到了就能进去", "en": ": enter once you arrive"}) if known else clue())


static func journal() -> String:
	return UiText.pick({"zh": "老班房 · 沉根矿井深处的一间班房，每走一格花 1 步倒计时。矿车和工具柜只能去一边：矿车把一车东西送到免费撤离点的地上，只推一次；工具柜里挑一件带走。再次遇到时，不搜也认得出 ✦ 入口。",
		"en": "The Old Bunkhouse · A room deep in the Sunken Mine. Each step inside costs 1 countdown. You can only visit the Mine Cart or the Tool Locker: the cart sends one load to the ground at the free extraction point, once; from the locker you take one item. From now on you recognize the ✦ entrance without searching."})


## 车送到哪、那里还能去多久
static func cart_text(target: Dictionary) -> String:
	if target.why != "":
		return UiText.pick(NO_CART[target.why])
	var out := UiText.pick({"zh": "送到免费撤离点的地上，走到那里再捡。只推一次。", "en": "It goes to the ground at the free extraction point. Pick it up there. You can only do this once."})
	var limits: Array[String] = []
	if target.closes >= 0:
		limits.append(UiText.pick({"zh": "再过 %d 步关闭", "en": "closes in %d steps"}) % target.closes)
	if target.flood >= 0:
		limits.append(UiText.pick({"zh": "再过 %d 步被淹", "en": "floods in %d steps"}) % target.flood)
	if not limits.is_empty():
		out += UiText.pick({"zh": "那里%s。", "en": " That point %s."}) % UiText.pick({"zh": "，", "en": " and "}).join(limits)
	return out


func _build() -> void:
	var at: int = _run.bunkhouse.at
	add_child(HideoutMap.make(NAMES, Bunkhouse.LINKS, at, func(slot: int) -> bool: return Bunkhouse.locked(_run, slot),
		func(slot: int) -> bool: return Bunkhouse.can_walk(_run, slot), func(slot: int) -> void: _act.call(&"walk", slot)))
	if LINES.has(at):
		_text("Line", UiText.pick(LINES[at]))
	match at:
		Bunkhouse.ENTRY:
			_text("Price", UiText.pick({"zh": "每走一格：倒计时 −%d", "en": "Each step: Countdown −%d"}) % Bunkhouse.STEP_COST)
			_action("Leave", UiText.pick({"zh": "退回地图", "en": "Back to the map"}), &"leave", true, UiPalette.Tier.MINOR)
		Bunkhouse.CART:
			_text("Cart", UiText.pick(PUSHED) if _run.bunkhouse.sent else cart_text(Bunkhouse.cart_target(_run)))
			_action("Load", UiText.pick({"zh": "已经推走", "en": "Already sent"} if _run.bunkhouse.sent else {"zh": "装车", "en": "Load the cart"}), &"load", Bunkhouse.can_load(_run))
		Bunkhouse.TOOLS:
			add_child(StillLoftBox.drawer_row(_run, _run.bunkhouse.items, _run.bunkhouse.taken, Bunkhouse.can_take(_run), _act))
		Bunkhouse.EXIT:
			var far := Bunkhouse.exit_node(_run) >= 0
			_action("Depart", UiText.pick({"zh": "从上面一层出去", "en": "Climb out one level up"} if far else {"zh": "绕回入口", "en": "Circle back to the entrance"}), &"depart", true)


func _text(node_name: String, text: String) -> void:
	var l := UiTheme.rich_block(WIDTH, 15, text)
	l.name = node_name
	add_child(l)


func _action(node_name: String, text: String, act: StringName, on: bool, tier: int = UiPalette.Tier.PRIMARY) -> void:
	var b := UiTheme.make_button(text, func() -> void: _act.call(act, 0), tier, 16)
	b.name = node_name
	b.disabled = not on
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(b)
