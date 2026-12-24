## SEARCH-01 三种要动脑子的搜索点：倒了的架子、枯井、睡着的兽窝，叠在地图上的一层。规则都在 [PuzzleSpot]，这里只画和转交。
## 架子上点一个影子就拿那一件；窝里点哪件拿哪件；井里把东西在这一层和桶之间搬，再放一层或者提上来。
## 拿到的落在脚下。没拿完就收起，站着、回来都能接着来
class_name SpotScreen
extends GameScreen

const NAMES := {
	PuzzleSpot.SHELF: {"zh": "倒了的架子", "en": "Toppled Shelf"},
	PuzzleSpot.WELL: {"zh": "枯井", "en": "Dry Well"},
	PuzzleSpot.DEN: {"zh": "睡着的兽窝", "en": "Sleeping Den"},
	PuzzleSpot.LINE: {"zh": "没停下来的流水线", "en": "The Line That Never Stopped"},     # 自己一屏（[LineScreen]），这里只有名字和说明
}
const HINTS := {
	PuzzleSpot.SHELF: {"zh": "看影子挑东西。每拿一件：倒计时 −1", "en": "Pick by silhouette. Each item: Countdown −1"},
	PuzzleSpot.WELL: {"zh": "一共四层，越深越好，绳子也越容易断。每放一层：倒计时 −1", "en": "Four layers. Deeper is better, but the rope is likelier to snap. Each layer: Countdown −1"},
	PuzzleSpot.DEN: {"zh": "东西都看得见，野兽睡在上面。每拿一件：倒计时 −1", "en": "Everything is in plain sight, with a beast asleep on it. Each item: Countdown −1"},
	PuzzleSpot.LINE: {"zh": "铺一条路，让东西经过机器，出来就变了样。最多用三次，每次：倒计时 −2", "en": "Lay a path through the machines and your item comes out changed. Up to 3 uses. Each use: Countdown −2"},
}
const T := {
	"left": {"zh": "还能拿 %d 件", "en": "%d more to take"},
	"calm": {"zh": "拿这一件不会惊醒它", "en": "Taking this one won't wake it"},
	"wake": {"zh": "再拿一件：%d%% 惊醒它", "en": "Take another: %d%% to wake it"},
	"won": {"zh": "窝里剩下的都归你", "en": "The rest of the den is yours"},
	"take": {"zh": "拿走", "en": "Take"},
	"leave": {"zh": "离开", "en": "Leave"},
	"later": {"zh": "先不动", "en": "Not now"},
	"later_tip": {"zh": "站着或回来都能接着拿（Esc）", "en": "Stay or come back to pick up where you left off (Esc)"},
	"lower_first": {"zh": "放桶下去", "en": "Lower the bucket"},
	"lower": {"zh": "再放一层 · 绳断 %d%%", "en": "Lower again · %d%% rope snaps"},
	"raise": {"zh": "提上来", "en": "Pull it up"},
	"layer": {"zh": "第 %d 层", "en": "Layer %d"},
	"bucket": {"zh": "桶", "en": "Bucket"},
	"broke": {"zh": "绳子断了，桶和里头的东西都掉下去了。", "en": "The rope snapped. The bucket and everything in it is gone."},
	"full": {"zh": "桶里放不下「%s」", "en": "No room in the bucket for \"%s\""},
}
const TEXT_W := 620.0

var node: MapNode = null
var kind := ""
var what: StringName = &""
## 枯井的两块棋盘；兽窝的那一窝在 [member found]（只读预览）
var found: GridInventory = null
var bucket: GridInventory = null
var _found_view: InventoryView = null
var _bucket_view: InventoryView = null
## 兽窝：预览编号 → 第几件
var _den_uids := {}


static func title_of(p_kind: String) -> String:
	return UiText.pick(NAMES[p_kind])


## 地图上那个点的记号；拿完了就没有。[param detail] = 悬浮窗里多说一句
static func label(run: RunState, id: int, detail := false) -> String:
	var n := run.map.get_node(id) if run != null and run.map.has_node(id) else null
	if not PuzzleSpot.waiting(n):
		return ""
	var k := PuzzleSpot.kind_of(n)
	return title_of(k) + (UiText.pick({"zh": "：", "en": ": "}) + UiText.pick(HINTS[k]) if detail else "")


static func labels(run: RunState) -> Dictionary:
	var out := {}
	for id in run.map.node_ids():
		var text := label(run, id)
		if text != "":
			out[id] = text
	return out


func open(payload: Dictionary) -> void:
	node = payload.get("node", null)
	what = payload.get("what", &"")
	kind = String(PuzzleSpot.state(node).get("kind", ""))
	var panel := _centered_panel(Vector2.ZERO, 20)
	_frame_title(title_of(kind))
	var col := _vbox(14)
	panel.add_child(col)
	match kind:
		PuzzleSpot.SHELF:
			_build_shelf(col)
		PuzzleSpot.WELL:
			_build_well(col)
		PuzzleSpot.DEN:
			_build_den(col)
	if what == &"got":
		var ids: Array = PuzzleSpot.state(node)["items"]
		say(UiText.t("gift.got") % Names.of(_def(ids[PuzzleSpot.taken(node).back()])))


func first_things() -> Array:
	if _over():
		return []
	var at: Control = {PuzzleSpot.SHELF: find_child("Item2", true, false), PuzzleSpot.WELL: find_child("Lower", true, false), PuzzleSpot.DEN: _found_view}.get(kind)
	return [[StringName("spot_" + kind), FirstMetNote.rect_of.bind(at)]]


func _over() -> bool:
	return not PuzzleSpot.waiting(node)


#region 公开动作
## 架子、兽窝：拿第 [param i] 件
func take(i: int) -> bool:
	return flow.spot_act(PuzzleSpot.TAKE, i)


func lower() -> bool:
	return flow.spot_act(PuzzleSpot.LOWER)


func raise_bucket() -> bool:
	return flow.well_raise()


## 收起：完了就接着走，没完站着还能再开
func leave() -> bool:
	if _over():
		flow.resume()
		return true
	return flow.hide_overlay()


func escape() -> bool:
	return leave()


## 枯井：一件在这一层和桶之间换边；桶满了说一声
func swap(from: GridInventory, uid: int) -> bool:
	var to := bucket if from == found else found
	var inst := from.get_item(uid)
	if inst == null:
		return false
	if InventoryService.transfer_auto(from, uid, to):
		return true
	if to == bucket:
		say(UiText.pick(T["full"]) % Names.of_item(inst))
	return false
#endregion


#region 三种各自的样子
func _build_shelf(col: Container) -> void:
	_line(col, "Hint", UiText.pick(HINTS[kind]))
	var ids: Array = PuzzleSpot.state(node)["items"]
	var tray := RecipeCell.shelf()
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var grid := GridContainer.new()
	grid.columns = 3
	RecipeCell.space(grid)
	tray.add_child(grid)
	col.add_child(tray)
	var px := SpotCell.PX     # 六件同一个比例，大小才比得出来
	for id in ids:
		var n := _def(id).shape.size_rotated(0)
		px = minf(px, minf((SpotCell.SIDE.x - 16.0) / n.x, (SpotCell.SIDE.y - 16.0) / n.y))
	for i in ids.size():
		var cell := SpotCell.new()
		cell.px = px
		cell.name = "Item%d" % i
		cell.def = _def(ids[i])
		cell.known = PuzzleSpot.taken(node).has(i)
		cell.on = not _over() and not cell.known
		cell.line_right = i % 3 < 2
		cell.line_bottom = i < ids.size() - 3
		if cell.known:
			cell.tooltip_text = Names.of(cell.def)
		cell.clicked.connect(take.bind(i))
		grid.add_child(cell)
	BoardCursor.on(grid, BoardHand.RowHand.new(grid.get_children, func(i: int, _twice: bool) -> void: (grid.get_child(i) as SpotCell).tap(), null, 3), [] as Array[BoardCursor])
	KeyWalk.home(grid, 1)
	if not _over():
		_line(col, "Left", UiText.pick(T["left"]) % PuzzleSpot.takes_left(node, flow.run.events.spot_extra()))
	_keys(col)


func _build_den(col: Container) -> void:
	_line(col, "Hint", UiText.pick(T["won"]) if what == &"won" else UiText.pick(HINTS[kind]))
	var row := _hbox(24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	var foe := String(PuzzleSpot.state(node).get("foe", ""))
	if foe != "" and not _over():
		var plate := _enemy_plate({"enemy": foe})
		plate.name = "Beast"
		plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(plate)
	found = GridInventory.new(Vector2i(6, 4), 0, false)
	var ids: Array = PuzzleSpot.state(node)["items"]
	for i in ids.size():
		if PuzzleSpot.taken(node).has(i) and what != &"won":
			continue
		var inst := ItemInstance.create_preview(_def(ids[i]), 0, i + 1)
		_den_uids[inst.uid] = i
		if not found.try_add(inst):
			var taller := GridInventory.new(found.size + Vector2i(0, 4), 0, false)
			InventoryService.transfer_all(found, taller)
			found = taller
			found.try_add(inst)
	_found_view = _board(row, found, "Nest")
	KeyWalk.home(_found_view, 1)
	_tip = HoverTip.new()
	add_child(_tip)
	_tip.watch(_found_view)
	BoardHands.on(self, null, [_found_view])
	if not _over():
		_found_view.actions_for = func(uid: int) -> Array:
			return [ItemActions.make(&"quick", UiText.pick(T["take"]), func(): take(_den_uids[uid]))]
		_found_view.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: take(_den_uids[uid]))
		var p := roundi(PuzzleSpot.wake_chance(node) * 100.0)
		_line(col, "Wake", UiText.pick(T["calm"]) if p == 0 else UiText.pick(T["wake"]) % p)
	_keys(col)


func _build_well(col: Container) -> void:
	if what == &"broke":
		_line(col, "Hint", UiText.pick(T["broke"]))
		_keys(col)
		return
	_line(col, "Hint", UiText.pick(HINTS[kind]))
	var n := PuzzleSpot.layer(node)
	if n > 0:
		_well_boards(col, n)
	var keys := _hbox(12)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	if n > 0:
		var up := ScrollKey.primary(UiText.pick(T["raise"]), raise_bucket)
		up.name = "Raise"
		keys.add_child(up)
	if n < PuzzleSpot.LAYERS:
		var text := UiText.pick(T["lower_first"]) if n == 0 else UiText.pick(T["lower"]) % roundi(PuzzleSpot.rope_chance(node) * 100.0)
		var down := ScrollKey.primary(text, lower) if n == 0 else ScrollKey.make(text, lower)
		down.name = "Lower"
		keys.add_child(down)
	keys.add_child(_later())
	if n > 0:
		_board_hands([_found_view, _bucket_view], func() -> Array: return [[found, bucket]], keys, 0)


func _well_boards(col: Container, n: int) -> void:
	found = PuzzleSpot.box(node, "found", flow.items)
	bucket = PuzzleSpot.box(node, "bucket", flow.items)
	var row := _hbox(28)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	var here := _vbox(6)
	row.add_child(here)
	here.add_child(_label(UiText.pick(T["layer"]) % n, 16, UiPalette.FG))
	_found_view = _board(here, found, "Found")
	var pail := _vbox(6)
	row.add_child(pail)
	pail.add_child(_label(UiText.pick(T["bucket"]), 16, UiPalette.FG))
	_bucket_view = _board(pail, bucket, "Bucket")
	_drag = DragLayer.new()
	_drag.label_font = font
	_drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_drag)
	_tip = HoverTip.new()
	add_child(_tip)
	for view: InventoryView in [_found_view, _bucket_view]:
		_drag.register_view(view)
		_tip.watch(view)
		view.item_double_clicked.connect(func(v: ContainerView, uid: int) -> void: swap((v as InventoryView).inventory, uid))
	_drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
		# 拖在手上时它不在任何一边，看它从哪儿来
		return target in [found, bucket] and (_drag.source() in [found, bucket] or found.has_item(inst.uid) or bucket.has_item(inst.uid))
	for b: GridInventory in [found, bucket]:
		b.changed.connect(_keep)


## 每搬一下都记回这个点
func _keep() -> void:
	PuzzleSpot.keep_boxes(node, found, bucket)
#endregion


func _def(id: Variant) -> ItemDef:
	return flow.items.get_def(StringName(String(id)))


func _board(to: Container, inv: GridInventory, node_name: String) -> InventoryView:
	var v := InventoryView.make(inv, font)
	v.name = node_name
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	to.add_child(v)
	BoardFrame.wrap(v)
	return v


func _line(col: Container, node_name: String, text: String) -> void:
	var l := _wrapped(text, 16, UiPalette.FG, TEXT_W)
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)


func _later() -> Button:
	var b := ScrollKey.make(UiText.pick(T["later"]), leave)
	b.name = "Later"
	b.tooltip_text = UiText.pick(T["later_tip"])
	return b


func _keys(col: Container) -> void:
	var b := _later()
	if _over():
		b = ScrollKey.primary(UiText.pick(T["leave"]), leave)
		b.name = "Leave"
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(b)


## 架子上的一格：没拿的只有影子（真形状、同一个比例），拿了的露出真样子
class SpotCell extends Control:
	signal clicked()

	const SIDE := Vector2(168, 150)
	const PX := 44.0
	const SHADOW := Color(0.10, 0.08, 0.07)
	const HOVER := Color(1.0, 0.85, 0.45, 0.16)

	var def: ItemDef = null
	var px := PX
	var known := false
	var on := false
	var line_right := true
	var line_bottom := true
	var _hot := false

	func _init() -> void:
		custom_minimum_size = SIDE

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
		mouse_entered.connect(_heat.bind(true))
		mouse_exited.connect(_heat.bind(false))

	func _heat(to: bool) -> void:
		_hot = to and on
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if on and mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			tap()

	func tap() -> void:
		if on:
			clicked.emit()

	func _draw() -> void:
		if _hot:
			draw_rect(Rect2(Vector2.ZERO, size), HOVER)
		if line_right:
			draw_line(Vector2(size.x - 0.5, 0), Vector2(size.x - 0.5, size.y), RecipeCell.LINE, 1.0)
		if line_bottom:
			draw_line(Vector2(0, size.y - 0.5), Vector2(size.x, size.y - 0.5), RecipeCell.LINE, 1.0)
		var n := def.shape.size_rotated(0)
		var at := (size - Vector2(n) * px) * 0.5
		if known:
			if not ItemPainter.draw_art(self, def, 0, at, px):
				ItemPainter.draw_item(self, def.cells_rotated(0), at, px, ItemPainter.body_color(def), ItemPainter.rarity_color(def))
			return
		var tex := ItemPainter.art_of(def, px)
		if tex != null:
			draw_texture_rect(tex, Rect2(at, Vector2(n) * px), false, SHADOW)
		else:
			ItemPainter.draw_item(self, def.cells_rotated(0), at, px, SHADOW, SHADOW)
