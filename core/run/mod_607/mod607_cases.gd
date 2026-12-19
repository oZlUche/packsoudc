## MOD-607：异级边界的重放情形。手摆四例直接给屏幕坐标（缩放 1、平移 0 时的位置）；自由模式 7、11 号图照章节取，坐标由调用方的布局给。只读：章节资产不改。
class_name Mod607Cases
extends RefCounted

const FREE_SEEDS := [7, 11]


static func _node(g: MapGraph, id: int, danger: int, type := "battle") -> void:
	var n := MapNode.new()
	n.id = id
	n.type = StringName(type)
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


## 长边贴邻：中危 1—2 与高危 3—4 两条 600 像素的长路平行，相隔 80；另有普通点 5、6 把两条路接起来
static func long_adjacent() -> Dictionary:
	return _make([[1, 1, 100, 300], [2, 1, 700, 300], [3, 2, 100, 380], [4, 2, 700, 380], [5, 0, 400, 150], [6, 0, 400, 560]],
		[[1, 2], [3, 4], [5, 1], [5, 2], [3, 6], [4, 6], [2, 4]])


## 极近两点：中危 1 与高危 2 相距 52（不到三个节点半径），各自另有一个同级点连着
static func close_pair() -> Dictionary:
	return _make([[1, 1, 400, 300], [2, 2, 452, 300], [3, 1, 160, 300], [4, 2, 700, 300], [5, 0, 400, 120], [6, 0, 452, 480]],
		[[3, 1], [1, 2], [2, 4], [1, 5], [2, 6]])


## 包围：高危 1 在中间，中危 2-7 围成半径 110 的六边形（环路 + 连中心的路），外面一个普通点 8
static func surround() -> Dictionary:
	var spec: Array = [[1, 2, 400, 300]]
	var links: Array = []
	for i in 6:
		var p := Vector2(400, 300) + Vector2.from_angle(TAU * i / 6.0) * 110.0
		spec.append([i + 2, 1, p.x, p.y])
		links.append([i + 2, (i + 1) % 6 + 2])
		links.append([1, i + 2])
	spec.append([8, 0, 680, 300])
	links.append([2, 8])
	return _make(spec, links)


## 孤点与相近同级：区表只有高危 1-3；高危 8、中危 9 是区外孤点；高危 10 与 1-3 不相连（中间隔普通点 4）但只差 95
static func isolated() -> Dictionary:
	var c := _make([[1, 2, 120, 300], [2, 2, 240, 300], [3, 2, 360, 300], [4, 0, 455, 230], [10, 2, 455, 300],
		[5, 0, 560, 300], [8, 2, 680, 180], [9, 1, 680, 420], [11, 0, 800, 300]],
		[[1, 2], [2, 3], [3, 4], [4, 10], [10, 5], [5, 8], [5, 9], [8, 11], [9, 11]])
	(c["graph"] as MapGraph).zones[1] = {"node_ids": [1, 2, 3], "gate_ids": []}
	return c


## [[名字, {graph, at}]]：手摆四例
static func hand() -> Array:
	return [["长边贴邻", long_adjacent()], ["极近两点", close_pair()], ["包围", surround()], ["孤点与相近同级", isolated()]]


## 自由模式真实地图（照章节的 MapSource 取，不改资产）
static func free_map(s: int) -> MapGraph:
	var src: MapSource = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source
	return src.resolve(s)
