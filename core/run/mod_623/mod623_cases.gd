## MOD-623：普通点误染的重放情形。手摆两例直接给画布坐标（缩放 1、平移 HAND_PAN 时的位置）；自由模式 7、11 号图照章节取，
## 画布坐标、起始缩放与平移由调用方的 [param place] 给（core 不认识布局）。只读：章节资产不改。
class_name Mod623Cases
extends RefCounted

const FREE_SEEDS := [7, 11]
const HAND_PAN := Vector2(80, 60)
## 连续缩放：在起始缩放上再乘这些（照屏幕中心不动地放大，像滚轮那样）
const ZOOMS := [1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6]
## 连续平移：在同一缩放上再挪这些（屏幕像素）
const SHIFTS := [Vector2.ZERO, Vector2(137.3, 59.7), Vector2(-211.9, 133.1), Vector2(64.4, -187.6)]


static func _node(g: MapGraph, id: int, danger: int) -> void:
	var n := MapNode.new()
	n.id = id
	n.type = &"battle"
	n.danger = danger
	n.layout = {"col": id, "row": 0}
	g.add_node(n)


static func _make(spec: Array, links: Array) -> Dictionary:
	var g := MapGraph.new()
	g.layout_kind = &"line"
	var at := {}
	for s in spec:
		_node(g, int(s[0]), int(s[1]))
		at[int(s[0])] = Vector2(s[2], s[3])
	for e in links:
		g.connect_nodes(e[0], e[1])
	return {"graph": g, "at": at}


## 普通点被包围：高危 1-6 围成半径 95 的六边形（只连环路），正中是普通点 7，外面一个普通点 8 连着高危 1
static func surrounded() -> Dictionary:
	var spec: Array = []
	var links: Array = []
	for i in 6:
		var p := Vector2(420, 320) + Vector2.from_angle(TAU * i / 6.0) * 95.0
		spec.append([i + 1, 2, p.x, p.y])
		links.append([i + 1, (i + 1) % 6 + 1])
	spec.append([7, 0, 420, 320])
	spec.append([8, 0, 700, 320])
	links.append([1, 8])
	links.append([7, 8])
	return _make(spec, links)


## 密集长边：高危 1—2、3—4 两条 620 像素的长路平行，相隔 110，两头再连成一圈；中间夹着三个普通点 5、6、7，
## 外面还有普通点 8、9 贴着长路
static func dense_long() -> Dictionary:
	return _make([[1, 2, 100, 260], [2, 2, 720, 260], [3, 2, 100, 370], [4, 2, 720, 370],
		[5, 0, 260, 315], [6, 0, 410, 315], [7, 0, 560, 315], [8, 0, 410, 190], [9, 0, 410, 445]],
		[[1, 2], [3, 4], [1, 3], [2, 4], [5, 6], [6, 7], [8, 1], [9, 3]])


static func free_map(s: int) -> MapGraph:
	var src: MapSource = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source
	return src.resolve(s)


## → [{name, graph, pos（画布坐标）, zoom, pan}]；[param place] = func(graph) -> {pos, zoom, pan}
static func all(place: Callable) -> Array:
	var out: Array = []
	for s in FREE_SEEDS:
		var g := free_map(s)
		var pl: Dictionary = place.call(g)
		out.append({"name": "自由模式 %d" % s, "graph": g, "pos": pl["pos"], "zoom": pl["zoom"], "pan": pl["pan"]})
	for c in [["普通点被包围", surrounded()], ["密集长边", dense_long()]]:
		out.append({"name": c[0], "graph": c[1]["graph"], "pos": c[1]["at"], "zoom": 1.0, "pan": HAND_PAN})
	return out


## 画布坐标 → 屏幕坐标：缩放照屏幕中心 [param mid] 不动地放大，再挪 [param shift]
static func screen_of(c: Dictionary, zoom: float, shift := Vector2.ZERO, mid := Vector2(800, 500)) -> Dictionary:
	var z := float(c["zoom"]) * zoom
	var pan: Vector2 = mid - (mid - (c["pan"] as Vector2)) * zoom + shift
	var out := {}
	for id in c["pos"]:
		out[id] = (c["pos"][id] as Vector2) * z + pan
	return out
