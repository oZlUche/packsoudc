## YARD-01 主界面门前的院子：8×5 的棋盘（[code]core/meta/yard.gd[/code]）。左键拖着挪，拖着时 Q / E、滚轮转向，松在院子外面就收进棚子；右键原地转。
## 挨着的过一会儿有动静（[method play]）：只画，不出声、不弹窗、不能点。图先借道具的，没有的写名字
extends Control

signal moved(id: int, at: Vector2i, rot: int)
signal shelved(id: int)
## 开始演一种动静
signal happened(id: String)

const Yard := preload("res://core/meta/yard.gd")
const GRASS := Color("4a5136")
const LINE := Color(1, 1, 1, 0.13)
const OK := Color(0.45, 0.85, 0.45, 0.45)
const BAD := Color(0.9, 0.3, 0.25, 0.45)
const WOOD := Color("6b4c2f")
const EDGE := Color("c9a66b")
const FOLK := Color("1d1712")
const WATER := Color("7db4d6")
const FLOUR := Color("f2ead8")
const GLOW := Color("ffd98a")
const LEAF := Color("6f8f45")
## 一种动静演多久；开头等多久、两次之间隔多久（秒）
const LASTS := 7.0
## 坐在门口的椅子上看见的那个背影（PAGES-03）。只演一次，不算院子里的动静
const LEAVING := "leaving"
const FIRST := 5.0
const GAP := 9.0
## 借哪张道具图
const ART := {
	"barrel": "nail_keg", "lamp": "oil_lamp", "mill": "granite_mortar", "garden": "cabbage", "line": "linen_bolt", "bench": "hardwood_plank",
	"scarecrow": "coarse_wheat_bundle", "flag": "legion_silver_banner", "tree": "ironwood_sapling",
}
const TREE_ART: Array[String] = ["ironwood_sapling", "ironwood_sapling@s1", "ironwood_sapling@s2", "ironwood_sapling@s2"]

var yard: Yard = null
var cell := 52.0
var tree_stage := 0
## 正在演的 {id, a, b}，演到第几秒
var playing := {}
var time := 0.0
var _wait := FIRST
var _next := 0
var _drag := {}
var _drag_rot := 0
var _grab := Vector2.ZERO
var _at := Vector2.ZERO
var _press := Vector2.ZERO
var _dragging := false


func setup(p_yard: Yard, stage: int, p_cell: float) -> void:
	yard = p_yard
	tree_stage = stage
	mouse_exited.connect(show_tip.bind(-Vector2.ONE))
	name = "YardBoard"
	set_cell(p_cell)


func set_cell(px: float) -> void:
	cell = px
	custom_minimum_size = Vector2(Yard.SIZE) * cell
	size = custom_minimum_size
	queue_redraw()


static var _arts := {}


static func item_art(id: String) -> Texture2D:
	if id != "" and not _arts.has(id):
		_arts[id] = EventImage.load_texture("res://assets/items/%s.png" % id)
	return _arts.get(id)


static func title(kind: String) -> String:
	return UiText.t("yard." + kind)


#region 动静
func _process(delta: float) -> void:
	if yard == null or _dragging:
		return
	if not playing.is_empty():
		time += delta
		if time >= LASTS:
			stop()
		queue_redraw()
		return
	_wait -= delta
	if _wait <= 0.0:
		var one := pick()
		if one.is_empty():
			_wait = GAP
		else:
			play(one)


## 下一种演哪个：没看见过的先来，都看过就轮着来
func pick() -> Dictionary:
	var list := yard.happenings()
	for one in list:
		if not yard.seen.has(one["id"]):
			return one
	if list.is_empty():
		return {}
	_next += 1
	return list[_next % list.size()]


func play(one: Dictionary) -> void:
	playing = one
	time = 0.0
	happened.emit(String(one["id"]))
	queue_redraw()


func stop() -> void:
	playing = {}
	_wait = GAP
	queue_redraw()


## 院子换了样子：正演的收掉，过一会儿重新挑
func refresh(p_yard: Yard) -> void:
	yard = p_yard
	stop()
	_wait = FIRST


func _acting(id: String) -> bool:
	return String(playing.get("id", "")) == id
#endregion


#region 摆
## 从棚子里拿一样开始拖（[param at_px] 是本控件坐标）
func grab(p: Dictionary, at_px: Vector2, grab_px: Vector2) -> void:
	_drag = p
	_drag_rot = int(p["rot"])
	_grab = grab_px
	_at = at_px
	_press = at_px
	_dragging = false


func drag_to(px: Vector2) -> void:
	if _drag.is_empty():
		return
	_at = px
	if not _dragging and px.distance_to(_press) > 6.0:
		lift()
	queue_redraw()


## 真的拿起来了
func lift() -> void:
	_dragging = true
	playing = {}
	z_index = 5
	show_tip(-Vector2.ONE)
	queue_redraw()


## 双击：收进棚子
func shelve_at(px: Vector2) -> void:
	var p := _on(px)
	if not p.is_empty():
		shelved.emit(int(p["id"]))


func turn(step: int) -> void:
	if _dragging:
		_drag_rot = posmod(_drag_rot + step, 4)
		_grab = _grab.clamp(Vector2.ZERO, Vector2(Yard.size_of(_drag["kind"], _drag_rot)) * cell - Vector2.ONE)
		queue_redraw()


func target() -> Vector2i:
	return Vector2i(((_at - _grab) / cell).round())


## 松手。返回是不是真的拖了
func drop() -> bool:
	var p := _drag
	var was := _dragging
	var to := target()
	cancel()
	if was and not p.is_empty():
		if yard.fits(p, to, _drag_rot):
			moved.emit(int(p["id"]), to, _drag_rot)
		elif Yard.placed(p) and not Rect2(Vector2.ZERO, size).has_point(_at):
			shelved.emit(int(p["id"]))
	return was


func cancel() -> void:
	_drag = {}
	_dragging = false
	z_index = 0
	queue_redraw()


func is_dragging() -> bool:
	return _dragging


## 原地转一下；转过去放不下就不动
func turn_placed(p: Dictionary) -> void:
	var r := Yard.rect_of(p)
	for step in [1, 2, 3]:
		var rot := posmod(int(p["rot"]) + step, 4)
		if Yard.size_of(p["kind"], rot) != r.size and yard.fits(p, r.position, rot):
			moved.emit(int(p["id"]), r.position, rot)
			return


func _on(px: Vector2) -> Dictionary:
	return yard.piece_at(Vector2i((px / cell).floor())) if yard != null and Rect2(Vector2.ZERO, size).has_point(px) else {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		drag_to(event.position)
		show_tip(event.position)
		if _drag.is_empty():
			mouse_default_cursor_shape = CURSOR_ARROW if _on(event.position).is_empty() else CURSOR_POINTING_HAND
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.double_click:
			cancel()
			shelve_at(event.position)
		elif event.pressed:
			var p := _on(event.position)
			if not p.is_empty():
				grab(p, event.position, event.position - Vector2(Yard.rect_of(p).position) * cell)
		else:
			drop()
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if _dragging:
			cancel()
		elif not _on(event.position).is_empty():
			turn_placed(_on(event.position))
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


## 停上去：和背包同一个说明窗
func show_tip(px: Vector2) -> void:
	var p := _on(px) if not _dragging else {}
	var id := int(p.get("id", 0))
	if id == _tipped:
		return
	_tipped = id
	var tip := HoverTip.host_for(self)
	if tip == null:
		return
	if p.is_empty():
		tip.hide_tip()
	else:
		tip.show_text(title(p["kind"]), get_global_transform() * px)


var _tipped := 0


## 键盘、手柄：和鼠标同一段拿起、放下
class Hand extends BoardHand:
	var b: Control
	var back: Callable

	func _init(p_board: Control, p_back: Callable) -> void:
		b = p_board
		back = p_back

	func size() -> Vector2i:
		return Yard.SIZE

	func rect(c: Vector2i) -> Rect2:
		return Rect2(Vector2(c) * b.cell, Vector2.ONE * b.cell)

	func holding() -> bool:
		return b.is_dragging()

	func pick(c: Vector2i) -> void:
		var p: Dictionary = b._on(rect(c).get_center())
		if not p.is_empty():
			b.grab(p, rect(c).get_center(), rect(c).get_center() - Vector2(Yard.rect_of(p).position) * b.cell)
			b.lift()

	func hover(c: Vector2i) -> void:
		b.drag_to(rect(c).get_center())

	func put(c: Vector2i) -> void:
		hover(c)
		b.drop()

	func quick(c: Vector2i) -> void:
		b.shelve_at(rect(c).get_center())

	func turn(step: int) -> void:
		b.turn(step)

	func cancel() -> void:
		b.cancel()

	func undo() -> void:
		back.call()

	func tip(c: Vector2i) -> void:
		b.show_tip(rect(c).get_center())

	func untip() -> void:
		b.show_tip(-Vector2.ONE)
#endregion


#region 画
func _draw() -> void:
	if yard == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), GRASS)
	for x in Yard.SIZE.x + 1:
		draw_line(Vector2(x * cell, 0), Vector2(x * cell, size.y), LINE, 1.0)
	for y in Yard.SIZE.y + 1:
		draw_line(Vector2(0, y * cell), Vector2(size.x, y * cell), LINE, 1.0)
	for p in yard.pieces:
		if Yard.placed(p) and not (_dragging and p["id"] == _drag["id"]):
			_draw_piece(p)
	if _dragging:
		var ok := yard.fits(_drag, target(), _drag_rot)
		var spot := Rect2i(target(), Yard.size_of(_drag["kind"], _drag_rot)).intersection(Rect2i(Vector2i.ZERO, Yard.SIZE))
		if spot.has_area():
			draw_rect(Rect2(Vector2(spot.position) * cell, Vector2(spot.size) * cell), OK if ok else BAD)
		paint(self, _drag["kind"], Rect2(_at - _grab, Vector2(Yard.size_of(_drag["kind"], _drag_rot)) * cell), tree_stage, 0.85)
	elif not playing.is_empty():
		call("_act_" + String(playing["id"]), clampf(minf(time, LASTS - time) / 0.8, 0.0, 1.0))


func _box(id: int) -> Rect2:
	var r := Yard.rect_of(yard.piece(id))
	return Rect2(Vector2(r.position) * cell, Vector2(r.size) * cell)


func _draw_piece(p: Dictionary) -> void:
	var box := _box(p["id"])
	var kind: String = p["kind"]
	var on: bool = p["id"] == playing.get("a", 0)
	if kind == "scarecrow" and _acting("sitting") and on:
		paint(self, kind, box, 0, 1.0, false)     # 去长凳上坐着了
	elif kind == "garden" and _acting("dog") and p["id"] == playing["b"]:
		paint(self, kind, box, 0, 1.0, true, 3)
	elif kind == Yard.FLAG and _acting(Yard.WIND) and on:
		paint(self, kind, box, 0, 1.0, false)
	else:
		paint(self, kind, box, tree_stage)


## 画一样：木底块，上面是借来的图；没有图写名字。[param n] = 菜地里几棵
static func paint(ci: CanvasItem, kind: String, box: Rect2, stage: int = 0, alpha: float = 1.0, with_art: bool = true, n: int = 4) -> void:
	var px := box.size.x / roundf(box.size.x / minf(box.size.x, box.size.y))
	var base := box.grow(-px * 0.05)
	ci.draw_rect(base, Color(LEAF.darkened(0.45) if kind in ["garden", Yard.TREE] else WOOD.darkened(0.35), alpha))
	ci.draw_rect(base, Color(EDGE, alpha * 0.8), false, 1.5)
	if not with_art:
		return
	var tex := item_art(TREE_ART[stage] if kind == Yard.TREE else String(ART.get(kind, "")))
	var tint := Color(1, 1, 1, alpha)
	if kind == Yard.CHAIR:     # 还没有图：两根背柱、一块座板、两条前腿
		var o := base.position
		var u := base.size
		var wood := Color(EDGE, alpha)
		var w := maxf(1.5, u.x * 0.08)
		for bar: Array in [[0.3, 0.14, 0.3, 0.86], [0.3, 0.2, 0.42, 0.2], [0.3, 0.36, 0.42, 0.36], [0.42, 0.14, 0.42, 0.56], [0.26, 0.56, 0.74, 0.56], [0.7, 0.56, 0.7, 0.86]]:
			ci.draw_line(o + u * Vector2(bar[0], bar[1]), o + u * Vector2(bar[2], bar[3]), wood, w)
		return
	if tex == null:
		var font := UiPalette.cjk_font()
		var text := title(kind)
		var fs := 18
		var room := base.size - Vector2(4.0, 2.0)
		var need := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, room.x, fs)     # 一行写不下就折行
		while fs > 9 and (need.x > room.x or need.y > room.y):
			fs -= 1
			need = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, room.x, fs)
		ci.draw_multiline_string(font, base.position + Vector2(2.0, (base.size.y - need.y) * 0.5 + font.get_ascent(fs)), text, HORIZONTAL_ALIGNMENT_CENTER, room.x, fs, -1, Color(UiPalette.FG, alpha))
	elif kind == "garden":
		for i in n:
			var half := base.size * 0.5
			ci.draw_texture_rect(tex, Rect2(base.position + Vector2(i % 2, floori(i / 2.0)) * half, half).grow(-2.0), false, tint)
	elif kind in ["bench", "line"] and base.size.y > base.size.x:     # 竖着摆：图跟着转
		ci.draw_set_transform(base.get_center(), PI * 0.5)
		ci.draw_texture_rect(tex, _inside(tex, Rect2(-Vector2(base.size.y, base.size.x) * 0.5, Vector2(base.size.y, base.size.x))), false, tint)
		ci.draw_set_transform(Vector2.ZERO)
	else:
		var spot := base
		if kind == Yard.TREE:     # 每长一档大一圈
			spot = Rect2(base.get_center() - base.size * (0.3 + 0.0667 * stage), base.size * (0.6 + 0.1334 * stage))
		ci.draw_texture_rect(tex, _inside(tex, spot), false, tint)


static func _inside(tex: Texture2D, room: Rect2) -> Rect2:
	var s := tex.get_size() * minf(room.size.x / tex.get_width(), room.size.y / tex.get_height())
	return Rect2(room.get_center() - s * 0.5, s)


## 一个人：头和身子，[param foot] 是脚底中间
func _folk(foot: Vector2, a: float, sitting: bool = false) -> void:
	var h := cell * (0.7 if sitting else 0.95)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-h * 0.24, 0), foot + Vector2(h * 0.24, 0), foot + Vector2(h * 0.14, -h * 0.62), foot + Vector2(-h * 0.14, -h * 0.62)]), Color(FOLK, a))
	draw_circle(foot + Vector2(0, -h * 0.8), h * 0.18, Color(EDGE.darkened(0.15), a))


## 背着包往远处走：越走越小，一直没回头
func _act_leaving(_a: float) -> void:
	var k := clampf(time / LASTS, 0.0, 1.0)
	var a := clampf(minf(time / 0.8, (1.0 - k) * 4.0), 0.0, 1.0)
	var h := cell * lerpf(1.7, 0.45, k)
	var foot := size * Vector2(lerpf(0.42, 0.62, k), lerpf(0.98, 0.16, k)) + Vector2(sin(time * 5.0) * h * 0.03, 0.0)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-h * 0.24, 0), foot + Vector2(h * 0.24, 0), foot + Vector2(h * 0.14, -h * 0.66), foot + Vector2(-h * 0.14, -h * 0.66)]), Color(FOLK, a))
	draw_circle(foot + Vector2(0, -h * 0.8), h * 0.16, Color(FOLK, a))
	draw_rect(Rect2(foot + Vector2(-h * 0.13, -h * 0.56), Vector2(h * 0.26, h * 0.26)), Color(WOOD, a))     # 挎包
	draw_line(foot + Vector2(-h * 0.13, -h * 0.5), foot + Vector2(h * 0.12, -h * 0.68), Color(EDGE, a), maxf(1.5, h * 0.03))


func _act_reader(a: float) -> void:
	var lamp := _box(playing["b"])
	for i in 3:
		draw_circle(lamp.position + Vector2(lamp.size.x * 0.5, cell * 0.5), cell * (0.7 + 0.45 * i), Color(GLOW, 0.16 * a))
	var seat := _box(playing["a"]).get_center()
	_folk(seat + Vector2(0, cell * 0.3), a, true)
	var page := cell * (0.14 + 0.02 * sin(time * 2.0))
	draw_rect(Rect2(seat + Vector2(-page, -cell * 0.08), Vector2(page * 2.0, cell * 0.2)), Color(FLOUR, a))
	draw_line(seat + Vector2(0, -cell * 0.08), seat + Vector2(0, cell * 0.12), Color(WOOD, a), 1.5)


func _act_bird(a: float) -> void:
	var rope := _box(playing["a"])
	var perch := rope.get_center() + Vector2(0, -cell * 0.18)
	var p := perch + Vector2(cell * 2.0, -cell * 1.6) * (1.0 - a)
	draw_circle(p, cell * 0.15, Color("2c2a33"))
	draw_circle(p + Vector2(-cell * 0.13, -cell * 0.1), cell * 0.09, Color("2c2a33"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-cell * 0.2, -cell * 0.12), p + Vector2(-cell * 0.2, -cell * 0.05), p + Vector2(-cell * 0.32, -cell * 0.08)]), GLOW)
	draw_colored_polygon(PackedVector2Array([p + Vector2(cell * 0.08, 0), p + Vector2(cell * 0.36, -cell * 0.1), p + Vector2(cell * 0.3, cell * 0.08)]), Color("2c2a33"))
	var fall := clampf((time - 1.2) / 0.9, 0.0, 1.0)     # 鸟一落上去，衣服掉下来
	if time > 1.2:
		var s := rope.get_center() + Vector2(cell * 0.5 + sin(fall * 6.0) * cell * 0.1, cell * 0.65 * fall)
		var w := cell * 0.2
		draw_colored_polygon(PackedVector2Array([s + Vector2(-w * 1.7, -w * 0.4), s + Vector2(-w, -w), s + Vector2(w, -w), s + Vector2(w * 1.7, -w * 0.4), s + Vector2(w, 0),
			s + Vector2(w, w), s + Vector2(-w, w), s + Vector2(-w, 0)]), Color(FLOUR, a))


func _act_dog(a: float) -> void:
	var bed := _box(playing["b"])
	var home := _box(playing["a"]).get_center()
	var p := home.lerp(bed.position + bed.size * Vector2(0.75, 0.75), a)
	var fur := Color("8f6237")
	var r := cell * 0.2
	draw_set_transform(p, 0.0, Vector2(1.7, 1.0))
	draw_circle(Vector2.ZERO, r, fur)
	draw_set_transform(Vector2.ZERO)
	draw_circle(p + Vector2(-r * 1.6, -r * 0.4), r * 0.75, fur.lightened(0.1))
	draw_circle(p + Vector2(-r * 1.3, -r * 0.9), r * 0.3, fur.darkened(0.4))
	draw_line(p + Vector2(r * 1.5, -r * 0.2), p + Vector2(r * 2.1, -r * (0.9 + 0.4 * sin(time * 9.0))), fur, r * 0.35)


func _act_water(a: float) -> void:
	var c := _box(playing["b"]).get_center()
	for i in 3:
		var k := fposmod(time * 0.35 + i / 3.0, 1.0)
		draw_arc(c, cell * (0.3 + 0.55 * k), 0.0, TAU, 28, Color(WATER, a * (1.0 - k)), cell * 0.09, true)
	draw_circle(c, cell * 0.24, Color(WATER, a))


func _act_flour(a: float) -> void:
	var from := _box(playing["a"]).get_center()
	var to := _box(playing["b"]).get_center()
	var walk := clampf(time / (LASTS * 0.7), 0.0, 1.0)
	var side := (to - from).orthogonal().normalized()
	for i in 26:
		var k := i / 25.0
		if k <= walk:
			draw_circle(from.lerp(to, k) + side * cell * 0.22 * sin(i * 2.4), cell * (0.05 + 0.03 * (i % 3)), Color(FLOUR, a * 0.9))
	var foot := from.lerp(to, walk) + Vector2(0, cell * 0.35)
	_folk(foot, a)
	draw_circle(foot + Vector2(cell * 0.24, -cell * 0.45), cell * 0.17, Color(FLOUR.darkened(0.12), a))


func _act_sitting(a: float) -> void:
	var seat := _box(playing["b"])
	var tex := item_art(ART["scarecrow"])
	var room := Rect2(seat.get_center() + Vector2(-0.45, -0.75) * cell, Vector2(0.9, 1.1) * cell)
	if tex != null:
		draw_texture_rect(tex, _inside(tex, room), false, Color(1, 1, 1, a))
	draw_rect(Rect2(room.position + Vector2(room.size.x * 0.2, -cell * 0.02), Vector2(room.size.x * 0.6, cell * 0.08)), Color(FOLK, a))     # 头
	draw_rect(Rect2(room.position + Vector2(room.size.x * 0.33, -cell * 0.18), Vector2(room.size.x * 0.34, cell * 0.17)), Color(FOLK, a))


func _act_wind(a: float) -> void:
	var box := _box(playing["a"])
	var foot := box.position + box.size * Vector2(0.3, 0.92)
	var top := foot - Vector2(0, cell * 1.05)
	draw_line(foot, top, EDGE, 3.0)
	var up := PackedVector2Array()
	var down := PackedVector2Array()
	for i in 9:
		var k := i / 8.0
		var p := top + Vector2(k * cell * (0.25 + 1.0 * a), sin(time * 5.0 - k * 5.0) * cell * 0.09 * k)
		up.append(p)
		down.append(p + Vector2(0, cell * 0.45))
	down.reverse()
	draw_colored_polygon(up + down, Color("9c3b2e"))
	for i in 3:
		var y := box.position.y - cell * (0.1 - 0.35 * i)
		var x := fposmod(time * cell * 1.8 + i * cell, cell * 3.0) - cell
		draw_line(box.position + Vector2(x, y - box.position.y), box.position + Vector2(x + cell * 0.6, y - box.position.y), Color(1, 1, 1, 0.3 * a), 1.5)


func _act_sweep(a: float) -> void:
	var x := lerpf(cell * 0.8, size.x - cell * 0.8, time / LASTS)
	var foot := Vector2(x, size.y * 0.62)
	var swing := sin(time * 5.0) * cell * 0.22
	_folk(foot, a)
	var tip := foot + Vector2(cell * 0.45 + swing, cell * 0.05)
	draw_line(foot + Vector2(cell * 0.05, -cell * 0.55), tip, Color(EDGE, a), 3.0)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-cell * 0.06, -cell * 0.05), tip + Vector2(cell * 0.06, -cell * 0.05), tip + Vector2(cell * 0.15, cell * 0.13), tip + Vector2(-cell * 0.12, cell * 0.13)]), Color(GLOW.darkened(0.25), a))
	for i in 5:
		draw_circle(tip + Vector2(cell * (0.2 + 0.12 * i), -absf(sin(time * 4.0 + i)) * cell * 0.2), cell * 0.04, Color(FLOUR, a * 0.5))
#endregion
