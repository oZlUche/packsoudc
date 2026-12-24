## GALLERY-01 陈列室的地台：一块 8×6 的棋盘，摆着雕像（[code]core/meta/gallery.gd[/code]）。
## 左键拖着挪，拖着时 Q / E、滚轮转向，松在底座柜上就收进柜；点一下看铭牌，右键原地转。挨着的敌人和打它用过的武器之间有一道金线，点线上的圆钮看那一场。
## 底座柜里的一座也从这里拖（[method grab]，柜上的格子把鼠标事件转过来）
extends Control

signal picked(id: int)
signal moved(id: int, at: Vector2i, rot: int)
signal shelved(id: int)
signal fight_opened(enemy_id: int)

const Gallery := preload("res://core/meta/gallery.gd")
const GOLD := Color("ffd35a")
const GOLD_DARK := Color("6b4a12")
const BRONZE := Color("8a6a45")
const PLATE := Color("d9b45c")
const PLATE_INK := Color("2e2219")
const OK := Color(0.45, 0.85, 0.45, 0.45)
const BAD := Color(0.9, 0.3, 0.25, 0.45)
const LINE := Color(1, 1, 1, 0.14)
const KNOB := 15.0
const PLATE_H := 20.0

var gallery: Gallery = null
var items: ItemDatabase = null
var cell := 80.0
var selected := 0
## 底座柜的框（松在它上面 = 收进柜）
var cabinet: Control = null
## 拖着的那座
var _drag := {}
var _drag_rot := 0
var _drag_grab := Vector2.ZERO     # 抓在雕像左上角右下多远（像素）
var _drag_at := Vector2.ZERO       # 鼠标（本控件坐标）
var _press := Vector2.ZERO
var _dragging := false


func setup(p_gallery: Gallery, p_items: ItemDatabase, p_cell: float) -> void:
	gallery = p_gallery
	items = p_items
	cell = p_cell
	name = "GalleryFloor"
	custom_minimum_size = Vector2(Gallery.SIZE) * cell
	size = custom_minimum_size


#region 操作
func grab(s: Dictionary, at_px: Vector2, grab_px: Vector2) -> void:
	_drag = s
	_drag_rot = int(s["rot"])
	_drag_at = at_px
	_drag_grab = grab_px
	_press = at_px
	_dragging = false


func drag_to(at_px: Vector2) -> void:
	if _drag.is_empty():
		return
	_drag_at = at_px
	if not _dragging and at_px.distance_to(_press) > 6.0:
		_dragging = true
		z_index = 5     # 拖着的画在旁边几块上面
	queue_redraw()


func turn(step: int) -> void:
	if _dragging:
		_drag_rot = posmod(_drag_rot + step, 4)
		var box := Vector2(Gallery.shape_of(_drag).size_rotated(_drag_rot)) * cell
		_drag_grab = _drag_grab.clamp(Vector2.ZERO, box - Vector2.ONE)
		queue_redraw()


## 松手。返回是不是真的拖了（没拖 = 点了一下）
func drop() -> bool:
	var s := _drag
	var was := _dragging
	var at := target()
	cancel()
	if was and not s.is_empty():
		if gallery.fits(s, at, _drag_rot):
			if Gallery.placed(s) and at == Vector2i(int(s["at"][0]), int(s["at"][1])) and _drag_rot == int(s["rot"]):
				return true     # 放回原处
			moved.emit(int(s["id"]), at, _drag_rot)
		elif Gallery.placed(s) and cabinet != null and not Rect2(Vector2.ZERO, custom_minimum_size).has_point(_drag_at) and cabinet.get_global_rect().has_point(get_global_transform() * _drag_at):
			shelved.emit(int(s["id"]))
	return was


func cancel() -> void:
	_drag = {}
	_dragging = false
	z_index = 0
	queue_redraw()


func is_dragging() -> bool:
	return _dragging


## KEYS-01：键盘、手柄拿起 [param c] 格上的那座，铭牌一起翻到它
func lift(c: Vector2i) -> void:
	var px := (Vector2(c) + Vector2.ONE * 0.5) * cell
	var s := _statue_px(px)
	picked.emit(int(s.get("id", 0)))
	if not s.is_empty():
		grab(s, px, px - Vector2(float(s["at"][0]), float(s["at"][1])) * cell)
		_dragging = true
		z_index = 5


class Hand extends BoardHand:
	var b: Control

	func _init(p_board: Control) -> void:
		b = p_board

	func size() -> Vector2i:
		return Gallery.SIZE

	func rect(c: Vector2i) -> Rect2:
		return Rect2(Vector2(c) * b.cell, Vector2.ONE * b.cell)

	func holding() -> bool:
		return b.is_dragging()

	func pick(c: Vector2i) -> void:
		b.lift(c)

	func hover(c: Vector2i) -> void:
		b.drag_to(rect(c).get_center())

	func put(c: Vector2i) -> void:
		hover(c)
		b.drop()

	func quick(c: Vector2i) -> void:
		var s: Dictionary = b._statue_px(rect(c).get_center())
		if not s.is_empty():
			b.shelved.emit(int(s["id"]))

	func turn(step: int) -> void:
		b.turn(step)

	func cancel() -> void:
		b.cancel()


## 现在松手会落在哪一格（左上角）
func target() -> Vector2i:
	return Vector2i(((_drag_at - _drag_grab) / cell).round())


## 原地转到下一个放得下的朝向；都放不下返回假
func turn_placed(id: int) -> bool:
	var s := gallery.statue(id)
	if s.is_empty() or not Gallery.placed(s):
		return false
	var at := Vector2i(int(s["at"][0]), int(s["at"][1]))
	for step in [1, 2, 3]:
		var rot := posmod(int(s["rot"]) + step, 4)
		if Gallery.shape_of(s).cells_rotated(rot) != Gallery.shape_of(s).cells_rotated(int(s["rot"])) and gallery.fits(s, at, rot):
			moved.emit(id, at, rot)
			return true
	return false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		drag_to(event.position)
		if _drag.is_empty():
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if fight_at(event.position) != 0 or not _statue_px(event.position).is_empty() else CURSOR_ARROW
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var s := _statue_px(event.position)
			if not s.is_empty():
				grab(s, event.position, event.position - Vector2(float(s["at"][0]), float(s["at"][1])) * cell)
			else:
				_press = event.position
		elif not drop() and _press.distance_to(event.position) <= 6.0:
			click(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var s := _statue_px(event.position)
		if _dragging:
			cancel()
		elif not s.is_empty():
			turn_placed(int(s["id"]))
		accept_event()


func _input(event: InputEvent) -> void:
	if not _dragging:
		return
	var step := 0
	if event is InputEventMouseButton and event.pressed:
		step = {MOUSE_BUTTON_WHEEL_UP: 1, MOUSE_BUTTON_WHEEL_DOWN: -1}.get(event.button_index, 0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if InputKeys.is_key_of(event, InputKeys.ROTATE_CW):
			step = 1
		elif InputKeys.is_key_of(event, InputKeys.ROTATE_CCW):
			step = -1
		elif event.keycode == KEY_ESCAPE:
			cancel()
			get_viewport().set_input_as_handled()
	if step != 0:
		turn(step)
		get_viewport().set_input_as_handled()


## 小格子的铭牌写不下长名字：停上去看全名
func _get_tooltip(px: Vector2) -> String:
	var s := _statue_px(px)
	return title(s) if not s.is_empty() and not _dragging else ""


func click(px: Vector2) -> void:
	var fight := fight_at(px)
	if fight != 0:
		fight_opened.emit(fight)
		return
	picked.emit(int(_statue_px(px).get("id", 0)))


func _statue_px(px: Vector2) -> Dictionary:
	return gallery.statue_at(Vector2i((px / cell).floor())) if gallery != null and Rect2(Vector2.ZERO, custom_minimum_size).has_point(px) else {}


## 鼠标在哪道金线的圆钮上（敌人雕像的编号，没有 0）
func fight_at(px: Vector2) -> int:
	if gallery != null:
		for l in gallery.links():
			if knob(l).distance_to(px) <= KNOB:
				return int(l["enemy"])
	return 0


## 金线圆钮的位置：两座挨着的那条边上（几条边取最靠近两块铭牌中点的一条）
func knob(l: Dictionary) -> Vector2:
	var a := Gallery.cells_on(gallery.statue(l["enemy"]))
	var b := {}
	for c in Gallery.cells_on(gallery.statue(l["item"])):
		b[c] = true
	var mid := (plate_rect(gallery.statue(l["enemy"])).get_center() + plate_rect(gallery.statue(l["item"])).get_center()) * 0.5
	var best := mid
	var near := INF
	for c in a:
		for d in Gallery.DIRS:
			if b.has(c + d):
				var p := (Vector2(c) + Vector2(d) * 0.5 + Vector2(0.5, 0.5)) * cell
				if p.distance_to(mid) < near:
					near = p.distance_to(mid)
					best = p
	return best
#endregion


#region 画
## 铭牌：贴着最靠下一行格子的底边，和那一行一样宽
func plate_rect(s: Dictionary) -> Rect2:
	var cells := Gallery.cells_on(s)
	var bottom := 0
	for c in cells:
		bottom = maxi(bottom, c.y)
	var from := Gallery.SIZE.x
	var to := -1
	for c in cells:
		if c.y == bottom:
			from = mini(from, c.x)
	to = from
	while cells.has(Vector2i(to + 1, bottom)):
		to += 1
	return Rect2(Vector2(from * cell + 5.0, (bottom + 1) * cell - PLATE_H - 4.0), Vector2((to - from + 1) * cell - 10.0, PLATE_H))


func _draw() -> void:
	if gallery == null:
		return
	draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), Color(BoardFrame.BROWN_PAD))
	for x in Gallery.SIZE.x + 1:
		draw_line(Vector2(x * cell, 0), Vector2(x * cell, custom_minimum_size.y), LINE, 1.0)
	for y in Gallery.SIZE.y + 1:
		draw_line(Vector2(0, y * cell), Vector2(custom_minimum_size.x, y * cell), LINE, 1.0)
	for s in gallery.statues:
		if Gallery.placed(s) and not (_dragging and s["id"] == _drag["id"]):
			draw_statue(self, s, int(s["rot"]), Vector2(float(s["at"][0]), float(s["at"][1])) * cell, cell, items, 1.0, s["id"] == selected)
	for s in gallery.statues:
		if Gallery.placed(s) and not (_dragging and s["id"] == _drag["id"]):
			_draw_plate(s)
	if not _dragging:
		for l in gallery.links():
			_draw_link(l)
		return
	var at := target()
	var ok := gallery.fits(_drag, at, _drag_rot)
	for c in Gallery.shape_of(_drag).cells_rotated(_drag_rot):
		if Rect2i(Vector2i.ZERO, Gallery.SIZE).has_point(c + at):
			draw_rect(Rect2(Vector2(c + at) * cell, Vector2(cell, cell)), OK if ok else BAD)
	draw_statue(self, _drag, _drag_rot, _drag_at - _drag_grab, cell, items, 0.85, false)


## 画一座：底座色块 + 道具图 / 敌人肖像，没有图就写名字
static func draw_statue(ci: CanvasItem, s: Dictionary, rot: int, anchor: Vector2, px: float, db: ItemDatabase, alpha: float, on: bool) -> void:
	var shape := Gallery.shape_of(s)
	var cells := shape.cells_rotated(rot)
	var box := Vector2(shape.size_rotated(rot)) * px
	var tint := Color(1, 1, 1, alpha)
	var edge := GOLD if on else PLATE
	if s["kind"] == Gallery.ENEMY:
		ItemPainter.draw_item(ci, cells, anchor, px, Color(BRONZE.darkened(0.45), alpha), edge)
		var face := _face(String(s["ref"]))
		if face != null:
			var side := minf(box.x, box.y) - px * 0.24
			ci.draw_texture_rect(face, Rect2(anchor + Vector2((box.x - side) * 0.5, px * 0.04), Vector2(side, side)), false, tint)
			return
	else:
		var def := db.get_def(StringName(String(s["ref"]))) if db != null else null
		var rare := UiPalette.rarity_color(int(s.get("rarity", 0)), UiTheme.TONE_DARK)
		ItemPainter.draw_item(ci, cells, anchor, px, Color(rare.darkened(0.68), alpha), GOLD if on else rare)
		if def != null and def.shape != null and shape.cells_rotated(0) == def.shape.cells_rotated(0) and ItemPainter.draw_art(ci, def, rot, anchor, px, tint):
			return
	var font := UiPalette.cjk_font()
	var text := title(s)
	var fs := clampi(int(px * 0.2), 10, 18)
	var w := box.x - 8.0
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w or px < 60.0:
		ItemPainter.draw_label(ci, cells, anchor, px, text.left(maxi(1, int(w / fs))), font, fs, Color(UiPalette.FG, alpha))


## 画的时候要一直拿着图，不然画完就被释放成白块
static var _faces: Dictionary = {}


static func _face(id: String) -> Texture2D:
	if not _faces.has(id):
		_faces[id] = Nameplate.enemy_face(StringName(id))
	return _faces[id]


## 雕像的名字：照当前语言取做的那一刻存下的
static func title(s: Dictionary, key: String = "names") -> String:
	var names: Dictionary = s.get(key, {})
	return Names.pick(names, String(names.get("zh", s["ref"])))


func _draw_plate(s: Dictionary) -> void:
	var r := plate_rect(s)
	draw_rect(r, PLATE)
	draw_rect(r, GOLD_DARK, false, 1.0)
	var font := UiPalette.cjk_font()
	var fs := 13
	var text := title(s)
	while text.length() > 1 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 4.0:
		if fs > 11:
			fs -= 1
		else:
			text = text.left(-1)
	draw_string(font, r.position + Vector2(0, (r.size.y + font.get_ascent(fs) - font.get_descent(fs)) * 0.5), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, PLATE_INK)


## 两块铭牌之间的金线，中间一枚圆钮
func _draw_link(l: Dictionary) -> void:
	var k := knob(l)
	for id in [l["enemy"], l["item"]]:
		var r := plate_rect(gallery.statue(id)).grow(-3.0)
		var p := k.clamp(r.position, r.end)     # 从铭牌离圆钮最近的边上出来，不压字
		draw_line(p, k, GOLD_DARK, 7.0, true)
		draw_line(p, k, GOLD, 3.5, true)
	draw_circle(k, KNOB, GOLD_DARK)
	draw_circle(k, KNOB - 2.0, GOLD)
	draw_colored_polygon(PackedVector2Array([k + Vector2(-4, -6), k + Vector2(7, 0), k + Vector2(-4, 6)]), GOLD_DARK)
#endregion
