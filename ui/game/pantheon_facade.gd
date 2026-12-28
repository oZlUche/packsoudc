## 万神院页的神殿正面（界面统一样张 2026-12-25，docs/plans/2026-12-25-ui-unify）：画在页面内容后面的一层，
## 山花、檐部、拱龛和壁柱、台阶都照内容各块现在的位置画，内容怎么排它跟着变。只画，不接鼠标。
class_name PantheonFacade
extends Control

const ART := "pantheon/facade_marble"
const INK := Color("4b453c")
const HI := Color(1, 1, 1, 0.85)
const LO := Color(0.35, 0.33, 0.29, 0.4)
const CARVE := Color("8f897e")
const NICHE_TOP := Color("8d877c")
const NICHE_FOOT := Color("cdc8bd")
const LIT_TOP := Color("b9853a")
const LIT_FOOT := Color("ffe9a8")
const BRONZE := Color("a8782f")
const GABLE := 60.0
const PILLAR := 24.0
const OVERHANG := 14.0
const FOOT := 26.0
const TEMPLE_H := 250.0

var body: Control = null
var selected: StringName = &""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if body != null:
		body.sort_children.connect(queue_redraw)
		body.resized.connect(queue_redraw)


func _rect_of(path: String) -> Rect2:
	var c := body.get_node_or_null(path) as Control if body != null else null
	if c == null or not c.is_visible_in_tree():
		return Rect2()
	return get_global_transform().affine_inverse() * c.get_global_rect()


func _draw() -> void:
	var tex := UiTheme.art_cached(ART)
	var head := _rect_of("Head")
	var row := _rect_of("Shrines")
	var info := _rect_of("Info")
	var bar := _rect_of("UnlockBar")
	if tex == null or not head.has_area() or not row.has_area() or not bar.has_area():
		return
	var temples: Array[Control] = []
	for c in body.get_node("Shrines").get_children():
		if c is Control and String(c.name).begins_with("Temple_"):
			temples.append(c)
	var left := head.position.x
	var right := head.end.x
	var wall := Rect2(left + OVERHANG, head.end.y, right - left - OVERHANG * 2.0, bar.end.y - head.end.y)
	slab(self, tex, wall)
	# 拱龛和壁柱
	var prev_end := -1.0
	for t in temples:
		var r: Rect2 = get_global_transform().affine_inverse() * t.get_global_rect()
		var niche := Rect2(r.position.x - 4.0, r.position.y + 2.0, r.size.x + 8.0, TEMPLE_H + 6.0)
		_niche(niche, StringName(String(t.name).trim_prefix("Temple_")) == selected)
		if prev_end >= 0.0 and absf(r.position.y - row.position.y) < 4.0:
			_pillar(tex, (prev_end + niche.position.x) * 0.5, niche)
		elif prev_end < 0.0:
			_pillar(tex, niche.position.x - 8.0 - PILLAR * 0.5, niche)
		prev_end = niche.end.x
		if t == temples.back():
			_pillar(tex, niche.end.x + 8.0 + PILLAR * 0.5, niche)
	# 檐部
	var ent := Rect2(left, head.position.y, right - left, head.size.y)
	slab(self, tex, ent)
	draw_line(Vector2(ent.position.x + 3.0, ent.end.y - 8.0), Vector2(ent.end.x - 3.0, ent.end.y - 8.0), CARVE, 1.0)
	draw_line(Vector2(ent.position.x + 3.0, ent.end.y - 7.0), Vector2(ent.end.x - 3.0, ent.end.y - 7.0), HI, 1.0)
	# 山花
	var apex := Vector2((left + right) * 0.5, ent.position.y - GABLE)
	var pts := PackedVector2Array([Vector2(left - 12.0, ent.position.y + 1.0), Vector2(left - 12.0, ent.position.y - 9.0), apex,
		Vector2(right + 12.0, ent.position.y - 9.0), Vector2(right + 12.0, ent.position.y + 1.0)])
	textured(self, tex, pts)
	draw_polyline(PackedVector2Array([pts[1] + Vector2(4, 1), apex + Vector2(0, 5), pts[3] + Vector2(-4, 1)]), HI, 3.0, true)
	var inner := PackedVector2Array([Vector2(left + 110.0, ent.position.y - 8.0), apex + Vector2(0, 15), Vector2(right - 110.0, ent.position.y - 8.0)])
	draw_colored_polygon(inner, Color(0.47, 0.44, 0.38, 0.16))
	draw_polyline(PackedVector2Array([inner[0], inner[1], inner[2], inner[0]]), CARVE, 1.2, true)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, INK, 2.0, true)
	var hub := apex + Vector2(0, 38)
	draw_circle(hub, 13.0, Color("e4e0d7"))
	draw_arc(hub, 13.0, 0.0, TAU, 32, INK, 1.8, true)
	draw_circle(hub, 6.0, BRONZE)
	draw_arc(hub, 6.0, 0.0, TAU, 20, Color("5e3f16"), 1.2, true)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var from := hub + Vector2(side * (20.0 + k * 2.0), 4.0 + k * 6.0 - 6.0)
			draw_line(from, from + Vector2(side * (34.0 - k * 4.0), 5.0 + k), INK, 1.6, true)
	# 资料那块石板上下各一道棱，台阶
	if info.has_area():
		var ledge := Rect2(left, info.position.y - 10.0, right - left, 7.0)
		slab(self, tex, ledge)
	var step := Rect2(left - 12.0, bar.end.y, right - left + 24.0, FOOT)
	slab(self, tex, step)
	draw_line(Vector2(step.position.x + 8.0, step.position.y + 9.0), Vector2(step.end.x - 8.0, step.position.y + 9.0), CARVE, 1.0)
	draw_line(Vector2(step.position.x + 8.0, step.position.y + 10.0), Vector2(step.end.x - 8.0, step.position.y + 10.0), HI, 1.0)


## 一块凸起的石面：铺纹理，左上亮、右下暗，外面一圈墨线
static func slab(on: CanvasItem, tex: Texture2D, r: Rect2) -> void:
	on.draw_texture_rect_region(tex, r, Rect2(r.position, r.size))
	on.draw_line(r.position + Vector2(1, 2), Vector2(r.end.x - 1.0, r.position.y + 2.0), HI, 3.0)
	on.draw_line(r.position + Vector2(2, 1), Vector2(r.position.x + 2.0, r.end.y - 1.0), HI, 3.0)
	on.draw_line(Vector2(r.position.x + 1.0, r.end.y - 2.0), r.end - Vector2(1, 2), LO, 3.0)
	on.draw_line(Vector2(r.end.x - 2.0, r.position.y + 1.0), r.end - Vector2(2, 1), LO, 3.0)
	on.draw_rect(r, INK, false, 2.0)


static func textured(on: CanvasItem, tex: Texture2D, pts: PackedVector2Array) -> void:
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(p / tex.get_size())
	on.draw_colored_polygon(pts, Color.WHITE, uvs, tex)


## 一个拱龛：凹进去，上暗下亮；选中的那座里面点着灯
func _niche(r: Rect2, lit: bool) -> void:
	var rad := r.size.x * 0.5
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var top := LIT_TOP if lit else NICHE_TOP
	var foot := LIT_FOOT if lit else NICHE_FOOT
	pts.append(Vector2(r.position.x, r.end.y))
	for k in 25:
		var a := PI + PI * float(k) / 24.0
		pts.append(Vector2(r.position.x + rad + cos(a) * rad, r.position.y + rad + sin(a) * rad))
	pts.append(r.end)
	for p in pts:
		cols.append(top.lerp(foot, clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
	draw_polygon(pts, cols)
	var shade := PackedVector2Array()
	for k in 13:
		var a := PI + PI * 0.5 * float(k) / 12.0
		shade.append(Vector2(r.position.x + rad + cos(a) * (rad - 4.0), r.position.y + rad + sin(a) * (rad - 4.0)))
	draw_polyline(shade, Color(0.2, 0.18, 0.15, 0.3), 6.0, true)
	draw_line(Vector2(r.position.x + 4.0, r.position.y + rad), Vector2(r.position.x + 4.0, r.end.y), Color(0.2, 0.18, 0.15, 0.3), 6.0)
	var closed := pts.duplicate()
	closed.append(pts[0])
	if lit:
		draw_polyline(closed, Color(BRONZE.lightened(0.35), 0.9), 6.0, true)
	draw_polyline(closed, INK, 2.0, true)
	var floor_ := Rect2(r.position.x, r.end.y - 10.0, r.size.x, 10.0)
	draw_rect(floor_, Color("e4e0d7"))
	draw_line(floor_.position + Vector2(0, 2), Vector2(floor_.end.x, floor_.position.y + 2.0), HI, 2.0)
	draw_rect(floor_, INK, false, 2.0)


## 一根壁柱：柱身带凹槽，上下各一块柱头
func _pillar(tex: Texture2D, cx: float, beside: Rect2) -> void:
	var shaft := Rect2(cx - PILLAR * 0.5, beside.position.y + 4.0, PILLAR, beside.size.y - 4.0)
	slab(self, tex, shaft)
	for k in 3:
		var x := shaft.position.x + 6.0 + k * 6.0
		draw_line(Vector2(x, shaft.position.y + 16.0), Vector2(x, shaft.end.y - 14.0), LO, 1.0)
		draw_line(Vector2(x + 1.0, shaft.position.y + 16.0), Vector2(x + 1.0, shaft.end.y - 14.0), HI, 1.0)
	slab(self, tex, Rect2(shaft.position.x - 6.0, shaft.position.y - 4.0, PILLAR + 12.0, 12.0))
	slab(self, tex, Rect2(shaft.position.x - 6.0, shaft.end.y - 10.0, PILLAR + 12.0, 12.0))
