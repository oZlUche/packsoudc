## MOD-635：情形。自由模式 7、11 号图照章节取（布局交给真实地图视图）；手摆三例给画布坐标（由调用方的固定布局摆）。
## 只读：章节资产不改。
class_name Mod635Cases
extends RefCounted

const FREE_SEEDS := [7, 11]
## 连续缩放：在起始缩放上再乘这些（照视图中心不动地放大，像滚轮那样）
const ZOOMS := [1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6]
## 往返平移（屏幕像素，累加）：出去两步再原路回来，再往另一边一步、回来
const PANS := [Vector2(137.3, 59.7), Vector2(-211.9, 133.1), Vector2(211.9, -133.1), Vector2(-137.3, -59.7), Vector2(64.4, -187.6), Vector2(-64.4, 187.6)]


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


## 密集长边：高危 1—2、3—4 两条 620 像素的长路平行，相隔 110，两头再连成一圈；中间夹着普通点 5、6、7，外面普通点 8、9 贴着长路
static func dense_long() -> Dictionary:
	return _make([[1, 2, 100, 260], [2, 2, 720, 260], [3, 2, 100, 370], [4, 2, 720, 370],
		[5, 0, 260, 315], [6, 0, 410, 315], [7, 0, 560, 315], [8, 0, 410, 190], [9, 0, 410, 445]],
		[[1, 2], [3, 4], [1, 3], [2, 4], [5, 6], [6, 7], [8, 1], [9, 3]])


## 中高危相邻：高危 1—2—3 一条长路，中危 4—5—6 一条与它平行、相隔 90；两条中间有普通点 7，中危点 5 正对高危 2；
## 另有普通点 8 贴着高危长路外侧
static func mid_high() -> Dictionary:
	return _make([[1, 2, 120, 260], [2, 2, 430, 260], [3, 2, 740, 260], [4, 1, 120, 350], [5, 1, 430, 350], [6, 1, 740, 350],
		[7, 0, 280, 305], [8, 0, 590, 205]],
		[[1, 2], [2, 3], [4, 5], [5, 6], [2, 5], [7, 1], [8, 3]])


static func free_map(s: int) -> MapGraph:
	var src: MapSource = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source
	return src.resolve(s)


## → [{name, key, graph, at（手摆：画布坐标；章节图：空）}]
static func all() -> Array:
	var out: Array = []
	for s in FREE_SEEDS:
		out.append({"name": "自由模式 %d" % s, "key": "free%d" % s, "graph": free_map(s), "at": {}})
	for c in [["普通点被包围", "surrounded", surrounded()], ["密集长边", "dense_long", dense_long()], ["中高危相邻", "mid_high", mid_high()]]:
		out.append({"name": c[0], "key": c[1], "graph": c[2]["graph"], "at": c[2]["at"]})
	return out
