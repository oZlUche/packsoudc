## RAIN-SNOW-01：画面上的雨丝、雪片。铺满父控件，不挡鼠标；关了界面动画就停着不动。
## 全部雨丝（雪片）是一张只建一次的网格，一次画完，位置由 [code]sky_fall.gdshader[/code] 算 ——
## 每帧只递一个时间。别改回在 _draw 里逐片画：那样每帧要多几百次绘制，很拖帧数（作者 12-25）
class_name SkyFall
extends Control

const RAIN_COUNT := 220
const SNOW_COUNT := 190
const RAIN_TINT := Color(0.16, 0.24, 0.36, 0.20)
const SNOW_TINT := Color(0.86, 0.92, 1.0, 0.12)
const RAIN_INK := Color(0.84, 0.92, 1.0, 0.68)
const SNOW_INK := Color(1.0, 1.0, 1.0, 0.88)
## 雪片的深色边：落在浅色的地上也看得见
const SNOW_EDGE := Color(0.30, 0.40, 0.54, 0.34)
const RAIN_SPEED := 1050.0
const SNOW_SPEED := 70.0
const MARGIN := 60.0

const SHADER := preload("res://ui/widgets/sky_fall.gdshader")

var kind: StringName = &""
var _now := 0.0
var _mat := ShaderMaterial.new()
var _mesh: ArrayMesh = null
var _layer := Control.new()


## 不下雨雪返回 null
static func make(p_kind: StringName, moving: bool) -> SkyFall:
	if not RainSnow.KINDS.has(p_kind):
		return null
	var out := SkyFall.new()
	out.name = "SkyFall"
	out.kind = p_kind
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.clip_contents = true
	out.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	out._fill()
	out.set_process(moving)
	return out


func _fill() -> void:
	var raining := kind == RainSnow.RAIN
	_mesh = _mesh_of(RAIN_COUNT if raining else SNOW_COUNT)
	_mat.shader = SHADER
	_mat.set_shader_parameter("raining", raining)
	_mat.set_shader_parameter("margin", MARGIN)
	_mat.set_shader_parameter("speed", RAIN_SPEED if raining else SNOW_SPEED)
	_mat.set_shader_parameter("ink", RAIN_INK if raining else SNOW_INK)
	_mat.set_shader_parameter("edge", SNOW_EDGE)
	_layer.name = "Drops"
	_layer.material = _mat
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.draw.connect(_draw_drops)
	add_child(_layer)


## 每一滴一个方片。顶点放它的 x、y（0 到 1），UV 放是哪个角，颜色放远近和摆动的相位，都给着色器用
static func _mesh_of(count: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var at := PackedVector2Array()
	var corner := PackedVector2Array()
	var look := PackedColorArray()
	var index := PackedInt32Array()
	for i in count:
		var spot := Vector2(rng.randf(), rng.randf())
		var tone := Color(rng.randf(), rng.randf(), 0.0)
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			at.append(spot)
			corner.append(c)
			look.append(tone)
		for k: int in [0, 1, 2, 0, 2, 3]:
			index.append(i * 4 + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_TEX_UV] = corner
	arrays[Mesh.ARRAY_COLOR] = look
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_now += delta
		_mat.set_shader_parameter("now", _now)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), RAIN_TINT if kind == RainSnow.RAIN else SNOW_TINT)


## 只在大小变了时重画
func _draw_drops() -> void:
	_mat.set_shader_parameter("span", _layer.size + Vector2.ONE * MARGIN * 2.0)
	# 网格自己的范围只有 0 到 1，着色器才把它铺开，所以告诉引擎实际画多大，免得被当成在屏外
	RenderingServer.canvas_item_set_custom_rect(_layer.get_canvas_item(), true, Rect2(Vector2.ZERO, _layer.size))
	_layer.draw_mesh(_mesh, null)
