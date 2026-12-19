## MOD-591：手绘小图（直线布局，按 col / row 摆）与自由模式真实地图。只读：章节资产不改。
class_name Mod591Cases
extends RefCounted

const FREE_SEEDS := [7, 11]


static func _node(g: MapGraph, id: int, col: int, row: int, danger: int, type := "battle") -> void:
	var n := MapNode.new()
	n.id = id
	n.type = StringName(type)
	n.danger = danger
	n.layout = {"col": col, "row": row}
	g.add_node(n)


static func _graph() -> MapGraph:
	var g := MapGraph.new()
	g.layout_kind = &"line"
	return g


## 中危与高危贴邻：第 0 行 1-6 号（中中中高高高），上下两行普通点；[param with_zones] 为真时再给一张区表
static func adjacent(with_zones: bool) -> MapGraph:
	var g := _graph()
	var lv := [1, 1, 1, 2, 2, 2]
	for i in 6:
		_node(g, i + 1, i, 1, lv[i])
		_node(g, i + 11, i, 0, 0)
		_node(g, i + 21, i, 2, 0)
	for i in 5:
		g.connect_nodes(i + 1, i + 2)
		g.connect_nodes(i + 11, i + 12)
		g.connect_nodes(i + 21, i + 22)
	for i in 6:
		g.connect_nodes(i + 11, i + 1)
		g.connect_nodes(i + 1, i + 21)
	if with_zones:
		g.zones[1] = {"node_ids": [1, 2, 3], "gate_ids": []}
		g.zones[2] = {"node_ids": [4, 5, 6], "gate_ids": []}
	return g


## 区外孤点：区表只有 1-3 号一片高危；另有一个高危孤点 8 号与一个中危孤点 9 号不在区表里
static func outside() -> MapGraph:
	var g := _graph()
	for i in 3:
		_node(g, i + 1, i, 1, 2)
	_node(g, 4, 3, 1, 0)
	_node(g, 5, 4, 1, 0)
	_node(g, 8, 5, 0, 2)
	_node(g, 9, 5, 2, 1)
	_node(g, 10, 6, 1, 0)
	for e in [[1, 2], [2, 3], [3, 4], [4, 5], [5, 8], [5, 9], [8, 10], [9, 10]]:
		g.connect_nodes(e[0], e[1])
	g.zones[1] = {"node_ids": [1, 2, 3], "gate_ids": []}
	return g


## 无区表、同级不连通：1-2 号与 4-5 号都是高危，中间 3 号普通点隔开；6-7 号高危在下一行、和 4-5 号不相连但挨得近
static func split_same() -> MapGraph:
	var g := _graph()
	var lv := [2, 2, 0, 2, 2]
	for i in 5:
		_node(g, i + 1, i, 0, lv[i])
	_node(g, 6, 3, 1, 2)
	_node(g, 7, 4, 1, 2)
	_node(g, 8, 2, 1, 0)
	for e in [[1, 2], [2, 3], [3, 4], [4, 5], [6, 7], [3, 8], [8, 6]]:
		g.connect_nodes(e[0], e[1])
	return g


## 中危高危叠放：两组各两点、组内路很长（585 像素），两组之间只隔一格 ——
## 点圈半径取组内路长中位数的三成，两边各自只让开对方节点，两片会叠在一起
static func overlap() -> MapGraph:
	var g := _graph()
	_node(g, 1, 0, 1, 1)
	_node(g, 2, 3, 1, 1)
	_node(g, 3, 4, 1, 2)
	_node(g, 4, 7, 1, 2)
	_node(g, 5, 3, 0, 0)
	_node(g, 6, 4, 2, 0)
	for e in [[1, 2], [2, 3], [3, 4], [2, 5], [3, 6]]:
		g.connect_nodes(e[0], e[1])
	return g


## [[名字, 图]]：手绘五例
static func hand() -> Array:
	return [
		["中危高危贴邻（无区表）", adjacent(false)],
		["中危高危贴邻（带区表）", adjacent(true)],
		["区外孤点", outside()],
		["无区表、同级不连通", split_same()],
		["中危高危叠放（长路）", overlap()],
	]


## 自由模式真实地图（照章节的 MapSource 取，不改资产）
static func free_map(s: int) -> MapGraph:
	var src: MapSource = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source
	return src.resolve(s)
