## NIGHT-EVENT-01 摆桶接雨（[RainBuckets]），叠在地图上的一层。左边是漏雨的地，右边是四只桶：拖过去、双击都行，拖着时右键转向。
## 接够五处就能收工；没收工就走开的，回来重新摆
class_name BucketsScreen
extends GameScreen

const T := {
	"title": {"zh": "接雨的", "en": "Catching the Rain"},
	"hint": {"zh": "接住五处以上：60 金。七处全接住：再挑一件稀有。", "en": "Catch five or more leaks: 60 gold. Catch all seven: also pick a Rare item."},
	"count": {"zh": "接住了 %d / %d", "en": "Caught %d / %d"},
	"done": {"zh": "就这样", "en": "That'll do"},
	"later": {"zh": "先不摆", "en": "Not now"},
	"later_tip": {"zh": "站着或回来都能再摆（Esc）", "en": "You can come back and try again (Esc)"},
}
const TEXT_W := 460.0

var node: MapNode = null
var ground: GridInventory = null
var rack: GridInventory = null
var _ground_view: InventoryView = null
var _rack_view: InventoryView = null
var _count: Label = null
var _done: Button = null
var _drops: Drops = null


func open(payload: Dictionary) -> void:
	node = payload.get("node", null)
	ground = RainBuckets.empty_floor()
	rack = RainBuckets.rack()
	var panel := _centered_panel(Vector2.ZERO, 20)
	_frame_title(UiText.pick(T["title"]))
	var col := _vbox(14)
	panel.add_child(col)
	var row := _hbox(28)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	_ground_view = _board(row, ground, "Ground")
	_rack_view = _board(row, rack, "Rack")
	KeyWalk.home(_rack_view, 1)
	_drops = Drops.new()
	_drops.name = "Drops"
	_drops.view = _ground_view
	_drops.leaks = RainBuckets.leaks(node)
	_ground_view.add_child(_drops)
	_count = _label("", 20, UiPalette.FG)
	_count.name = "Count"
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_count)
	var hint := _wrapped(UiText.pick(T["hint"]), 16, UiPalette.FG, TEXT_W)
	hint.name = "Hint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint)
	var keys := _hbox(12)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	_done = ScrollKey.primary(UiText.pick(T["done"]), finish)
	_done.name = "Done"
	keys.add_child(_done)
	var later := ScrollKey.make(UiText.pick(T["later"]), leave)
	later.name = "Later"
	later.tooltip_text = UiText.pick(T["later_tip"])
	keys.add_child(later)
	_drag = DragLayer.new()
	_drag.label_font = font
	_drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_drag)
	for view: InventoryView in [_ground_view, _rack_view]:
		_drag.register_view(view)
		view.item_double_clicked.connect(func(v: ContainerView, uid: int) -> void: swap((v as InventoryView).inventory, uid))
	_drag.drop_filter = func(_inst: ItemInstance, target: ItemContainer) -> bool: return target in [ground, rack]
	ground.changed.connect(_refresh)
	_refresh()


#region 公开动作
## 双击：一只桶在地上和架子之间换边
func swap(from: GridInventory, uid: int) -> bool:
	return InventoryService.transfer_auto(from, uid, rack if from == ground else ground)


## 收工。不成说原因
func finish() -> bool:
	var why := flow.finish_buckets(ground)
	if HandsScreen.FAILED_HANDS.has(why):
		warn(UiText.pick(HandsScreen.FAILED_HANDS[why]))
	return why == ""


func leave() -> bool:
	return flow.hide_overlay()


func escape() -> bool:
	return leave()
#endregion


func _board(to: Container, inv: GridInventory, node_name: String) -> InventoryView:
	var v := InventoryView.make(inv, font)
	v.name = node_name
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	to.add_child(v)
	BoardFrame.wrap(v)
	return v


func _refresh() -> void:
	var n := RainBuckets.caught(node, ground)
	_count.text = UiText.pick(T["count"]) % [n, RainBuckets.LEAKS]
	_done.disabled = n < RainBuckets.ENOUGH
	_drops.queue_redraw()


## 漏雨的地方画水滴；接住了的变淡，压在桶上面
class Drops extends Control:
	const WATER := Color("7fc4ea")
	const EDGE := Color("23506b")

	var view: InventoryView = null
	var leaks: Array[Vector2i] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var px := view.cell_px
		for c in leaks:
			var mid := view.cell_origin_px(c) + Vector2(px, px) / 2.0
			var r := px * 0.17
			var drop := PackedVector2Array([mid + Vector2(0, -r * 2.1)])
			for i in 13:
				var a := deg_to_rad(-30.0 + i * 20.0)
				drop.append(mid + Vector2(cos(a), sin(a)) * r)
			var on := view.inventory.cell_uid(c) == GridInventory.EMPTY_UID
			draw_colored_polygon(drop, WATER if on else Color(WATER, 0.45))
			drop.append(drop[0])
			draw_polyline(drop, EDGE if on else Color(EDGE, 0.45), 2.0, true)
