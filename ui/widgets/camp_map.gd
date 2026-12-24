## 导航稿（作者 12-21）：基地总览左边那张营地图 —— 一张皮纸，泥路连着各处设施，点哪处进哪页。
## 设施的画借各页自己的美术（[constant SITES]）；阵营还没到营地的那处不画。没开放的压灰、名字旁一把锁，点进去照旧是说明板。
## 位置照草图写成图宽、图高的比例，[method _place] 按大小摆
class_name CampMap
extends Control

signal picked(key: String)

const GROUND := "tech/tech_tree_hide"
const GROUND_EDGE := 90
## 页名 → [画（空 = 还没有画，用 [CampGlyph]）, 中心（比例）, 画多大]
const SITES := {
	"tech": ["home/shelf/tech_t3", Vector2(0.17, 0.15), 124.0],
	"commissions": ["home/shelf/records", Vector2(0.40, 0.14), 118.0],
	"shelf": ["home/shelf/codex_t3", Vector2(0.63, 0.14), 118.0],
	"bench": ["", Vector2(0.86, 0.15), 74.0],
	"nursery": ["nursery/plant_bitter_leaf_3", Vector2(0.12, 0.40), 112.0],
	"market": ["market/stall", Vector2(0.35, 0.39), 136.0],
	"smithy": ["rest/forge_lit", Vector2(0.61, 0.38), 156.0],
	"warehouse": ["res://assets/chest/chests/closed_2.png", Vector2(0.87, 0.41), 116.0],
	"alchemy": ["alchemy/circle", Vector2(0.14, 0.64), 106.0],
	"stall": ["", Vector2(0.35, 0.65), 74.0],
	"gallery": ["home/shelf/keepsake_column", Vector2(0.62, 0.64), 108.0],
	"vault": ["res://assets/chest/chests/closed_4.png", Vector2(0.86, 0.66), 112.0],
	"canteen": ["res://assets/items/meat_stew.png", Vector2(0.17, 0.87), 104.0],
	"puzzles": ["home/shelf/encyclopedia", Vector2(0.35, 0.88), 96.0],
	"fair": ["", Vector2(0.64, 0.88), 74.0],
	"pantheon": ["pantheon/temple_sun", Vector2(0.85, 0.87), 120.0],
}
## 泥路（比例坐标）；最后一段是营地入口
const ROADS := [
	[Vector2(0.17, 0.25), Vector2(0.49, 0.26), Vector2(0.86, 0.25)],
	[Vector2(0.12, 0.51), Vector2(0.49, 0.52), Vector2(0.87, 0.51)],
	[Vector2(0.14, 0.75), Vector2(0.49, 0.76), Vector2(0.86, 0.76)],
	[Vector2(0.17, 0.25), Vector2(0.12, 0.51), Vector2(0.14, 0.75), Vector2(0.17, 0.90)],
	[Vector2(0.86, 0.25), Vector2(0.88, 0.51), Vector2(0.86, 0.76), Vector2(0.85, 0.90)],
	[Vector2(0.49, 0.26), Vector2(0.485, 0.52), Vector2(0.49, 0.76), Vector2(0.49, 0.95)],
]
const ROAD := Color("c2a878")
const ROAD_EDGE := Color("a58a5c")
const ROAD_W := 26.0
const PLAZA := Vector2(0.485, 0.52)
const PLAZA_R := 38.0
const KEY_SIZE := Vector2(124, 42)
const KEY_FONT := 19
const LOCK := 22.0
const LOCKED := Color(0.55, 0.52, 0.48, 0.75)
const HOVER := Color(1.12, 1.1, 1.06)

var _sites: Dictionary = {}
## 站在营地入口的来客（GATE-01），底边对着路口
var gate: Control = null:
	set(v):
		gate = v
		_place()
const GATE := Vector2(0.49, 0.965)


func _init() -> void:
	name = "CampMap"
	custom_minimum_size = Vector2(760, 520)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_place)


## 该画的画上（[param listed]：`func(key) -> bool`），没开放的（[param opened]）压灰上锁
func sync(listed: Callable, opened: Callable) -> void:
	for key in SITES:
		if not _sites.has(key) and bool(listed.call(key)):
			_sites[key] = _make(key)
		if _sites.has(key):
			var ok := bool(opened.call(key))
			var s: Dictionary = _sites[key]
			(s["art"] as TextureRect).modulate = Color.WHITE if ok else LOCKED
			(s["lock"] as Control).visible = not ok
			s["open"] = ok
	_place()


func _make(key: String) -> Dictionary:
	var spec: Array = SITES[key]
	var side: float = spec[2]
	var path := String(spec[0])
	var tex: Texture2D = null
	if path != "":
		tex = (load(path) as Texture2D) if path.begins_with("res://") else UiTheme.art(path)
	var pic := UiTheme.picture(tex, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	if path == "":
		var glyph := CampGlyph.alone(key, side, UiTheme.INK)
		pic.add_child(glyph)
		glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.custom_minimum_size = Vector2(side, side)
	pic.size = Vector2(side, side)
	pic.mouse_filter = Control.MOUSE_FILTER_STOP
	pic.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(pic)
	var b := UiTheme.make_stone_button(UiText.t(CampNav.text_key(key)), func(): picked.emit(key), false, KEY_SIZE, KEY_FONT)
	b.name = "Site_" + key
	add_child(b)
	var lock := UiTheme.picture(UiTheme.art("commission/lock"), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	lock.offset_left = -LOCK - 8.0
	lock.offset_right = -8.0
	lock.offset_top = -LOCK * 0.5
	lock.offset_bottom = LOCK * 0.5
	b.add_child(lock)
	pic.gui_input.connect(func(e: InputEvent):
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			picked.emit(key))
	for c in [pic, b]:
		(c as Control).mouse_entered.connect(func(): pic.self_modulate = HOVER)
		(c as Control).mouse_exited.connect(func(): pic.self_modulate = Color.WHITE)
	return {"art": pic, "key": b, "lock": lock, "open": true}


func _place() -> void:
	for key in _sites:
		var s: Dictionary = _sites[key]
		var pic := s["art"] as TextureRect
		var b := s["key"] as Button
		b.reset_size()
		var at: Vector2 = (SITES[key][1] as Vector2) * size
		var side: float = SITES[key][2]
		# 画的底边压在牌子上沿：先算这张图按比例缩完有多高
		var ts := pic.texture.get_size() if pic.texture != null else Vector2.ONE
		var h := ts.y * minf(side / ts.x, side / ts.y)
		pic.custom_minimum_size = Vector2(side, h)     # 先放低最小尺寸，不然缩不下去
		pic.size = Vector2(side, h)
		var total := h + b.size.y - 8.0
		pic.position = Vector2(at.x - side * 0.5, at.y - total * 0.5).floor()
		b.position = Vector2(at.x - b.size.x * 0.5, at.y + total * 0.5 - b.size.y).floor()
	if gate != null:
		gate.size = gate.get_combined_minimum_size()
		gate.position = (GATE * size - Vector2(gate.size.x * 0.5, gate.size.y)).floor()
	queue_redraw()


func _draw() -> void:
	var tex := UiTheme.art_cached(GROUND)
	if tex != null:
		draw_style_box(UiTheme.nine_box(tex, [GROUND_EDGE, GROUND_EDGE, GROUND_EDGE, GROUND_EDGE]), Rect2(Vector2.ZERO, size))
	for pass_ in [[ROAD_W + 6.0, ROAD_EDGE], [ROAD_W, ROAD]]:
		for road in ROADS:
			var pts := PackedVector2Array()
			for p in road:
				pts.append((p as Vector2) * size)
			draw_polyline(pts, pass_[1], pass_[0], true)
			for p in pts:
				draw_circle(p, float(pass_[0]) * 0.5, pass_[1])
		draw_circle(PLAZA * size, PLAZA_R + (6.0 if pass_[1] == ROAD_EDGE else 0.0), pass_[1])
	draw_circle(PLAZA * size, PLAZA_R * 0.5, ROAD_EDGE)


## 页名 → 牌子（测试、红点用）
func keys() -> Dictionary:
	var out := {}
	for key in _sites:
		out[key] = _sites[key]["key"]
	return out


func is_open(key: String) -> bool:
	return _sites.has(key) and bool(_sites[key]["open"])
