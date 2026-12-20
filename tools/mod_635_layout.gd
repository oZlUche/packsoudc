## MOD-635：手摆情形用的固定布局 —— 点就摆在给定的画布坐标（加上画布左上角），画布 = 外包框加边距。
class_name Mod635FixedLayout
extends MapLayout

const MARGIN := 120.0

var at: Dictionary = {}


func canvas_size(_graph: MapGraph) -> Vector2:
	var hi := Vector2.ZERO
	for id in at:
		hi = hi.max(at[id])
	return hi + Vector2(MARGIN, MARGIN)


func positions(graph: MapGraph, rect: Rect2) -> Dictionary:
	var out := {}
	if graph == null:
		return out
	for id in graph.node_ids():
		out[id] = rect.position + (at.get(id, Vector2.ZERO) as Vector2)
	return out


static func of(p_at: Dictionary) -> Mod635FixedLayout:
	var l := Mod635FixedLayout.new()
	l.at = p_at
	return l
