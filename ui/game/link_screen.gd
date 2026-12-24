## LINK-01 打赢主图的核心以后问的一屏（[method GameFlow.offer_link]）：左边 3×3 是先送回营的一批，下面挑接着走去哪张图；右边背包。
## 拖进去、双击都行（同 [CartScreen]）。只有回营、接着走两个出口，收不起来
class_name LinkScreen
extends CartScreen

const TEXT := {
	"title": {"zh": "接着走？", "en": "Keep going?"},
	"bed": {"zh": "先送回营，后面输了也不丢", "en": "Sent home first. Safe even if you lose later."},
	"where": {"zh": "接着走去", "en": "Go on to"},
	"rule": {"zh": "敌人生命 +25%，找到的东西更好，升级要的经验多一半。出发回 1 点体力，走完这张就回营。",
		"en": "Enemies have 25% more Health, loot is better, and leveling takes half again as much XP. You recover 1 Vitality now and return to camp after this map."},
	"go": {"zh": "接着走", "en": "Keep going"},
	"home": {"zh": "回营", "en": "Return to camp"},
	"stay": {"zh": "暂不撤离", "en": "Stay for now"},     # BOSS-STAY-01
	"stay_tip": {"zh": "接着走这张图，之后回到首领这里再撤离", "en": "Keep exploring this map. Come back here to extract."},
	"home_tip": {"zh": "带着身上的东西成功撤离，摆在左边的也一起带回", "en": "Extract with everything you carry, including items on the left"},
	"big": {"zh": "把「%s」先送回营，占满这块", "en": "Send \"%s\" home. It takes up all the space."},
	"big_off": {"zh": "不送「%s」了", "en": "Leave \"%s\" behind"},
	"save_failed": {"zh": "保存失败，还没出发，东西都在", "en": "Save failed. You haven't left and still have everything."},
	"busy": {"zh": "现在走不了", "en": "You can't leave now"},
}
## 摆不上去的原因
const NOT_SENT := {
	MineCart.WHY_GONE: {"zh": "这件东西不在手上", "en": "You don't have that item"},
	MineCart.WHY_MERCHANT: {"zh": "「%s」还没买下", "en": "You haven't bought \"%s\""},
	MineCart.WHY_BAG: {"zh": "「%s」是包，不能先送回营", "en": "\"%s\" is a bag. It can't be sent home."},
	MineCart.WHY_RUN_ONLY: {"zh": "「%s」只在本趟有用，不能先送回营", "en": "\"%s\" is only useful during this run. It can't be sent home."},
	MineCart.WHY_COMMISSION: {"zh": "「%s」是委托要的东西，不能先送回营", "en": "\"%s\" is needed for a commission. It can't be sent home."},
	MineCart.WHY_BORROWED: {"zh": "「%s」是借来的，不能先送回营", "en": "\"%s\" is borrowed. It can't be sent home."},
	MineCart.WHY_KEPT: {"zh": "「%s」锁着或拿不下来，不能先送回营", "en": "\"%s\" is locked or can't be removed"},
	MineCart.WHY_SIZE: {"zh": "「%s」太大，摆不下", "en": "\"%s\" is too big"},
	"full": {"zh": "「%s」摆不下了", "en": "No room left for \"%s\""},
}

## 挑好一张，其余的淡下去
const OTHERS := 0.55

var _to: ChapterDef = null
var _big: Button = null
var _maps: Dictionary = {}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key)


func _title() -> String:
	return tx("title")


func _push_text() -> String:
	return tx("go")


func _put_key() -> String:
	return "act.to_home"


func _back_key() -> Button:
	var home := ScrollKey.make(tx("home"), to_camp)
	home.name = "Home"
	home.tooltip_text = tx("home_tip")
	return home


func first_things() -> Array:
	return [[CodexMet.LINKED, FirstMetNote.rect_of.bind(find_child("Home", true, false))]]


func _add_notes(left: Container) -> void:
	left.add_child(_wrapped(tx("bed"), 16, UiPalette.FG, 420))
	if _bed().big_id() != &"":     # TROPHY-01：没搬的大件可以占满这块送回去
		_big = UiTheme.make_stone_button("", toggle_big, true)
		_big.name = "BigKey"
		_big.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		left.add_child(_big)
	left.add_child(_wrapped(tx("where"), 18, UiPalette.FG, 420))
	var group := ButtonGroup.new()
	var grid := GridContainer.new()
	grid.name = "Maps"
	grid.columns = 2
	left.add_child(grid)
	var list := flow.link_targets()
	for c in list:
		var sky := Weather.of(flow.meta, c)
		var key := ScrollKey.make(Names.of(c) + (" · %s" % Weather.title(sky) if sky != &"" else ""), choose.bind(c))
		key.name = String(c.id)
		key.toggle_mode = true
		key.button_group = group
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(key)
		_maps[c.id] = key
	left.add_child(_wrapped(tx("rule"), 16, UiPalette.FG, 420))
	if list.size() == 1:
		choose(list[0])


func _bed() -> HomeBed:
	return _cart as HomeBed


#region 公开动作
func toggle_big() -> void:
	_bed().toggle_big()
	_refresh()


func take_back(uid: int) -> bool:
	if _bed().big != null and _bed().big.uid == uid:
		toggle_big()
		return true
	return super(uid)


func choose(c: ChapterDef) -> void:
	_to = c
	for id: StringName in _maps:
		(_maps[id] as Button).modulate.a = 1.0 if id == c.id else OTHERS
	(_maps[c.id] as Button).set_pressed_no_signal(true)
	_refresh()


## 接着走
func push() -> bool:
	if _to == null:
		return false
	var why := flow.take_link(_to)
	if why != "":
		warn(tx(why))
	return why == ""


## 回营
func to_camp() -> bool:
	return flow.link_home()


## 暂不撤离
func stay() -> bool:
	return flow.stay_after_boss()


## 只能挑一个，按 Esc 收不起来
func escape() -> bool:
	return false
#endregion


## 大件只能整个送，拖不进背包
func open(payload: Dictionary) -> void:
	super(payload)
	var later := ScrollKey.make(tx("stay"), stay)
	later.name = "Stay"
	later.tooltip_text = tx("stay_tip")
	find_child("Home", true, false).add_sibling(later)
	var rest := _drag.drop_filter
	_drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
		return (inst != _bed().big or target == _cart.bed) and bool(rest.call(inst, target))


func _why(key: String, inst: ItemInstance) -> String:
	if key == "":
		return ""
	var text := UiText.pick(NOT_SENT[key])
	return text % Names.of(inst.def) if text.contains("%s") else text


func _refresh() -> void:
	if _big != null:
		_big.text = tx("big_off" if _bed().big != null else "big") % Names.of(flow.items.get_def(_bed().big_id()))
	if _push != null:
		_push.disabled = _to == null
