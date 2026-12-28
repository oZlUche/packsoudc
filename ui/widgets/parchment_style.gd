## 羊皮纸的底（作者 12-27：「羊毛般淡黄色背景需要重新制作，作为 UI 组件的一部分」）。
## 以前是一张 264 × 64 的小条横着拉、竖着重复，上下还是齐的；现在纸多大都不拉伸：
## 纸身一张平铺，四边是一段一段接起来的毛边（每边 [constant KINDS] 段换着用），四角各一块。
## 大纸才有装饰（[method dressed]），小纸签只有毛边，毛边按纸的大小一起缩。贴图由 `tools/gen_parchment.py` 画
class_name ParchmentStyle
extends StyleBox

const ART := "kit/parchment/"
const TORN := &"torn"          ## 毛边
const PAGE := &"page"          ## 手抄本：细线框加角花
const STITCHED := &"stitched"  ## 皮绳缝边

## 下面几个和 tools/gen_parchment.py 里的一样（贴图按两倍画）
const K := 2.0
const SEG := 48.0
const OUT := 6.0
const BAND := 40.0
const KINDS := 8
const GUT := 2.0
const BODY := 512.0
const INSET := 9.0
const FLOURISH := 44.0

## 短边到这么长、内边距也留够（左右 [constant DRESS_PAD_X]、上下 [constant DRESS_PAD_Y]）才画装饰，不压着字
const DRESS_SIDE := 170.0
const DRESS_PAD_X := 22.0
const DRESS_PAD_Y := 18.0
const RULE_AT := 14.0
const CORNER := 36.0     # 角花画多大
const RULE_INK := Color("7a4e24")

@export var trim: StringName = PAGE


static func has_all() -> bool:
	return UiTheme.has_art(ART + "body") and UiTheme.has_art(ART + "torn")


## 这么大的一张纸画不画装饰
func dressed(size: Vector2) -> bool:
	if minf(size.x, size.y) < DRESS_SIDE:
		return false
	return minf(get_content_margin(SIDE_LEFT), get_content_margin(SIDE_RIGHT)) >= DRESS_PAD_X \
		and minf(get_content_margin(SIDE_TOP), get_content_margin(SIDE_BOTTOM)) >= DRESS_PAD_Y


## 毛边缩放多少：短边放不下两个角就一起缩，只比两个角多一点就放大一点，免得中间挤一小截
static func edge_scale(size: Vector2) -> float:
	var fit := minf(size.x, size.y) / (SEG * 2.0)
	return fit if fit < 1.25 else 1.0


func _draw(to: RID, rect: Rect2) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	var rich := dressed(rect.size)
	var k := edge_scale(rect.size)
	_body(to, rect.grow(-INSET * k))
	var edge := UiTheme.art_cached(ART + ("stitched" if rich and trim == STITCHED else "trimmed" if rich and trim == PAGE else "torn"))
	if edge != null:
		_edges(to, rect, k, edge.get_rid())
	if rich and trim == PAGE:
		_rules(to, rect)


## 纸纹平铺；从哪儿铺起按纸的大小错开，几张不同的纸不会是同一块纹
func _body(to: RID, r: Rect2) -> void:
	var tex := UiTheme.art_cached(ART + "body")
	if tex == null:
		return
	var from := Vector2(fposmod(r.size.x * 1.7 + r.size.y * 0.6, BODY), fposmod(r.size.y * 2.3, BODY)).floor()
	var y := 0.0
	while y < r.size.y:
		var v := fposmod(from.y + y, BODY)
		var h := minf(BODY - v, r.size.y - y)
		var x := 0.0
		while x < r.size.x:
			var u := fposmod(from.x + x, BODY)
			var w := minf(BODY - u, r.size.x - x)
			_piece(to, tex.get_rid(), Rect2(r.position + Vector2(x, y), Vector2(w, h)), Vector2(u, v) * K + Vector2(GUT, GUT), Vector2(w, h) * K)
			x += w
		y += h


func _edges(to: RID, r: Rect2, k: float, tex: RID) -> void:
	var lw := SEG * K + GUT * 2.0          # 图里一格：沿边、往里、角
	var lh := (BAND + OUT) * K + GUT * 2.0
	var cw := (SEG + OUT) * K + GUT * 2.0
	var corner := SEG * k
	var thick := (BAND + OUT) * k
	var out := OUT * k
	var pick := int(r.size.x) * 7 + int(r.size.y) * 13
	for flat: bool in [true, false]:
		var run := (r.size.x if flat else r.size.y) - corner * 2.0
		if run < 0.5:
			continue
		var n := maxi(1, roundi(run / (SEG * k)))
		var step := run / n
		for i in n:
			var at := corner + step * i
			for far in 2:
				var kind := posmod(pick + i * 3 + far * 5 + (0 if flat else 2), KINDS)
				if flat:
					var y := r.end.y - thick + out if far == 1 else r.position.y - out
					_piece(to, tex, Rect2(r.position.x + at, y, step, thick), Vector2(kind * lw, far * lh) + Vector2(GUT, GUT), Vector2(SEG, BAND + OUT) * K)
				else:
					var x := r.end.x - thick + out if far == 1 else r.position.x - out
					_piece(to, tex, Rect2(x, r.position.y + at, thick, step), Vector2(kind * lh, lh * 2.0 + far * lw) + Vector2(GUT, GUT), Vector2(BAND + OUT, SEG) * K)
	var side := corner + out
	for i in 4:
		var p := Vector2(r.end.x - corner if i % 2 == 1 else r.position.x - out, r.end.y - corner if i >= 2 else r.position.y - out)
		_piece(to, tex, Rect2(p, Vector2(side, side)), Vector2(i * cw, lh * 2.0 + lw * 2.0) + Vector2(GUT, GUT), Vector2(SEG + OUT, SEG + OUT) * K)


## 手抄本的细线框：外粗里细两道线，四角一枝角花
func _rules(to: RID, rect: Rect2) -> void:
	var tex := UiTheme.art_cached(ART + "flourish")
	if tex == null:
		return
	var r := rect.grow(-RULE_AT)
	for spec: Array in [[0.0, 1.5, 0.62], [3.5, 1.0, 0.36]]:
		var q := r.grow(-float(spec[0]))
		var w: float = spec[1]
		var ink := Color(RULE_INK, spec[2])
		var gap := CORNER - 5.0 - float(spec[0])     # 让开角花
		for y: float in [q.position.y, q.end.y - w]:
			RenderingServer.canvas_item_add_rect(to, Rect2(q.position.x + gap, y, q.size.x - gap * 2.0, w), ink)
		for x: float in [q.position.x, q.end.x - w]:
			RenderingServer.canvas_item_add_rect(to, Rect2(x, q.position.y + gap, w, q.size.y - gap * 2.0), ink)
	var at := rect.grow(-RULE_AT + 4.0)
	for i in 4:
		var p := Vector2(at.end.x - CORNER if i % 2 == 1 else at.position.x, at.end.y - CORNER if i >= 2 else at.position.y)
		_piece(to, tex.get_rid(), Rect2(p, Vector2(CORNER, CORNER)), Vector2(i * (FLOURISH * K + GUT * 2.0) + GUT, GUT), Vector2(FLOURISH, FLOURISH) * K, Color(1, 1, 1, 0.8))


func _piece(to: RID, tex: RID, dst: Rect2, from: Vector2, size: Vector2, tint: Color = Color.WHITE) -> void:
	RenderingServer.canvas_item_add_texture_rect_region(to, dst, tex, Rect2(from, size), tint, false, false)
