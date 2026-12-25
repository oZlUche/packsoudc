## 180：开局第三页中栏的地图预览 —— 选中一张图，纸上从中心化开一片（墨化边，`ink_reveal.gdshader`），
## 片里是这张图的底图（按整个窗口铺满裁边，和局内 [MapView] 同一种铺法，入局时纸不跳）与虚线圈。
## 圈数 = 这一档规模**真生成出来**的环数（第三页按种子生成一次交给它），圈距 = 化开半径 ÷ 环数；
## 半径按规模（[constant RADIUS_BY_SCALE]）：小型一团、圈少而疏，大型几乎铺满、圈多而密。
## 没有底图的章：只画圈。不进核心层，只是画面
## 182（作者 2026-10-17 15:26）：纸上还画这张图的几个入口（出生点）的印记，别的节点一概不画（入局转场里一环环长出来）。
## 点印记 / 点空白发信号（选不选、开不开提示窗是开局屏的事）；挑中的入口以它为偏移中心微放大（底图、圈、印记一起动，墨化的那片不动）
## 213：不再以「环」为中心，记的是这张图的布局 + 画布 + 预览缩放（[method preview_zoom]）。格阵（沙漏、塔）同样对准底图、
## 每层画一条虚线（横置沙漏是蝴蝶结）、第 0 层画入口；同心环的数值照旧（圈距 = 缩放 × [constant RingLayoutBase.RING_STEP]）
## 作者 12-05：(1)格阵把图上每一条路都画成虚线（不画点的类型），像同心环的圈一样看得出整张路网；
## (2)底图上盖一层同色调的薄纱，齿轮、房子、山树这些无功能的点缀退到背景（进图不受影响）；
## (3)预览框跟着这张图的路线框架走（[method MapLayout.preview_shape]）：格阵与以后的方框架形态化开圆角矩形、按画布撑满，同心环照旧圆；
## (4)所有图在终点（核心点，首领在那里）上盖一枚终点标记（[member end_mark_art]）
class_name MapPreview
extends Control

## 点了一个入口 / 点了预览上的空白
signal entry_pressed(id: int)
signal blank_pressed
## 出生点悬浮窗（作者 11-28）：停到的入口变了（鼠标停上去 / 手柄焦点挪到它；-1 = 移开了）
signal entry_hovered(id: int)
## 鼠标停到第几个终点标记（首领图标，[member ends] 的下标）；-1 = 移开了
signal end_hovered(index: int)
## RELIC-01【画错的地图】：点了一个还不知道是什么的点
signal place_pressed(id: int)

const SHADER := preload("res://ui/map/ink_reveal.gdshader")
## 化开半径：× 自己较短边的一半
const RADIUS_BY_SCALE := {&"small": 0.55, &"medium": 0.75, &"large": 0.95}
const RADIUS_DEFAULT := 0.75
## 213：格阵没有规模档，按大型化开；画布长边占化开直径几成
const LATTICE_SCALE := &"large"
const LATTICE_FIT := 0.9
## 第一次化开、换图时先收再长
const GROW_SEC := 0.6
const SHRINK_SEC := 0.25
const REGROW_SEC := 0.5
const SHRINK_TO := 0.3
## 墨边模糊多宽（像素）
const SOFTNESS := 24.0
## 虚线圈：一段多长、隔多长；线宽小型粗、大型细
const DASH := 10.0
const DASH_GAP := 8.0
const RING_WIDTH_MAX := 3.0
const RING_WIDTH_MIN := 1.0

## 现在铺的底图（[MapSkin] 的 id）与层数（同心环 = 环数，格阵 = 行数；别的布局 0：只铺底图）
var skin: StringName = &""
var levels: int = 0
## 213：这张图的布局、图、画布（布局坐标）
var layout: MapLayout = null
var graph: MapGraph = null
var canvas: Rect2 = Rect2()
## 作者 12-05 (3)：这张图化开成圆角矩形（路线框架是方的）；假 = 圆
var rect_frame: bool = false
## 作者 12-05 (4)：终点（核心点）离画布中心几个环距（和入口的 rel 一样，和尺寸无关）
var ends: Array[Vector2] = []
## SLUICE-01：挑了闸 —— 新开的路、淹掉的路（[method Sluice.gates] 里的一道；空 = 没开）
var gate: Dictionary = {}
var _veil: Color = Color(0, 0, 0, 0)
## 目标半径与现在的半径（都是 × 较短边一半）
var target_frac: float = 0.0
var radius_frac: float = 0.0:
	set(v):
		radius_frac = v
		_sync_material()
		queue_redraw()
		_redraw_marks()

static var _noise: NoiseTexture2D = null
var _skin_tex: Texture2D = null
var _tween: Tween = null
## 180 定稿：虚线圈的样子（美术 `setup/rings.json` 给小型 / 大型两套，中型取中间）：{width, dash, gap, color}；没给 = 空，按常量画
var _ring_style: Dictionary = {}
## 规模在两套之间的位置（小 0、中 0.5、大 1）
const RING_STYLE_T := {&"small": 0.0, &"medium": 0.5, &"large": 1.0}
## 182：入口印记屏幕上多大（不随圈距缩放，大图上也看得清）、点中的判定多放宽几像素
const MARK_SIZE := 40.0
const MARK_SLOP := 6.0
## 出生点悬浮窗（作者 11-28）：停上去的旗外圈 2 像素描边色、发光色（没挑时的淡金光同色、更淡更窄）
const RING_HOVER := Color("c9a04e")
const GLOW_HOVER := Color("ffd776")
## 182：挑中一个入口时微放大多少倍、视中心往它挪几成、走多久
const ZOOM_IN := 1.35
const ZOOM_SHIFT := 0.4
const ZOOM_SEC := 0.25
## 纸色（深底图上的圈 / 层线）
const MARK_PAPER := Color("efe6cf")
## 作者 12-05 (4)：终点标记的图与屏上大小
static var end_mark_art := "setup/end_mark"     # 探针换样张用
static var end_mark_size := 72.0     # 探针换样张用
## 作者 12-05 (2)：底图上的薄纱多浓（底图的 json 写 `veil` 颜色；没写按深浅给一个）
const VEIL_ALPHA := 0.6
const VEIL_DARK := Color("3f4a51")
const VEIL_LIGHT := Color("d9c9a4")
## 作者 12-05 (3)：矩形框比画布每边多出几像素、离预览四边至少留多少（墨边要在框外化开）、圆角
const FRAME_PAD := 6.0
const FRAME_MARGIN := SOFTNESS + 12.0
const FRAME_CORNER := 18.0
## 格阵的路上每个点画一个小圆点（只标出路口，不分类型）
const PATH_DOT := 2.5
## SLUICE-01：淹掉的路
const FLOOD := Color("5fb4e6")

## 383 第七节：出生点的材料偏向 {出生点 id: 方向}（开局屏填）；旗子右边挂这一系的标签图，选中的加一圈黄铜边（UI设计 v2-5）
var biases: Dictionary = {}:
	set(v):
		biases = v
		_redraw_marks()
const BIAS_ICON := 28.0
const BIAS_RING := Color("b08d3c")
const BIAS_DISC := Color("efe6cf")
## 方向 → 现成的材料标签图（assets/ui/tags/）
const BIAS_TAG := {&"mineral": "stone", &"plant": "herb", &"crafted": "crafted", &"beast": "beast_part", &"magic": "crystal"}

## 182：入口 —— {id, rel（离圆心几个环距的向量，和尺寸无关）, route（路线下标）}
var entries: Array[Dictionary] = []
## 挑中的、鼠标底下的入口（-1 = 没有）
var selected: int = -1:
	set(v):
		selected = v
		_redraw_marks()
var hovered: int = -1
## 停着的终点标记（-1 = 没有）
var end_hover: int = -1
## 出生点悬浮窗 §2（作者 11-28）：还没挑出生点 —— 所有旗描一圈淡金光，提示能点（开局屏按 needs_spawn 设）
var beckon: bool = false:
	set(v):
		if beckon != v:
			beckon = v
			_redraw_marks()
## 微放大：倍数与视中心离圆心的偏移（本地像素）；不放大 = 1 与 0
var view_zoom: float = 1.0:
	set(v):
		view_zoom = v
		queue_redraw()
		_redraw_marks()
var view_shift: Vector2 = Vector2.ZERO:
	set(v):
		view_shift = v
		queue_redraw()
		_redraw_marks()
## 现在放大在哪个入口上（-1 = 没放大）
var zoomed_on: int = -1
var _view_tween: Tween = null
## 印记画在这一层（不挂墨化着色器：最外环正好在墨边上，挂了会被墨边糊掉一半）
var _marks: Control = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL     # 出生点悬浮窗：手柄 / 键盘也能停到旗上
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"softness", SOFTNESS)
	m.set_shader_parameter(&"noise", noise_texture())
	material = m
	resized.connect(_sync_material)
	_marks = Control.new()
	_marks.name = "EntryMarks"
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


## 墨边的噪声（引擎现生成，不要美术图）
static func noise_texture() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.02
		_noise = NoiseTexture2D.new()
		_noise.width = 256
		_noise.height = 256
		_noise.seamless = true
		_noise.noise = n
	return _noise


## 213：换一张图 —— 按 [param p_graph] 的布局定层数与画布：同心环按规模定化开半径，格阵按大型；别的布局只铺底图。
## 第一次从零化开；已经化开着就先收一点再长到新的。[param animate] 假 = 一步到位（测试、转场关着）
func show_graph(skin_id: StringName, p_graph: MapGraph, scale_id: StringName, animate: bool = true) -> void:
	graph = p_graph
	layout = MapLayout.for_graph(p_graph) if p_graph != null else null
	if layout is RingLayoutBase:
		levels = (layout as RingLayoutBase).level_count(p_graph)
	elif layout is LatticeMapLayout:
		levels = LatticeMapLayout.rows_of(p_graph)
		scale_id = LATTICE_SCALE
	elif layout is LineMapLayout:     # AREA-01：小街没有层，照路画全
		levels = 1
		scale_id = LATTICE_SCALE
	else:
		levels = 0
	canvas = Rect2(Vector2.ZERO, layout.canvas_size(p_graph)) if levels > 0 else Rect2()
	rect_frame = levels > 0 and layout.preview_shape() == &"rect"
	ends.clear()
	places.clear()
	if levels > 0:
		var pos := layout.positions(p_graph, canvas)
		for id in p_graph.node_ids():
			if pos.has(id) and not p_graph.entry_ids.has(id) and not p_graph.get_node(id).type in [&"core", &"junction", &"spawn"]:
				places[id] = ((pos[id] as Vector2) - canvas.get_center()) / RingLayoutBase.RING_STEP
			if p_graph.get_node(id).type == &"core" and pos.has(id):
				ends.append(((pos[id] as Vector2) - canvas.get_center()) / RingLayoutBase.RING_STEP)
	_open(skin_id, scale_id, animate)


## SLUICE-01：点没动、只换了路：不重新化开，挑好的出生点也留着
func reroute(p_graph: MapGraph, p_gate: Dictionary) -> void:
	graph = p_graph
	gate = p_gate
	queue_redraw()


func _open(skin_id: StringName, scale_id: StringName, animate: bool) -> void:
	var was_open := radius_frac > 0.0
	skin = skin_id
	_skin_tex = MapSkin.texture(skin_id)
	_veil = veil_color(skin_id)
	target_frac = float(RADIUS_BY_SCALE.get(scale_id, RADIUS_DEFAULT))
	_ring_style = ring_style(scale_id)
	zoom_reset(false)
	if _tween != null:
		_tween.kill()
		_tween = null
	if not animate or not is_inside_tree():
		radius_frac = target_frac
		return
	_tween = create_tween()
	if was_open:
		_tween.tween_property(self, ^"radius_frac", radius_frac * SHRINK_TO, SHRINK_SEC).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		_tween.tween_property(self, ^"radius_frac", target_frac, REGROW_SEC).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	else:
		_tween.tween_property(self, ^"radius_frac", target_frac, GROW_SEC).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## 收起（没有可选的图）
func clear() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	skin = &""
	_skin_tex = null
	levels = 0
	layout = null
	graph = null
	gate = {}
	canvas = Rect2()
	rect_frame = false
	ends.clear()
	places.clear()
	target_frac = 0.0
	radius_frac = 0.0
	set_entries(null)


## 动画直接到头（化开与微放大）
func finish() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	radius_frac = target_frac
	if _view_tween != null:
		_view_tween.kill()
		_view_tween = null
		_apply_view_target()


## 圆心（本地像素）
func center() -> Vector2:
	return size * 0.5


## 半个较短边（像素）：半径的单位
func half_extent() -> float:
	return minf(size.x, size.y) * 0.5


## 化开到头时的半径与圈距（像素；入局转场从这里接）
func target_radius() -> float:
	return target_frac * half_extent()


## 213：预览像素 ÷ 画布像素（入局转场的 zoom0 就是它）。同心环 = 化开半径 ÷ 环数 ÷ 环距；格阵 = 画布长边占化开直径 [constant LATTICE_FIT]
## 作者 12-05 (3)：矩形框 = 画布按预览四边各留 [constant FRAME_MARGIN] 撑满（宽的图横向撑满）
func preview_zoom() -> float:
	if levels <= 0 or not canvas.has_area():
		return 0.0
	if rect_frame:
		var room := size - Vector2(FRAME_MARGIN + FRAME_PAD, FRAME_MARGIN + FRAME_PAD) * 2.0
		if room.x <= 0.0 or room.y <= 0.0:
			return 0.0
		return minf(room.x / canvas.size.x, room.y / canvas.size.y)
	if layout is LatticeMapLayout or layout is LineMapLayout:
		return LATTICE_FIT * 2.0 * target_radius() / maxf(canvas.size.x, canvas.size.y)
	return target_radius() / float(levels) / RingLayoutBase.RING_STEP


## 作者 12-05 (3)：化开到头时矩形框的半宽高（本地像素；圆框 = 零）
func frame_half() -> Vector2:
	if not rect_frame:
		return Vector2.ZERO
	var z := preview_zoom()
	if z <= 0.0:
		return Vector2.ZERO
	return canvas.size * z * 0.5 + Vector2(FRAME_PAD, FRAME_PAD)


## 此刻化开的矩形半宽高（随化开动画缩放）
func frame_half_now() -> Vector2:
	return frame_half() * (radius_frac / target_frac) if target_frac > 0.0 else Vector2.ZERO


## 作者 12-05 (2)：底图上薄纱的颜色（底图 json 的 `veil`；没写按深浅）
static func veil_color(skin_id: StringName) -> Color:
	if String(skin_id) == "":
		return Color(0, 0, 0, 0)
	var m := MapSkin.meta(skin_id)
	var base := Color(String(m["veil"])) if m.has("veil") else (VEIL_LIGHT if MapSkin.tone(skin_id) == UiTheme.TONE_LIGHT else VEIL_DARK)
	return Color(base, VEIL_ALPHA)


## 预览里一层多少像素（= 缩放 × 环距；格阵的行距和环距一样宽，所以入局转场按它算两种形态都对）
func ring_gap() -> float:
	return preview_zoom() * RingLayoutBase.RING_STEP


## 线宽：有美术参数按规模取，没有就环越多越细
func ring_width() -> float:
	if not _ring_style.is_empty():
		return float(_ring_style["width"])
	return clampf(RING_WIDTH_MAX - 0.2 * float(maxi(0, levels - 3)), RING_WIDTH_MIN, RING_WIDTH_MAX)


## 一档规模的虚线样子（小型、大型照 json，中型两套各取一半）；没有 json 空字典
static func ring_style(scale_id: StringName) -> Dictionary:
	var meta := UiTheme.art_meta(UiTheme.ART_RINGS)
	if not meta.has("small") or not meta.has("large"):
		return {}
	var a: Dictionary = meta["small"]
	var b: Dictionary = meta["large"]
	var k := float(RING_STYLE_T.get(scale_id, 0.5))
	var ca := Color(String(a.get("color", "#3a2c1e")), float(a.get("alpha", 0.8)))
	var cb := Color(String(b.get("color", "#3a2c1e")), float(b.get("alpha", 0.8)))
	return {
		"width": lerpf(float(a.get("width", RING_WIDTH_MAX)), float(b.get("width", RING_WIDTH_MIN)), k),
		"dash": lerpf(float(a.get("dash", DASH)), float(b.get("dash", DASH)), k),
		"gap": lerpf(float(a.get("gap", DASH_GAP)), float(b.get("gap", DASH_GAP)), k),
		"color": ca.lerp(cb, k),
	}


#region RELIC-01【画错的地图】：挑一个点看它是什么
## 能挑的点：点 → 离画布中心几个环距
var places: Dictionary = {}
## 还能挑（画出每个点）；挑过的那个（-1 = 没有）
var peeking := false:
	set(v):
		peeking = v
		_redraw_marks()
var peeked: int = -1:
	set(v):
		peeked = v
		_redraw_marks()
var _place_hover := -1
const PLACE_R := 6.0
const PLACE_SLOP := 14.0
const PLACE_ICON := 34.0


func place_point(id: int) -> Vector2:
	return to_view(center() + (places[id] as Vector2) * ring_gap())


func place_at(at: Vector2) -> int:
	var best := -1
	var near := PLACE_SLOP
	if peeking and marks_alpha() > 0.0:
		for id: int in places:
			var d := at.distance_to(place_point(id))
			if d <= near and alpha_at(place_point(id)) >= 0.5:
				best = id
				near = d
	return best


func _draw_places() -> void:
	if peeking:
		for id: int in places:
			var p := place_point(id)
			var a := alpha_at(p)
			_marks.draw_circle(p, PLACE_R, Color(MARK_PAPER, a))
			_marks.draw_arc(p, PLACE_R, 0.0, TAU, 20, Color(RING_HOVER, a), 2.0, true)
			if id == _place_hover:
				_draw_glow(p, GLOW_HOVER, 8.0, a)
	if places.has(peeked) and graph != null and graph.has_node(peeked):
		var p := place_point(peeked)
		var a := alpha_at(p)
		if a > 0.5:
			var type := graph.get_node(peeked).type
			MapNodeStyle.draw_seal(_marks, p, PLACE_ICON * 0.5, MapNodeStyle.of(type)["color"], MapNodeStyle.icon(type))
#endregion


#region 182：入口印记与微放大
## 换上这张图的入口（[param p_graph] 的 `entry_ids`，位置按它的布局真算：同心环、格阵）；null / 别的布局 = 不画入口。选择、放大一并清掉。
## 位置记成「离画布中心几个环距」（rel），和预览尺寸无关
func set_entries(p_graph: MapGraph) -> void:
	entries.clear()
	selected = -1
	hovered = -1
	end_hover = -1
	zoom_reset(false)
	var lay := MapLayout.for_graph(p_graph) if p_graph != null else null
	if lay is RingLayoutBase or lay is LatticeMapLayout or lay is LineMapLayout:
		var area := Rect2(Vector2.ZERO, lay.canvas_size(p_graph))
		var pos := lay.positions(p_graph, area)
		for i in p_graph.entry_ids.size():
			var id := p_graph.entry_ids[i]
			if not pos.has(id):
				continue
			var route := -1     # 格阵没有路线
			for r in p_graph.routes.size():
				if int(p_graph.routes[r].get("entry_id", -1)) == id:
					route = r
			entries.append({"id": id, "rel": ((pos[id] as Vector2) - area.get_center()) / RingLayoutBase.RING_STEP, "route": route})
	_redraw_marks()


func entry_ids() -> Array[int]:
	var out: Array[int] = []
	for e in entries:
		out.append(int(e["id"]))
	return out


## 入口在预览上的位置（本地像素，没放大时）；不是入口返回圆心
func entry_base(id: int) -> Vector2:
	for e in entries:
		if int(e["id"]) == id:
			return center() + (e["rel"] as Vector2) * ring_gap()
	return center()


## 本地点（没放大时的位置）→ 现在屏上画在哪（套上微放大）
func to_view(p: Vector2) -> Vector2:
	return center() + (p - center() - view_shift) * view_zoom


## 入口现在画在哪（本地像素）
func entry_point(id: int) -> Vector2:
	return to_view(entry_base(id))


## 屏上本地点 [param at] 点中了哪个入口（-1 = 没有；印记还没化开出来时一律没有）
func entry_at(at: Vector2) -> int:
	if marks_alpha() <= 0.0:
		return -1
	var best := -1
	var best_d := MARK_SIZE * 0.5 + MARK_SLOP
	for e in entries:
		if mark_alpha(int(e["id"])) < 0.5:
			continue     # 放大后挪出墨化那片的入口看不见，也点不着
		var d := at.distance_to(entry_point(int(e["id"])))
		if d <= best_d:
			best = int(e["id"])
			best_d = d
	return best


## 印记的透明度：纸化开到八成以后才浮出来
func marks_alpha() -> float:
	if target_frac <= 0.0:
		return 0.0
	return clampf((radius_frac / target_frac - 0.8) / 0.2, 0.0, 1.0)


## 一个入口印记的透明度：再乘上「在不在墨化那片里」—— 微放大后被推出那片的入口淡掉（纸上那片以外没有图）
func mark_alpha(id: int) -> float:
	return alpha_at(entry_point(id))


## 屏上本地点 [param p] 上的印记该多不透明：印记浮出来的程度 × 离墨化那片的边多远（圆 = 半径；矩形 = 框外多远）
func alpha_at(p: Vector2) -> float:
	var out := 0.0
	if rect_frame:
		var q := (p - center()).abs() - frame_half_now()
		out = maxf(q.x, q.y)
	else:
		out = p.distance_to(center()) - radius_frac * half_extent()     # 最外一圈就在这里：没放大时入口正好压在上面
	return marks_alpha() * (1.0 - smoothstep(4.0, 16.0, out))


## 作者 12-05 (4)：终点现在画在哪（本地像素，含微放大）
func end_points() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for rel in ends:
		out.append(to_view(center() + rel * ring_gap()))
	return out


## 屏上本地点 [param at] 压着第几个终点标记（-1 = 没有；还没化开出来时一律没有）
func end_at(at: Vector2) -> int:
	var points := end_points()
	for i in points.size():
		if alpha_at(points[i]) >= 0.5 and at.distance_to(points[i]) <= end_mark_size * 0.5:
			return i
	return -1


## 以入口 [param id] 及周围为偏移中心微放大（视中心往它挪 [constant ZOOM_SHIFT]、放大到 [constant ZOOM_IN]）；已经放大在它上面就不动
func zoom_to(id: int, animate: bool = true) -> void:
	if zoomed_on == id:
		return
	zoomed_on = id
	_tween_view(animate)


## 回到不放大
func zoom_reset(animate: bool = true) -> void:
	zoomed_on = -1
	_tween_view(animate)


func _view_target() -> Array:
	if zoomed_on < 0:
		return [1.0, Vector2.ZERO]
	return [ZOOM_IN, (entry_base(zoomed_on) - center()) * ZOOM_SHIFT]


func _apply_view_target() -> void:
	var to := _view_target()
	view_zoom = to[0]
	view_shift = to[1]


func _tween_view(animate: bool) -> void:
	if _view_tween != null:
		_view_tween.kill()
		_view_tween = null
	if not animate or not is_inside_tree():
		_apply_view_target()
		return
	var to := _view_target()
	_view_tween = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_view_tween.tween_property(self, ^"view_zoom", to[0], ZOOM_SEC)
	_view_tween.tween_property(self, ^"view_shift", to[1], ZOOM_SEC)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := entry_at((event as InputEventMouseMotion).position)
		var place := place_at((event as InputEventMouseMotion).position) if h < 0 else -1
		if place != _place_hover:
			_place_hover = place
			_redraw_marks()
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h >= 0 or place >= 0 else Control.CURSOR_ARROW
		var end := end_at((event as InputEventMouseMotion).position) if h < 0 and place < 0 else -1
		if end < 0:
			set_end_hover(-1)     # 先收首领那张，再出旗子的
		set_hovered(h)
		set_end_hover(end)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var hit := entry_at(mb.position)
			if hit >= 0:
				entry_pressed.emit(hit)
			elif place_at(mb.position) >= 0:
				place_pressed.emit(place_at(mb.position))
			else:
				blank_pressed.emit()
			accept_event()
	elif has_focus() and not entries.is_empty():
		# 出生点悬浮窗：手柄 / 键盘焦点在预览上 —— 左右换旗（和停上去一样出悬浮窗），确认 = 挑它
		if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right"):
			var ids := entry_ids()
			var at := ids.find(hovered)
			var step := -1 if event.is_action_pressed(&"ui_left") else 1
			set_hovered(ids[posmod(at + step, ids.size())] if at >= 0 else ids[0])
			accept_event()
		elif event.is_action_pressed(&"ui_accept") and hovered >= 0:
			entry_pressed.emit(hovered)
			accept_event()


## KEYS-01：走得到的 = 每面旗、每个能挑的点
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id in entry_ids():
		out.append(Rect2(entry_point(id), Vector2.ZERO).grow(MARK_SIZE * 0.5))
	for id: int in places if peeking else {}:
		out.append(Rect2(place_point(id), Vector2.ZERO).grow(PLACE_SLOP))
	return out


## 还没挑旗就先停在第一面旗上
func key_home() -> int:
	return 0 if selected < 0 and not entries.is_empty() else -1


## 停到的入口换成 [param id]（-1 = 没有）；变了才重画、发 [signal entry_hovered]
func set_hovered(id: int) -> void:
	if id == hovered:
		return
	hovered = id
	_redraw_marks()
	entry_hovered.emit(id)


func set_end_hover(index: int) -> void:
	if index == end_hover:
		return
	end_hover = index
	end_hovered.emit(index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		set_end_hover(-1)
	if what == NOTIFICATION_MOUSE_EXIT and hovered >= 0:
		set_hovered(-1)
	elif what == NOTIFICATION_FOCUS_ENTER and hovered < 0 and not entries.is_empty() \
			and not get_global_rect().has_point(get_global_mouse_position()):     # 鼠标点进来的不算（停哪看鼠标）
		set_hovered(selected if selected >= 0 else entry_ids()[0])
	elif what == NOTIFICATION_FOCUS_EXIT and hovered >= 0:
		set_hovered(-1)


func _redraw_marks() -> void:
	if _marks != null:
		_marks.queue_redraw()


## 印记：美术图（小旗 `setup/spawn_flag_normal` / `_hover` / `_sel`，选中的红圈画在图里）
func _draw_marks() -> void:
	if marks_alpha() <= 0.0:
		return
	_draw_ends()
	_draw_places()
	for e in entries:
		var id := int(e["id"])
		var p := entry_point(id)
		var a := mark_alpha(id)
		if a <= 0.0:
			continue
		var state := "_sel" if id == selected else ("_hover" if id == hovered else "_normal")
		if id != selected:
			if id == hovered:
				_draw_glow(p, GLOW_HOVER, 10.0, a)     # 停上去：黄铜描边 + 10 像素发光
				_marks.draw_arc(p, MARK_SIZE * 0.5 + 1.0, 0.0, TAU, 40, Color(RING_HOVER, a), 2.0, true)
			elif beckon:
				_draw_glow(p, GLOW_HOVER, 6.0, a * 0.6)     # 还没挑：淡金光
				_marks.draw_arc(p, MARK_SIZE * 0.5 + 1.0, 0.0, TAU, 40, Color(RING_HOVER, a * 0.5), 1.5, true)
		var tex := UiTheme.art_cached(UiTheme.ART_SPAWN_MARK + state)
		if tex != null:
			var half := Vector2(MARK_SIZE, MARK_SIZE) * 0.5
			_marks.draw_texture_rect(tex, Rect2(p - half, half * 2.0), false, Color(1, 1, 1, a))
		_draw_bias(id, p, a)


## 作者 12-05 (4)：终点标记（入口旗下面一层）
func _draw_ends() -> void:
	var tex := UiTheme.art_cached(end_mark_art)
	if tex == null:
		return
	var half := Vector2(end_mark_size, end_mark_size) * 0.5
	for p in end_points():
		var a := alpha_at(p)
		if a > 0.0:
			_marks.draw_texture_rect(tex, Rect2(p - half, half * 2.0), false, Color(1, 1, 1, a))


## 出生点悬浮窗：旗外一圈由里往外渐淡的光（[param width] 像素宽）
func _draw_glow(p: Vector2, color: Color, width: float, a: float) -> void:
	var r0 := MARK_SIZE * 0.5
	var steps := int(width / 2.0)
	for i in steps:
		var t := float(i) / float(maxi(steps, 1))
		_marks.draw_arc(p, r0 + 1.0 + float(i) * 2.0, 0.0, TAU, 40, Color(color, a * 0.55 * (1.0 - t)), 2.0, true)


## 383：旗子右边那枚偏向图标（浅纸底圆片 + 标签图；选中加黄铜圈）
func _draw_bias(id: int, p: Vector2, a: float) -> void:
	var dir: StringName = biases.get(id, &"")
	if dir == &"" or not BIAS_TAG.has(dir):
		return
	var c := p + Vector2(MARK_SIZE * 0.5 + BIAS_ICON * 0.35, -MARK_SIZE * 0.1)
	var r := BIAS_ICON * 0.5
	_marks.draw_circle(c, r, Color(BIAS_DISC, a))
	if id == selected:
		_marks.draw_arc(c, r + 1.5, 0.0, TAU, 32, Color(BIAS_RING, a), 3.0, true)
	var icon := UiTheme.art_cached("tags/" + String(BIAS_TAG[dir]))
	if icon != null:
		var h := Vector2(r, r) * 0.8
		_marks.draw_texture_rect(icon, Rect2(c - h, h * 2.0), false, Color(1, 1, 1, a))
#endregion


func _sync_material() -> void:
	var m := material as ShaderMaterial
	if m == null:
		return
	m.set_shader_parameter(&"center", center())
	m.set_shader_parameter(&"radius", radius_frac * half_extent())
	m.set_shader_parameter(&"rect_half", frame_half())     # 作者 12-05 (3)：零 = 圆
	m.set_shader_parameter(&"rect_ref", target_frac * half_extent())
	m.set_shader_parameter(&"rect_corner", FRAME_CORNER)


func _draw() -> void:
	if radius_frac <= 0.0:
		return
	if _skin_tex != null:
		# 192：和局内同一张纸、同一大小（纸按画布摆，画布按入局转场的 zoom0 缩到这一页）
		# 182：微放大时底图一起放大（直接算放大后的矩形，不用 draw_set_transform：墨化着色器读的是没变换的顶点）
		var shown := paper_on_screen()
		if shown.has_area():
			if not _paper_covers(shown):
				_draw_desk(shown)     # 213：宽图（横置沙漏）的纸上下盖不满化开那片：和局内第一帧一样，纸外是桌面、纸带影子
			draw_texture_rect(_skin_tex, shown, false)
			if _veil.a > 0.0:
				draw_rect(shown, _veil)     # 作者 12-05 (2)：无功能的点缀淡下去
		else:
			# 还没有圈距：按整个窗口铺，本地坐标里窗口左上是 -global_position
			var vp := get_viewport_rect().size
			var area := Rect2(-get_global_rect().position, vp)
			draw_texture_rect_region(_skin_tex, Rect2(to_view(area.position), area.size * view_zoom), MapSkin.cover_region(_skin_tex.get_size(), vp))
			if _veil.a > 0.0:
				draw_rect(Rect2(to_view(area.position), area.size * view_zoom), _veil)
	var gap := ring_gap()
	if gap <= 0.0:
		return
	var ink := line_color()
	var width := ring_width()
	if layout is LatticeMapLayout or layout is LineMapLayout:
		_draw_paths(ink, width)
		return
	var at := to_view(center())
	for lv in range(1, levels + 1):
		_dashed_circle(at, gap * float(lv) * view_zoom, ink, width)
	if layout != null and graph != null:     # 出征草图：环形图也看得见路怎么走；淡一些，不写类型
		_draw_paths(Color(ink, ink.a * 0.55), width * 0.75)


## 圈 / 层线的颜色：美术给的墨色；213：底图是深底（机关沙漏）时换成纸色，墨色压在深底上看不见（UI 深浅规则）
func line_color() -> Color:
	var ink: Color = _ring_style.get("color", Color(UiTheme.INK, 0.75))
	if _skin_tex != null and MapSkin.tone(skin) != UiTheme.TONE_LIGHT:
		return Color(MARK_PAPER, ink.a)
	return ink


## 作者 12-05 (1)：格阵把图上每一条路画成虚线（和局内同一个位置），每个点一个小圆点标出路口；不分类型、不画传送门
func _draw_paths(ink: Color, width: float) -> void:
	var pos := layout.positions(graph, canvas)
	if layout is GladeMapLayout:     # MAP06-A：空地的圆斑和偏向小牌垫在路底下
		var k := preview_zoom() * view_zoom
		for b in (layout as GladeMapLayout).blobs(graph, canvas):
			GladeMapLayout.draw_blob(self, canvas_to_view(b["center"]), float(b["radius"]) * k, b["bias"], k)
	if layout is DeckMapLayout:     # MAP07-A：每层一条甲板线
		for p: Array in (layout as DeckMapLayout).planks(graph, canvas):
			DeckMapLayout.draw_plank(self, canvas_to_view(p[0]), canvas_to_view(p[1]), preview_zoom() * view_zoom)
	for e in graph.edges:
		if e.is_portal() or not pos.has(e.from_id) or not pos.has(e.to_id):
			continue
		_dashed_line(canvas_to_view(pos[e.from_id]), canvas_to_view(pos[e.to_id]), ink, width)
	_draw_gate(pos, width)
	var dot := maxf(PATH_DOT, width) * view_zoom
	for id in pos:
		draw_circle(canvas_to_view(pos[id]), dot, ink)


## SLUICE-01：新开的路画金色实线，淹掉的路画蓝色水纹
func _draw_gate(pos: Dictionary, width: float) -> void:
	if gate.is_empty():
		return
	var a := canvas_to_view(pos[int(gate["open"][0])])
	var b := canvas_to_view(pos[int(gate["open"][1])])
	draw_line(a, b, Color(UiTheme.INK, 0.8), width + 5.0, true)
	draw_line(a, b, GLOW_HOVER, width + 2.0, true)
	a = canvas_to_view(pos[int(gate["flood"][0])])
	b = canvas_to_view(pos[int(gate["flood"][1])])
	var side := (b - a).orthogonal().normalized()
	var wave := PackedVector2Array()
	var steps := maxi(8, int(a.distance_to(b) / 3.0))
	for i in steps + 1:
		wave.append(a.lerp(b, float(i) / steps) + side * sin(float(i) * 3.0 / 14.0 * TAU) * 4.0)
	draw_polyline(wave, Color(UiTheme.INK, 0.8), width + 5.0, true)
	draw_polyline(wave, FLOOD, width + 2.0, true)


## 画布上一点 → 预览上画在哪（本地像素，含微放大）
func canvas_to_view(p: Vector2) -> Vector2:
	return to_view(center() + (p - canvas.get_center()) * preview_zoom())


## 213：纸盖没盖住化开那片（外接方形；作者 12-05 (3)：矩形框就是框本身）
func _paper_covers(shown: Rect2) -> bool:
	if rect_frame:
		var h := frame_half_now() + Vector2(SOFTNESS, SOFTNESS)
		return shown.encloses(Rect2(center() - h, h * 2.0))
	var r := radius_frac * half_extent() + SOFTNESS
	return shown.encloses(Rect2(center() - Vector2(r, r), Vector2(r, r) * 2.0))


## 213：纸外的桌面（[constant MapView.ART_DESK] 平铺）与纸影，和局内 [MapView] 同一种画法
func _draw_desk(shown: Rect2) -> void:
	var desk := UiTheme.art_cached(MapView.ART_DESK)
	if desk != null:
		var step := desk.get_size()
		for y in range(0, int(ceil(size.y / step.y))):
			for x in range(0, int(ceil(size.x / step.x))):
				draw_texture(desk, Vector2(x, y) * step)
	var k := shown.size.x / maxf(1.0, MapSkin.paper_rect(skin, canvas).size.x)     # 影子按纸的缩放
	draw_rect(Rect2(shown.position + MapView.PAPER_SHADOW * k, shown.size).grow(2.0 * k), MapView.PAPER_SHADOW_COLOR)


## 192：纸在这一页上的矩形（本地像素，含 182 的微放大）。和局内 [MapView] 在入局 zoom0 = 圈距 / RING_STEP 时一样大、一样摆；
## 没底图或还没有圈距是空矩形
func paper_on_screen() -> Rect2:
	var zoom_p := preview_zoom()
	if _skin_tex == null or zoom_p <= 0.0:
		return Rect2()
	var paper := MapSkin.paper_rect(skin, canvas)
	if not paper.has_area():
		return Rect2()
	return Rect2(canvas_to_view(paper.position), paper.size * zoom_p * view_zoom)


func _dashed_line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var length := a.distance_to(b)
	if length <= 0.0:
		return
	var dir := (b - a) / length
	var on := float(_ring_style.get("dash", DASH))
	var step := on + float(_ring_style.get("gap", DASH_GAP))
	var d := 0.0
	while d < length:
		draw_line(a + dir * d, a + dir * minf(d + on, length), color, width, true)
		d += step


func _dashed_circle(at: Vector2, r: float, color: Color, width: float) -> void:
	var on := float(_ring_style.get("dash", DASH))
	var step := (on + float(_ring_style.get("gap", DASH_GAP))) / r
	var dash := on / r
	var a := 0.0
	while a < TAU:
		draw_arc(at, r, a, minf(a + dash, TAU), 4, color, width, true)
		a += step
