## AREA-04 蜂坡：叠在地图上的一层。左边蜂箱（底下的东西、上面的蜂脾两层叠着），中间箱盖，右边自己的背包，顶上一条火气。
## 走到坡下、或者蜂全飞出来，换成带走了什么和【回营地】。规则都在 [BeeModule]，这里只画和转交
class_name BeeScreen
extends GameScreen

const TEXT_W := 640.0
const GOT_SIZE := Vector2i(12, 2)

var _mod: BeeModule = null
var _hive: BeeHive = null
var _items_view: InventoryView = null
var _combs_view: InventoryView = null
var _lid_view: InventoryView = null
var _bag_view: InventoryView = null
var _fire: FireBar = null
var _degree: Label = null
var _puff: BaseButton = null
var _shut: BaseButton = null
var _paper: Label = null


func open(_payload: Dictionary) -> void:
	_mod = BeeModule.of(flow.run)
	_hive = _mod.hive()
	var page := _centered_panel(Vector2.ZERO, 20)
	var col := _vbox(16)
	if _hive == null:
		_frame_title(UiText.t("bee.gate"))
		page.add_child(col)
		_build_end(col)
		return
	_frame_title(UiText.t("bee.last_title") if _mod.is_last() else UiText.t("bee.title") % _mod.here())
	page.add_child(col)
	_build_hive(col)


## HINT-01
func first_things() -> Array:
	return [[CodexMet.BEE, FirstMetNote.rect_of.bind(_degree)]] if _fire != null else []


#region 一只箱
func _build_hive(col: Container) -> void:
	_fire = FireBar.new()
	_fire.name = "Fire"
	_fire.mod = _mod
	var bar := _hbox(12)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(bar)
	bar.add_child(_label(UiText.t("bee.fire"), 16, UiPalette.FG))
	bar.add_child(_fire)
	_degree = _label("0", 16, UiPalette.FG)
	bar.add_child(_degree)
	var row := _hbox(28)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	_drag = DragLayer.new()
	_drag.label_font = font
	_drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_items_view = _board(row, "", _hive.items, "Items")
	KeyWalk.home(_items_view, 1)
	_combs_view = InventoryView.make(_hive.combs, font)
	_combs_view.name = "Combs"
	_combs_view.over_other = true
	_combs_view.idle_tint = false
	_combs_view.seams = _items_view.seams
	_items_view.add_child(_combs_view)
	_combs_view.add_child(CombArt.over(_combs_view))
	_lid_view = _board(row, UiText.t("bee.lid"), _hive.lid, "Lid")
	_lid_view.add_child(CombArt.over(_lid_view))
	_bag_view = _board(row, UiText.t("bee.bag"), flow.run.board, "Bag")
	add_child(_drag)
	_tip = HoverTip.new()
	add_child(_tip)
	_tip.watch(_bag_view)
	for view: InventoryView in [_combs_view, _items_view, _lid_view, _bag_view]:
		_drag.register_view(view)
		view.box_select = false
	_drag.displace_to_stash = false
	_drag.grab_filter = func(inst: ItemInstance, from: ItemContainer) -> bool: return from != _hive.items or _hive.bare(inst.uid)
	_drag.drop_filter = _may_drop
	_drag.fuse_veto = func(held: ItemInstance, _other: ItemInstance) -> String: return UiText.t("bee.taken_spot") if BeeHive.is_comb(held.def) or _drag.source() == _hive.items else ""
	_drag.fuse_refused.connect(say)
	_drag.grab_refused.connect(func(_uid: int) -> void: say(UiText.t("bee.bare")))
	_drag.drag_finished.connect(func(_uid: int, _dropped: bool) -> void: settle.call_deferred())
	_combs_view.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: move_comb(uid))
	_lid_view.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: move_comb(uid))
	_items_view.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: take(uid))
	_paper = _line(col, "Paper", "")
	var keys := _hbox(16)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	_puff = ScrollKey.make(UiText.t("bee.smoke") % _mod.smoke, puff)
	_puff.name = "Smoke"
	_puff.tooltip_text = UiText.t("bee.smoke_tip") % _mod.rule.smoke_calm
	keys.add_child(_puff)
	_shut = ScrollKey.primary(UiText.t("bee.shut"), shut)
	_shut.name = "Shut"
	keys.add_child(_shut)
	_refresh()


## 蜂脾只在箱和盖之间，箱里的东西只进背包，背包里的不出来
func _may_drop(inst: ItemInstance, target: ItemContainer) -> bool:
	if BeeHive.is_comb(inst.def):
		return target == _hive.combs or target == _hive.lid
	return target == flow.run.board


func _board(row: Container, title: String, inv: GridInventory, node_name: String) -> InventoryView:
	var col := _vbox(8)
	row.add_child(col)
	var name_l := _label(title if title != "" else UiText.t("node.label.search_hive"), 16, UiPalette.FG)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_l)
	var v := InventoryView.make(inv, font)
	v.name = node_name
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(v)
	BoardFrame.wrap(v)
	return v


func _refresh() -> void:
	_fire.refresh()
	_degree.text = str(_mod.fire)
	_puff.set("text", UiText.t("bee.smoke") % _mod.smoke)
	_puff.disabled = _mod.smoke <= 0 or _mod.fire <= 0
	_shut.tooltip_text = UiText.t("bee.shut_tip") % [_hive.combs.item_count(), _mod.calm_on_leave()]
	var seen := _mod.is_last() and _mod.signed != "" and (not _hive.items.has_item(_hive.best) or _hive.bare(_hive.best))
	_paper.visible = seen
	_paper.text = UiText.t("bee.paper") % _mod.signed


## 火气：十格，三段颜色；名字和数字在两边
class FireBar extends Control:
	const CELL := Vector2(30, 18)
	const TONES := [Color("d9b45a"), Color("e0862f"), Color("c23b2a")]
	var mod: BeeModule = null

	func _ready() -> void:
		custom_minimum_size = Vector2(CELL.x * mod.rule.burst, 26)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func refresh() -> void:
		var r := mod.rule
		tooltip_text = UiText.t("bee.fire_tip") % [r.last_lift if mod.is_last() else r.lift, r.stir, roundi(r.sting * 100.0), r.angry, r.burst]
		queue_redraw()

	func _draw() -> void:
		for i in mod.rule.burst:
			var box := Rect2(Vector2(CELL.x * i, 4), CELL - Vector2(4, 0))
			var tone: Color = TONES[0 if i < mod.rule.stir else 1 if i < mod.rule.angry else 2]
			draw_rect(box, Color(tone, 1.0 if i < mod.fire else 0.16), true)
			draw_rect(box, tone.darkened(0.35), false, 1.0)


## 蜂脾的样子：蜜色的一整块，每格一个六边形的巢房；盖住下面的东西
class CombArt extends Control:
	const WAX := Color("d99a2b")
	const RIM := Color("7a4a12")
	var view: InventoryView = null

	static func over(v: InventoryView) -> CombArt:
		var a := CombArt.new()
		a.view = v
		a.name = "Wax"
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.inventory.changed.connect(a.queue_redraw)
		return a

	func _draw() -> void:
		var px := view.cell_px
		for comb: ItemInstance in view.inventory.items():
			var own := comb.cells()
			for c: Vector2i in own:
				var at := view.cell_origin_px(comb.origin + c)
				draw_rect(Rect2(at, Vector2(px, px)), WAX)
				for spot: Vector2 in [Vector2(0.28, 0.27), Vector2(0.72, 0.27), Vector2(0.5, 0.5), Vector2(0.28, 0.73), Vector2(0.72, 0.73)]:
					_cell(at + spot * px, px * 0.15)
				for side: Array in [[Vector2i.UP, Vector2(0, 0), Vector2(1, 0)], [Vector2i.DOWN, Vector2(0, 1), Vector2(1, 1)], [Vector2i.LEFT, Vector2(0, 0), Vector2(0, 1)], [Vector2i.RIGHT, Vector2(1, 0), Vector2(1, 1)]]:
					if not own.has(c + (side[0] as Vector2i)):
						draw_line(at + (side[1] as Vector2) * px, at + (side[2] as Vector2) * px, RIM, 3.0)

	func _cell(mid: Vector2, r: float) -> void:
		var ring := PackedVector2Array()
		for i in 6:
			ring.append(mid + Vector2.from_angle(PI / 3.0 * i + PI / 6.0) * r)
		draw_colored_polygon(ring, WAX.lightened(0.28))
		ring.append(ring[0])
		draw_polyline(ring, RIM.lightened(0.2), 1.5, true)
#endregion


#region 坡下
func _build_end(col: Container) -> void:
	if _mod.stage == BeeModule.Stage.FLED:
		_line(col, "Fled", UiText.t("bee.fled"))
	elif _mod.thanked:
		_line(col, "Thanks", UiText.t("bee.thanks"))
	if not _mod.taken.is_empty():
		var v := _board(col, UiText.t("bee.bag"), got_board(), "Got")
		_tip = HoverTip.new()
		add_child(_tip)
		_tip.watch(v)
	var go := ScrollKey.primary(UiText.t("bee.go"), home)
	go.name = "Home"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(go)


## 这一趟装了包的，摆开看一眼（只读）
func got_board() -> GridInventory:
	var rows := GOT_SIZE.y
	while true:
		var board := GridInventory.new(Vector2i(GOT_SIZE.x, rows), 0, false)
		if range(_mod.taken.size()).all(func(i: int) -> bool: return board.try_add(ItemInstance.create_preview(flow.run.items.get_def(_mod.taken[i]), 0, i + 1), true)) or rows > 12:
			return board
		rows += 1
	return null
#endregion


func _line(col: Container, node_name: String, text: String) -> Label:
	var l := _wrapped(text, 16, UiPalette.FG, TEXT_W)
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	return l


#region 公开动作
## 搬完一次：对账，挨了蜇就说一声，蜂全飞出来就换成坡下那一页
func settle() -> void:
	if _drag == null or _drag.is_dragging() or _mod.stage != BeeModule.Stage.SLOPE:
		return
	var hurt := _mod.settle()
	if hurt > 0:
		say(UiText.t("bee.stung") % hurt)
	if _mod.stage == BeeModule.Stage.FLED:
		flow.resume()
	else:
		_refresh()


## 双击蜂脾：箱里的放到盖上，盖上的放回箱里
func move_comb(uid: int) -> bool:
	var from := _hive.combs if _hive.combs.has_item(uid) else _hive.lid
	if not InventoryService.transfer_auto(from, uid, _hive.lid if from == _hive.combs else _hive.combs):
		say(UiText.t("well.no_room") % UiText.t("bee.comb"))
		return false
	settle()
	return true


func take(uid: int) -> bool:
	if not _hive.bare(uid):
		say(UiText.t("bee.bare"))
		return false
	var what := Names.of_item(_hive.items.get_item(uid))
	if not InventoryService.transfer_auto(_hive.items, uid, flow.run.board):
		say(UiText.t("well.no_room") % what)
		return false
	settle()
	return true


func _drop_drag() -> void:
	if _drag != null and _drag.is_dragging():
		_drag.cancel()
		_mod.settle()


func puff() -> bool:
	_drop_drag()
	if not _mod.puff():
		return false
	_refresh()
	return true


func shut() -> bool:
	_drop_drag()
	return flow.bee_shut()


func home() -> bool:
	return flow.bee_go()


func leave() -> bool:
	_drop_drag()
	return flow.bee_close()


func escape() -> bool:
	return leave() if _mod.stage == BeeModule.Stage.SLOPE else false
#endregion
