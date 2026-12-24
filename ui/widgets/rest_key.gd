## 原地休整的小按钮（作者 2026-12-24 选 A）：挂在顶端栏的体力心下面，画「沙漏 → 心」；代价停上去才写（纸签 [SpawnTip]）。
## 这一下会关掉免费撤离点时，按钮变宽，右边多一枚划掉的撤离点；停着时那个点在地图上圈红。
## 能拿焦点：键盘、手柄选到它也出纸签。时间不够就灰着，纸签写原因
class_name RestKey
extends Button

const H := 34.0
const ICON := 22.0
const PAD := 8.0
const ARROW := 14.0
const WARN := Color("c8362c")
const INK := Color("3a2f24")
const PAPER := Color("efe3c4")
const PAPER_HOT := Color("fff6dc")

var _tip: SpawnTip = null
var _title := ""
var _warn := ""
var _body := ""
## 会不会关掉免费撤离点
var closing := false
## 那个点现在在屏上哪（全局坐标；不在屏上 = 空）
var closing_rect := Callable()


func _init() -> void:
	name = "FieldRest"
	text = ""
	focus_mode = Control.FOCUS_ALL
	theme_type_variation = UiTheme.BUTTON_ART
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tip = SpawnTip.new()
	add_child(_tip)
	mouse_entered.connect(_show_tip)
	focus_entered.connect(_show_tip)
	mouse_exited.connect(_drop_tip)
	focus_exited.connect(_drop_tip)
	visibility_changed.connect(_drop_tip)


## [param title] 名字；[param warn] 会关掉撤离点那句（空 = 不会）；[param body] 代价或不能用的原因
func set_state(title: String, warn: String, body: String, off: bool) -> void:
	if title == _title and warn == _warn and body == _body and off == disabled:
		return
	_title = title
	_warn = warn
	_body = body
	disabled = off
	closing = warn != ""
	custom_minimum_size = Vector2(PAD * 2.0 + ICON * 2.0 + ARROW + ((ICON + 8.0) if closing else 0.0), H)
	reset_size()
	queue_redraw()
	if _tip.is_open():
		_show_tip()


func tip() -> SpawnTip:
	return _tip


## 纸签要写的字，不管现在开没开（测试看）
func tip_words() -> String:
	return " ".join([_title, _warn, _body]).replace("\n", " ")


func _show_tip() -> void:
	if not is_visible_in_tree():
		return
	var box := get_global_rect()
	var room := get_viewport_rect()
	room = Rect2(0.0, box.position.y, room.size.x, room.size.y - box.position.y)     # 纸签不往上盖住体力心
	_tip.show_for(0, _title, _warn, _body, box.get_center(), box.size.x * 0.5 + 8.0, room)
	queue_redraw()


func _drop_tip() -> void:
	if is_visible_in_tree() and (is_hovered() or has_focus()):
		return
	_tip.close()
	queue_redraw()


func _process(_delta: float) -> void:
	if closing and _tip.is_open():
		queue_redraw()     # 地图在动，红圈跟着


func _draw() -> void:
	var a := 0.4 if disabled else 1.0
	var hot := is_hovered() or has_focus()
	var plate := Rect2(Vector2.ZERO, size).grow(-1.0)
	draw_rect(plate, PAPER_HOT if hot and not disabled else PAPER)
	draw_rect(plate, WARN if closing else Color(INK, a), false, 3.0 if hot else 1.5)
	var y := size.y * 0.5
	var x := PAD
	_icon("cost_time", x, y, a)
	x += ICON
	var mid := x + ARROW * 0.5
	draw_polyline(PackedVector2Array([Vector2(mid - 2.5, y - 5.0), Vector2(mid + 2.5, y), Vector2(mid - 2.5, y + 5.0)]), Color(INK, a), 2.0, true)
	x += ARROW
	_icon("hud/topbar2/heart_full", x, y, a)
	if not closing:
		return
	x += ICON + 8.0
	var c := Vector2(x + ICON * 0.5, y)
	draw_circle(c, ICON * 0.5 + 1.0, WARN)
	var gate := MapNodeStyle.icon(&"extract")
	if gate != null:
		draw_texture_rect(gate, Rect2(c - Vector2.ONE * 9.0, Vector2.ONE * 18.0), false)
	draw_line(c + Vector2(-9, 9), c + Vector2(9, -9), Color.WHITE, 4.0, true)
	draw_line(c + Vector2(-9, 9), c + Vector2(9, -9), WARN, 2.0, true)
	var at: Rect2 = closing_rect.call() if _tip.is_open() and closing_rect.is_valid() else Rect2()
	if at.has_area():
		var here := get_global_transform().affine_inverse() * at.get_center()
		draw_arc(here, at.size.x * 0.5 + 8.0, 0.0, TAU, 48, WARN, 4.0, true)


func _icon(art: String, x: float, y: float, a: float) -> void:
	var tex := UiTheme.art_cached(art)
	if tex != null:
		draw_texture_rect(tex, Rect2(Vector2(x, y - ICON * 0.5), Vector2.ONE * ICON), false, Color(1, 1, 1, a))
