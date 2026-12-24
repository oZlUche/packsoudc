## MAP06-A 林中空地的点站在哪（原点 = 图的正中）：入口那块在最左，首领那块在最右，两边的路一上一下弯过去；块里的点绕成一小圈。
## 局内、开局预览（[GladeMapLayout]）和水闸所（[Sluice]，新路不许从别的点上穿过去）用同一份
class_name GladeSpots
extends RefCounted

## 一小圈的半径（按点数）
const POINT_RADIUS := {3: 74.0, 4: 90.0, 5: 106.0}
## 椭圆的两个半轴（按空地数）
const AXES := {4: Vector2(350, 270), 5: Vector2(420, 330), 7: Vector2(580, 440)}
## 块里那一小圈试转几个角度，挑小路最短的
const TURNS := 24


static func axes(graph: MapGraph) -> Vector2:
	var n := (graph.layout_meta.get("glades", []) as Array).size()
	return AXES.get(n, Vector2(90.0, 68.0) * float(n)) as Vector2


static func radius_of(glade: Dictionary) -> float:
	return float(POINT_RADIUS.get(int(glade.get("points", 5)), 106.0))


## 第 [param r] 块空地的中心
static func center_of(graph: MapGraph, r: int) -> Vector2:
	var g: Dictionary = graph.layout_meta["glades"][r]
	var half := axes(graph)
	var angle := PI if r == 0 else 0.0
	if int(g["arm"]) >= 0:
		var t := PI * float(int(g["step"]) + 1) / float(int(g["of"]) + 1)     # 从左到右走了多少
		angle = PI + t if int(g["arm"]) == 0 else PI - t
	return Vector2(cos(angle) * half.x, sin(angle) * half.y)


## 点号 → 位置
static func positions(graph: MapGraph) -> Dictionary:
	var out := {}
	var glades: Array = graph.layout_meta.get("glades", [])
	var ring := GladeMapGenerator.ring_of(glades)
	for i in ring.size():
		var r := ring[i]
		var at := center_of(graph, r)
		var k := int(glades[r]["points"])
		var next := center_of(graph, ring[(i + 1) % ring.size()])
		var prev := center_of(graph, ring[i - 1])
		var radius := radius_of(glades[r])
		var best := INF
		var pick := [0.0, 1.0]
		for turn in TURNS:     # 两个小路口（0 号和对面那个）尽量朝着各自要去的空地
			for flip: float in [1.0, -1.0]:
				var spin := TAU * float(turn) / float(TURNS)
				@warning_ignore("integer_division")
				var away := _spot(at, radius, spin, flip, 0, k).distance_to(next) + _spot(at, radius, spin, flip, k / 2, k).distance_to(prev)
				if away < best - 0.01:
					best = away
					pick = [spin, flip]
		for id in graph.node_ids():
			var lay := graph.get_node(id).layout
			if int(lay.get("row", -1)) == r:
				out[id] = _spot(at, radius, pick[0], pick[1], int(lay.get("slot", 0)), k)
	return out


static func _spot(at: Vector2, radius: float, spin: float, flip: float, slot: int, k: int) -> Vector2:
	return at + Vector2.from_angle(spin + flip * TAU * float(slot) / float(k)) * radius
