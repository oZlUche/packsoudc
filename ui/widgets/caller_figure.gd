## GATE-01：门口站着的那个小人。有图用图（home/callers/<编号>），没有就画个剪影：孩子两个，猫就是猫
extends Button

const SIZE := Vector2(100, 116)
const UNIT := 84.0     # 剪影按这么高画
const DIR := "home/callers/"
const INK := Color("33261c")
const RIM := Color("e8d8b0")

var who: StringName = &""


func _init() -> void:
	name = "GateCaller"
	flat = true
	custom_minimum_size = SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	hide()


func show_who(id: StringName) -> void:
	who = id
	visible = id != &""
	tooltip_text = GateCallers.name_of(id)
	queue_redraw()


func _draw() -> void:
	paint(self, who, Rect2(Vector2.ZERO, size), is_hovered())


## 画在 [param into] 里（对话那一页也用）
static func paint(on: CanvasItem, id: StringName, into: Rect2, lit: bool = false) -> void:
	var art := UiTheme.art_cached(DIR + String(id).trim_prefix("caller_"))
	if art != null:
		on.draw_texture_rect(art, into, false)
		return
	var base := Vector2(into.get_center().x, into.end.y - 4)
	var k := into.size.y / UNIT
	var rim := RIM if lit else Color(RIM, 0.75)
	match id:
		GateCallers.CAT:
			_cat(on, base, k, rim, 2.5)
			_cat(on, base, k, INK, 0.0)
		GateCallers.TWINS:
			for x in [-16.0, 16.0]:
				_person(on, base + Vector2(x * k, 0), k * 0.62, rim, 3.5)
				_person(on, base + Vector2(x * k, 0), k * 0.62, INK, 0.0)
		_:
			_person(on, base, k, rim, 2.5)
			_person(on, base, k, INK, 0.0)
			if id == GateCallers.LOST:
				on.draw_rect(Rect2(base + Vector2(9, -50) * k, Vector2(20, 26) * k), INK)
			elif id == GateCallers.HUNTER:
				on.draw_line(base + Vector2(22, 0) * k, base + Vector2(18, -62) * k, INK, 3.0 * k, true)
			elif id == GateCallers.SMITH:
				on.draw_line(base + Vector2(18, -14) * k, base + Vector2(24, -38) * k, INK, 3.0 * k, true)
				on.draw_rect(Rect2(base + Vector2(17, -44) * k, Vector2(15, 8) * k), INK)
			elif id == GateCallers.CLERK:
				on.draw_rect(Rect2(base + Vector2(8, -40) * k, Vector2(15, 19) * k), RIM)


static func _person(on: CanvasItem, at: Vector2, k: float, tint: Color, grow: float) -> void:
	on.draw_circle(at + Vector2(0, -64) * k, 10.0 * k + grow, tint, true, -1.0, true)
	var w := grow
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-10 * k - w, -52 * k - w), at + Vector2(10 * k + w, -52 * k - w),
		at + Vector2(17 * k + w, w), at + Vector2(-17 * k - w, w)]), tint)


static func _cat(on: CanvasItem, at: Vector2, k: float, tint: Color, grow: float) -> void:
	on.draw_circle(at + Vector2(0, -13) * k, 13.0 * k + grow, tint, true, -1.0, true)
	on.draw_circle(at + Vector2(-3, -32) * k, 8.5 * k + grow, tint, true, -1.0, true)
	for x in [-9.0, 3.0]:
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(x - grow, -35) * k, at + Vector2(x + 6 + grow, -35) * k, at + Vector2(x + 3, -47 - grow) * k]), tint)
	on.draw_arc(at + Vector2(14, -12) * k, 9.0 * k, -PI * 0.5, PI * 0.6, 14, tint, 4.0 * k + grow, true)
