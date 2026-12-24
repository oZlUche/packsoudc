## HIDDEN-04 装车屏：叠在地图上的一层（[method GameFlow.open_cart]）。左边是 4×2 的车斗，写着送到哪；右边是背包。
## 拖进去、双击都行，放不进去的说原因。推下去才送走；没推就收起的退回背包，放不下落地。做法同火堆屏
class_name CartScreen
extends GameScreen

const WHY := {
	MineCart.WHY_GONE: {"zh": "这件东西不在手上", "en": "You don't have that item"},
	MineCart.WHY_MERCHANT: {"zh": "「%s」还没买下", "en": "You haven't bought \"%s\""},
	MineCart.WHY_BAG: {"zh": "「%s」是包，不能装车", "en": "\"%s\" is a bag. It can't go in the cart."},
	MineCart.WHY_RUN_ONLY: {"zh": "「%s」只在本趟有用，不能装车", "en": "\"%s\" is only useful during this run. It can't go in the cart."},
	MineCart.WHY_COMMISSION: {"zh": "「%s」是委托要的东西，不能装车", "en": "\"%s\" is needed for a commission. It can't go in the cart."},
	MineCart.WHY_BORROWED: {"zh": "「%s」是借来的，不能装车", "en": "\"%s\" is borrowed. It can't go in the cart."},
	MineCart.WHY_KEPT: {"zh": "「%s」锁着或拿不下来，不能装车", "en": "\"%s\" is locked or can't be removed"},
	MineCart.WHY_SIZE: {"zh": "「%s」太大，车斗放不下", "en": "\"%s\" is too big for the cart"},
	"full": {"zh": "车斗里放不下「%s」了", "en": "No room left in the cart for \"%s\""},
}
const FAILED := {
	"busy": {"zh": "现在推不了车", "en": "You can't push the cart now"},
	"readonly": {"zh": "这份存档只能看，不能推车", "en": "This save is read-only"},
	"save_failed": {"zh": "保存失败，车没推走，东西都还在。", "en": "Save failed. The cart didn't move and you still have everything."},
}
const DROPPED := {"zh": "背包放不下，%s放在了地上", "en": "No room in your pack: %s left on the Ground"}

var _cart: MineCart = null
var _view: InventoryView = null
var _inv: InventoryPanelScript = null
var _push: Button = null


func open(_payload: Dictionary) -> void:
	_cart = flow.run.cart
	var panel := _centered_panel(Vector2.ZERO)
	_frame_title(_title())
	var row := _hbox(24)
	panel.add_child(row)

	var left := _vbox(8)
	row.add_child(left)
	_view = InventoryView.make(_cart.bed, font)
	_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(_view)
	BoardFrame.wrap(_view)
	_add_notes(left)
	var keys := _hbox(8)
	_push = ScrollKey.primary(_push_text(), push)
	_push.name = "Push"
	keys.add_child(_push)
	keys.add_child(_back_key())
	left.add_child(keys)

	_inv = _mount_bag(row, _view, _cart.bed)
	_inv.quick_pick = _pick_cart
	_view.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: take_back(uid))
	_tip_double(_view, "act.take_back")
	_tip_quick(_inv, _put_key(), why_text)
	_drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
		return target != _cart.bed or _cart.why_not(inst) == ""
	_drag.drag_finished.connect(_on_drag_finished)
	_cart.bed.changed.connect(_refresh)
	var run := flow.run     # 收屏那一帧局已经放掉，撤回那份还会再看一眼
	_board_hands([_view, _inv.board_view], func() -> Array: return [[_cart.bed, run.board, run.storage]], keys, 1)
	_refresh()


#region 货车的车厢（[code]wagon_screen.gd[/code]）换掉的几处
func _title() -> String:
	return UiText.pick({"zh": "矿车", "en": "Mine Cart"})


func _push_text() -> String:
	return UiText.pick({"zh": "推下去", "en": "Push it down"})


func _put_key() -> String:
	return "act.to_cart"


func _back_key() -> Button:
	var back := ScrollKey.make(UiText.t("fire.close"), to_map)
	back.tooltip_text = UiText.pick({"zh": "没推走的退回背包，放不下的放在地上（Esc）", "en": "Items go back to your pack, or to the Ground if there's no room (Esc)"})
	return back


## 车斗下面那几行字
func _add_notes(left: Container) -> void:
	var where := _wrapped(BunkhouseBox.cart_text(Bunkhouse.cart_target(flow.run)), 16, UiPalette.FG, 300)
	where.name = "Where"
	left.add_child(where)
#endregion


#region 公开动作
## 推下去。成了回地图说一句；不成说原因
func push() -> bool:
	var why := flow.push_cart()
	if why == "":
		say(UiText.pick(BunkhouseBox.PUSHED))
	elif FAILED.has(why):
		warn(UiText.pick(FAILED[why]))
	return why == ""


## 车斗里的一件拿回来（放不下到地上）
func take_back(uid: int) -> bool:
	var inst := _cart.bed.get_item(uid)
	if inst == null:
		return false
	var where := _take_to_player(_cart.bed, uid)
	if where == "storage":
		say(UiText.pick(DROPPED) % ("「%s」" % Names.of(inst.def) if UiText.lang == "zh" else Names.of(inst.def)))
	return where != ""


## 收起：没推走的退回背包，落了地的说一声
func to_map() -> bool:
	flow.close_cart()
	if flow.last_cart_dropped > 0:
		say(UiText.pick(DROPPED) % (UiText.tn("unit.item", flow.last_cart_dropped) % flow.last_cart_dropped))
	return true


func escape() -> bool:
	return to_map()


## 这一件为什么放不进去，写给玩家看；能放返回空串
func why_text(inst: ItemInstance) -> String:
	return _why(_cart.why_not(inst), inst)
#endregion


func _why(key: String, inst: ItemInstance) -> String:
	if key == "":
		return ""
	var text := UiText.pick(WHY[key])
	return text % Names.of(inst.def) if text.contains("%s") else text


## 双击：放得下就给车斗；放不下都不动，说原因（[member InventoryPanel.quick_refused]）
func _pick_cart(inst: ItemInstance) -> ItemContainer:
	var why := why_text(inst)
	if why == "" and not _cart.bed.can_admit(inst.def):
		why = _why("full", inst)
	_inv.quick_refused = why
	return _cart.bed if why == "" else null


## 拖到车斗上却没放下：说原因
func _on_drag_finished(uid: int, dropped: bool) -> void:
	if dropped or not _view.get_global_rect().has_point(get_global_mouse_position()):
		return
	var from := flow.run.holder_of(uid)
	var inst := from.get_item(uid) if from != null else null
	if inst != null and why_text(inst) != "":
		say(why_text(inst))


func _refresh() -> void:
	_push.disabled = _cart.bed.item_count() == 0
