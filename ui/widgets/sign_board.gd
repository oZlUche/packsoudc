## SIGN-01 牌子的那条板：1×5 的格子。能拼的（[member live]）下面还有一排木片：拖上去、点一下放到头一个空处，点板上的拿下来，拖着能换位置。
## 键盘：左右选木片，确认键放上或拿下
extends Control

signal changed

const CELL := 92.0
const PLATE := 60.0
const GAP := 12.0
const RIM := 10.0
const WOOD := Color("8a6238")
const GRAIN := Color("6f4c29")
const SEAM := Color("3d2a18")
const INK := Color("2a1c10")
const PLAQUE := Color("c99a62")
const FADED := Color("8f7a60")

var live := false
## [[木片, 第几格起]…]
var tiles: Array = []
## 褪了色的
var used: Array = []
var picked := ""
var _held := ""
var _grab := Vector2.ZERO
var _from := Vector2.ZERO
var _mouse := Vector2.ZERO
var _moved := false


static func make(p_tiles: Array, p_used: Array, p_live: bool) -> Control:
	var me := new()
	me.name = "SignBoard"
	me.tiles = p_tiles.duplicate(true)
	me.used = p_used
	me.live = p_live
	me.focus_mode = Control.FOCUS_ALL if p_live else Control.FOCUS_NONE
	me.mouse_filter = Control.MOUSE_FILTER_STOP if p_live else Control.MOUSE_FILTER_IGNORE
	me.custom_minimum_size = Vector2(RIM * 2.0 + CELL * RoadSigns.WIDTH, RIM * 2.0 + CELL + (GAP + (PLATE + GAP) * 3.0 if p_live else 0.0))
	me.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if p_live:
		me.picked = String(RoadSigns.TILES.keys()[0])
		me.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return me


## 木片在哪：板上的，或者底下那一排里的
func tile_rect(tile: String) -> Rect2:
	for t: Array in tiles:
		if t[0] == tile:
			return _cell_rect(int(t[1]), int(RoadSigns.TILES[tile]))
	var at := Vector2(RIM, RIM * 2.0 + CELL + GAP)
	for id: String in RoadSigns.TILES:
		var w := CELL * float(RoadSigns.TILES[id])
		if at.x + w > size.x - RIM + 1.0:
			at = Vector2(RIM, at.y + PLATE + GAP)
		if id == tile:
			return Rect2(at + Vector2(3.0, 0.0), Vector2(w - 6.0, PLATE))
		at.x += w
	return Rect2()


func _cell_rect(from: int, cells: int) -> Rect2:
	return Rect2(RIM + CELL * from, RIM, CELL * cells, CELL).grow(-5.0)


func on_board(tile: String) -> bool:
	return tiles.any(func(t: Array) -> bool: return t[0] == tile)


func take_off(tile: String) -> void:
	tiles = tiles.filter(func(t: Array) -> bool: return t[0] != tile)


## 放到第 [param from] 格起；放不下返回 false，板不变
func put_at(tile: String, from: int) -> bool:
	var next := tiles.filter(func(t: Array) -> bool: return t[0] != tile)
	next.append([tile, from])
	if not RoadSigns.fits(next):
		return false
	tiles = next
	return true


## 放到头一个空处；零碎的空格加起来够，就把前面的往左并
func put_first(tile: String) -> bool:
	for i in RoadSigns.WIDTH:
		if put_at(tile, i):
			return true
	var next: Array = []
	var at := 0
	for t: Array in RoadSigns.in_order(tiles) + [[tile, 0]]:
		next.append([t[0], at])
		at += int(RoadSigns.TILES[t[0]])
	if not RoadSigns.fits(next):
		return false
	tiles = next
	return true


## 点一下：在板上就拿下来，不在就放上去
func tap(tile: String) -> void:
	picked = tile
	if on_board(tile):
		take_off(tile)
	else:
		put_first(tile)
	_done()


func _done() -> void:
	queue_redraw()
	changed.emit()


func _tile_at(at: Vector2) -> String:
	for id: String in RoadSigns.TILES:
		if tile_rect(id).has_point(at):
			return id
	return ""


## KEYS-01：每块木片一处
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if live:
		for id: String in RoadSigns.TILES:
			out.append(tile_rect(id))
	return out


func _gui_input(event: InputEvent) -> void:
	if not live:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_mouse = event.position
		if event.pressed:
			_held = _tile_at(event.position)
			_from = event.position
			_moved = false
			if _held != "":
				picked = _held
				_grab = event.position - tile_rect(_held).position
			queue_redraw()
		elif _held != "":
			var tile := _held
			_held = ""
			if not _moved:
				tap(tile)
			else:
				_drop(tile, event.position - _grab)
	elif event is InputEventMouseMotion and _held != "":
		_mouse = event.position
		_moved = _moved or _mouse.distance_to(_from) > 8.0
		queue_redraw()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		accept_event()
		var ids := RoadSigns.TILES.keys()
		picked = ids[posmod(ids.find(picked) + (1 if event.is_action_pressed("ui_right") else -1), ids.size())]
		queue_redraw()
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		tap(picked)


## 松手：落在板上就放那几格，放不下回原处；落在板外拿下来
func _drop(tile: String, corner: Vector2) -> void:
	if corner.y + PLATE * 0.5 > RIM * 2.0 + CELL:
		take_off(tile)
	else:
		put_at(tile, roundi((corner.x - RIM) / CELL))
	_done()


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()


func _draw() -> void:
	var board := Rect2(0.0, 0.0, RIM * 2.0 + CELL * RoadSigns.WIDTH, RIM * 2.0 + CELL)
	draw_rect(board, SEAM)
	draw_rect(board.grow(-3.0), WOOD)
	for i in 5:
		var y := RIM + 12.0 + i * 17.0
		draw_line(Vector2(RIM, y), Vector2(board.size.x - RIM, y + (3.0 if i % 2 == 0 else -2.0)), GRAIN, 1.5)
	for i in RoadSigns.WIDTH:
		draw_rect(Rect2(RIM + CELL * i, RIM, CELL, CELL), SEAM, false, 2.0)
	for id: String in RoadSigns.TILES:
		if (live or on_board(id)) and id != _held:
			_tile(id, tile_rect(id))
	if _held != "":
		var r := tile_rect(_held)
		_tile(_held, Rect2(_mouse - _grab, r.size) if _moved else r)


func _tile(id: String, r: Rect2) -> void:
	var faded := used.has(id)
	draw_rect(r, FADED if faded else PLAQUE)
	draw_rect(r, StoneKit.GOLD if live and has_focus() and id == picked else SEAM, false, 3.0 if live and has_focus() and id == picked else 2.0)
	var font := UiPalette.cjk_font_bold()
	var fs := UiTheme.sz(22)
	var lines := [RoadSignText.tile(id)]
	if font.get_string_size(lines[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x * 1.3 and String(lines[0]).contains(" "):     # 英文长的折成两行
		var words := String(lines[0]).split(" ")
		lines = [" ".join(words.slice(0, -1)), words[-1]]
		fs = UiTheme.sz(18)
	while fs > 11 and lines.any(func(l: String) -> bool: return font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 10.0):
		fs -= 1
	var high := font.get_height(fs)
	for i in lines.size():
		var w := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := r.get_center() + Vector2(-w * 0.5, (i - lines.size() * 0.5) * high + font.get_ascent(fs))
		draw_string(font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, 0.55) if faded else INK)
