## MOD-653：从真实的读数层（[HudHost]）量出顶栏看得见的那一块，交给核心层的 [Mod653Shape] / [Mod653Gate]。
## 栏藏着、读数层藏着、「摆读数」时返回空（闸放行）。只读，不改读数层与布局
class_name Mod653Bar
extends RefCounted

const HudBarScript := preload("res://ui/hud/widgets/hud_bar.gd")

var host: HudHost = null


func _init(p_host: HudHost) -> void:
	host = p_host


func bar() -> HudWidget:
	if host == null or not is_instance_valid(host) or not host.is_visible_in_tree():
		return null
	var b: HudWidget = host.widget(&"hud_bar")
	return b if b != null and b.is_visible_in_tree() else null


## 此刻栏看得见的那一块（栏坐标）；没有栏 = null
func shape() -> Mod653Shape:
	var b := bar()
	if b == null:
		return null
	var s := Mod653Shape.new()
	var k := HudBarScript.art_scale()
	s.width = b.size.x
	var tile := UiTheme.art_cached(HudBarScript.SKIN + "bar_tile")
	s.band_h = tile.get_height() * k if tile != null else HudBarScript.design_height()
	var dm: Dictionary = b.call("dial_meta")
	var dial := UiTheme.art_cached(HudBarScript.SKIN + String(dm.get("file", "dial_base")))
	if dial != null:
		s.dial_rect = Rect2(roundf(b.size.x * 0.5) - float(dm.get("center_x", 122)), float(dm.get("top", 0)), dial.get_width() * k, dial.get_height() * k)
		s.dial_mask = dial.get_image()
		if s.dial_mask != null and s.dial_mask.is_compressed():
			s.dial_mask.decompress()
	var inv := b.get_global_transform_with_canvas().affine_inverse()
	for side in [HudBarScript.LEFT, HudBarScript.RIGHT]:
		var r: Rect2 = b.call("end_rect", side)
		if r.has_area():
			s.boxes.append([Mod653Shape.ENDS, inv * r])
	for id in host.widgets:
		var w: HudWidget = host.widgets[id]
		if w == b or not w.is_visible_in_tree() or not host.in_bar_strip(w):
			continue
		s.boxes.append([Mod653Shape.XP if id == HudLayout.XP_BAR else Mod653Shape.PART, inv * w.get_global_rect()])
	return s


## 窗口坐标压着栏上哪一块（给 [member Mod653Gate.cover]）；「摆读数」时一概 ""
func part_at(global: Vector2) -> String:
	if host == null or host.editing:
		return ""
	var b := bar()
	var s := shape()
	if b == null or s == null:
		return ""
	return s.part_at(b.get_global_transform_with_canvas().affine_inverse() * global)
