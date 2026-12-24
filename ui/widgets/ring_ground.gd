## FAIR-01 套圈的那块地：一块格子，上面盖着布的八件，圈碰到的才翻开（画在 [InventoryView] 上面）。
## 鼠标停在哪，圈就比在哪，点一下放下去；键盘方向键挪、确认键放
extends Control

signal laid(at: Vector2i)

const CLOTH := Color("7a5a3a")
const SEAM := Color("3d2a18")

var view: InventoryView = null
var frame: BoardFrame = null     # 摆进页面的是它
## [method CampFair.lumps]
var lumps: Array[Dictionary] = []
var rings: Array = []
## 还能放圈
var live := false:
	set(v):
		live = v
		focus_mode = Control.FOCUS_ALL if v else Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
		queue_redraw()
var at := Vector2i(-1, -1)


static func make(meta: MetaState, items: ItemDatabase, font: Font, cell: float) -> Control:
	var me := new()
	me.name = "Ground"
	me.lumps = CampFair.lumps(meta, items)
	me.rings = CampFair.rings_laid(meta).duplicate(true)
	var grid := GridInventory.new(CampFair.GROUND, 0, false)
	var open := CampFair.seen(me.lumps, me.rings)
	for lump in me.lumps:
		if open.has(lump["def"]):
			grid.place(ItemInstance.create(items.get_def(StringName(String(lump["def"]))), lump["rot"]), lump["at"], lump["rot"])
	me.view = InventoryView.make(grid, font)
	me.view.cell_px = cell
	me.view.select_mode = true
	me.view.add_child(me)
	me.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	me.mouse_filter = Control.MOUSE_FILTER_PASS     # 翻开的照样有悬浮窗
	me.frame = BoardFrame.wrap(me.view, "", true)
	return me


func _covered() -> Array[Dictionary]:
	var open := CampFair.seen(lumps, rings)
	return lumps.filter(func(l: Dictionary) -> bool: return not open.has(l["def"]))


## KEYS-01：圈能放的每一处，框就是那只圈
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if live:
		for y in CampFair.GROUND.y - CampFair.RING.y + 1:
			for x in CampFair.GROUND.x - CampFair.RING.x + 1:
				out.append(Rect2(Vector2(x, y) * view.cell_px, Vector2(CampFair.RING) * view.cell_px))
	return out


func _gui_input(event: InputEvent) -> void:
	if not live:
		return
	if event is InputEventMouseMotion:
		_aim(Vector2i((event.position / view.cell_px - Vector2(CampFair.RING - Vector2i.ONE) * 0.5).floor()))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_aim(Vector2i((event.position / view.cell_px - Vector2(CampFair.RING - Vector2i.ONE) * 0.5).floor()))
		laid.emit(at)
	elif event.is_action_pressed("ui_accept") and at.x >= 0:
		accept_event()
		laid.emit(at)
	else:
		for row in [["ui_left", Vector2i.LEFT], ["ui_right", Vector2i.RIGHT], ["ui_up", Vector2i.UP], ["ui_down", Vector2i.DOWN]]:
			if event.is_action_pressed(row[0]):
				accept_event()
				_aim(at + row[1] if at.x >= 0 else Vector2i.ZERO)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and not has_focus():
		at = Vector2i(-1, -1)
		queue_redraw()


func _aim(to: Vector2i) -> void:
	at = to.clamp(Vector2i.ZERO, CampFair.GROUND - CampFair.RING)
	queue_redraw()


func _draw() -> void:
	var px := view.cell_px
	for lump in _covered():
		var on: Array = lump["cells"]
		for c: Vector2i in on:
			var r := Rect2(Vector2(c) * px, Vector2.ONE * px).grow(-px * 0.08)
			for d in [Vector2i.RIGHT, Vector2i.DOWN]:     # 一件连成一块
				if on.has(c + d):
					draw_rect(Rect2(r.position, r.size + Vector2(d) * px * 0.2), CLOTH)
			draw_rect(r, CLOTH)
		for c: Vector2i in on:
			var o := Vector2(c) * px
			var g := px * 0.08
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not on.has(c + d):
					var mid := o + Vector2.ONE * px * 0.5 + Vector2(d) * (px * 0.5 - g)
					var along := Vector2i(absi(d.y), absi(d.x))
					var from := mid - Vector2(along) * (px * 0.5 - (0.0 if on.has(c - along) else g))
					var to := mid + Vector2(along) * (px * 0.5 - (0.0 if on.has(c + along) else g))
					draw_line(from, to, SEAM, 3.0)
	for r: Array in rings:
		_ring(Vector2i(r[0], r[1]), StoneKit.BRASS, 5.0)
	if live and at.x >= 0:
		_ring(at, StoneKit.GOLD, 4.0)


func _ring(where: Vector2i, color: Color, width: float) -> void:
	var px := view.cell_px
	var box := Rect2(Vector2(where) * px, Vector2(CampFair.RING) * px).grow(-width * 0.5)
	draw_rect(box, Color(color, 0.12))
	draw_rect(box, color, false, width)
