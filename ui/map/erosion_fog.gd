## 侵蚀雾（作者 11-30）：地图上被侵蚀的那几档盖一层雾，往里推一档雾就慢慢盖进去（缩圈）。
## 自己是一块离屏 SubViewport，里面一张全屏 ColorRect 跑 [code]erosion_fog.gdshader[/code]；
## [MapView] 画完节点、画玩家棋子之前把这张纹理贴上来 —— 雾盖住纸、路和节点（作者 11-30），棋子和红色预警环在雾上面。
## 每个点的「侵蚀份量」朝目标慢慢走（外圈先、里圈后），所以一档推进是雾一点点盖过去，不是一下子变色。
class_name ErosionFog
extends SubViewport

const MAX_PTS := 160
## 雾盖过一个点要几秒
const CREEP_SEC := 1.6
## 同一档里从外往里，按离图心的远近错开多少秒（越靠里越晚）
const STAGGER_SEC := 0.9

## 作者 11-30 选的 D 绿灰雾：偏灰的苔绿，边上描一道深一点的绿灰
const LOOK := {"fog_color": Color(0.56, 0.62, 0.55), "rim_color": Color(0.36, 0.42, 0.34, 0.8), "max_alpha": 0.8, "rim": 0.5, "grain": 0.4, "warn_alpha": 0.38}

var _rect: ColorRect = null
var _mat: ShaderMaterial = null
## id → 现在的侵蚀份量（0..1）
var _amt: Dictionary = {}
## id → 还要等几秒才开始盖（同一档里外先里后）
var _delay: Dictionary = {}


func _init() -> void:
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://ui/map/erosion_fog.gdshader")
	_mat.set_shader_parameter("noise", MapPreview.noise_texture())
	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	for k in LOOK:
		_mat.set_shader_parameter(k, LOOK[k])


## 清掉动画状态（换图、开新局）
func reset() -> void:
	_amt.clear()
	_delay.clear()


## 每帧：[param targets] = id → [屏幕位置, 侵蚀目标 0/1, 预警 0/1]；[param center] 屏幕上的图心；
## [param snap] 真 = 直接到位（刚打开地图、读档）
func update(view_size: Vector2, clip: Rect2, targets: Dictionary, center: Vector2, delta: float, snap: bool) -> void:
	var sz := Vector2i(maxi(1, int(view_size.x)), maxi(1, int(view_size.y)))
	if size != sz:
		size = sz
	_rect.size = view_size
	var far := 1.0
	for id in targets:
		far = maxf(far, ((targets[id][0] as Vector2) - center).length())
	snap = snap or _amt.is_empty()
	var pts := PackedVector4Array()
	for id in targets:
		var row: Array = targets[id]
		var p: Vector2 = row[0]
		var goal := float(row[1])
		var cur := float(_amt.get(id, goal if snap else 0.0))
		if snap:
			cur = goal
		elif cur < goal:
			if not _delay.has(id):
				_delay[id] = (1.0 - (p - center).length() / far) * STAGGER_SEC
			var wait := float(_delay[id]) - delta
			_delay[id] = wait
			if wait <= 0.0:
				cur = minf(goal, cur + delta / CREEP_SEC)
		elif cur > goal:
			cur = maxf(goal, cur - delta / CREEP_SEC)
		if cur >= goal:
			_delay.erase(id)
		_amt[id] = cur
		if pts.size() < MAX_PTS:
			pts.append(Vector4(p.x, p.y, _ease(cur), float(row[2])))
	var spacing := _spacing(pts)
	_mat.set_shader_parameter("count", pts.size())
	_mat.set_shader_parameter("pts", pts)
	_mat.set_shader_parameter("sigma", clampf(spacing * 0.55, 18.0, 140.0))
	_mat.set_shader_parameter("clip", Vector4(clip.position.x, clip.position.y, clip.size.x, clip.size.y))
	_mat.set_shader_parameter("noise_scale", clampf(spacing * 3.0, 120.0, 520.0))
	_mat.set_shader_parameter("warp", clampf(spacing * 0.5, 10.0, 70.0))


## 点和点隔多远（每个点到最近邻的中位数，屏幕像素）：雾的边宽、噪声尺度都按它缩放，缩放地图时雾跟着变
static func _spacing(pts: PackedVector4Array) -> float:
	var near: Array[float] = []
	for i in pts.size():
		var best := INF
		for j in pts.size():
			if i != j:
				best = minf(best, Vector2(pts[i].x, pts[i].y).distance_to(Vector2(pts[j].x, pts[j].y)))
		if best < INF:
			near.append(best)
	if near.is_empty():
		return 100.0
	near.sort()
	return near[int(near.size() / 2.0)]


## 盖过来先慢后快再慢
static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


## 还有点在盖（动画没完）
func creeping() -> bool:
	return not _delay.is_empty()
