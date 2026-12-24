## MAP07-A 甲板图（搁浅船骸）的生成器。点和路自己铺，定类型、撤离点沿用 [LatticeMapGenerator] 那一套：
## 一层甲板 = 一「层」（`layout.row`，0 = 最上面、入口那层，最后 = 首领那层），所以难度、奖励和侵蚀都从上往下推。
##
## `layout` = {row 第几层, col 从左往右第几个, side 在哪一段（−1 左舷、0 船中、1 右舷）, ladder 绳梯（免费的那处撤离点才写）}；
## `layout_meta.points` = 每层几个点。船歪不歪、歪着怎么算在 [ShipModule]，图上只记每个点在哪一段
class_name DeckMapGenerator
extends LatticeMapGenerator

const ID := &"deck"
const PORT := -1
const MIDSHIP := 0
const STARBOARD := 1
const SIDES: Array[int] = [PORT, MIDSHIP, STARBOARD]
## 两处撤离点在第几层
const EXTRACT_ROW := 1

var _points: Array[int] = []


func default_config() -> Resource:
	return DeckMapConfig.sample()


func shape(cfg: Resource) -> LatticeShape:
	var c := cfg as DeckMapConfig
	if c == null:
		build_note = "甲板图要的是 DeckMapConfig"
		return null
	if c.decks < 3:
		build_note = "甲板至少三层：现在 %d 层" % c.decks
		return null
	if c.points.x > c.points.y or c.points.x < c.decks * DeckMapConfig.POINTS_MIN or c.points.y > c.decks * DeckMapConfig.POINTS_MAX:
		build_note = "%d 层甲板放不下 %s 个点（每层 %d～%d 个）" % [c.decks, c.points, DeckMapConfig.POINTS_MIN, DeckMapConfig.POINTS_MAX]
		return null
	if c.stairs.x < 1 or c.stairs.x > c.stairs.y or c.stairs.y > SIDES.size():
		build_note = "上下两层之间的舷梯要 1～%d 处：现在 %s" % [SIDES.size(), c.stairs]
		return null
	var s := LatticeShape.new()
	s.kind = ID
	s.rules = c.rules.duplicate(true) if c.rules != null else LatticeTypeRules.new()
	return s


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	_shape = shape(cfg)
	if _shape == null:
		return null
	var c := cfg as DeckMapConfig
	_rng = rng
	_deal_points(c)
	_graph = MapGraph.new()
	_graph.layout_kind = ID
	_graph.layout_meta = {"rows": _points.size(), "cols": _points.max(), "cells": _points.map(func(k: int) -> Array: return range(k)),
		"points": _points.duplicate(), "stairs": [c.stairs.x, c.stairs.y]}
	_place()
	if not _connect(c):
		return null
	var rules := _shape.rules
	rules.haven_from_row = 1
	rules.haven_per_row = 2 if c.decks == 3 else 1     # 三层的图只有中间那层能放休息和商店
	rules.extract_per_row = true
	rules.extract_rows = [EXTRACT_ROW, EXTRACT_ROW] as Array[int]     # 同一层放两个：两头各一个
	rules.extract_cols = {EXTRACT_ROW: [0, _points[EXTRACT_ROW] - 1]}
	rules.extract_count = Vector2i(2, 2)
	var typer := LatticeTypeAssigner.new()
	if not typer.assign(_graph, rules, _rng):
		build_note = "类型分配失败：" + typer.note
		return null
	_graph.get_node(int(_cells[EXTRACT_ROW][0])).layout["ladder"] = true
	return _graph


## 每层先给最少的，剩下的随机往上加
func _deal_points(c: DeckMapConfig) -> void:
	_points = []
	for r in c.decks:
		_points.append(DeckMapConfig.POINTS_MIN)
	var left := _rng.randi_range(c.points.x, c.points.y) - c.decks * DeckMapConfig.POINTS_MIN
	while left > 0:
		var r := _rng.randi_range(0, c.decks - 1)
		if _points[r] < DeckMapConfig.POINTS_MAX:
			_points[r] += 1
			left -= 1


## 一层 [param k] 个点里第 [param col] 个在哪一段：两头各三分之一（四舍五入），中间的是船中
static func side_of(col: int, k: int) -> int:
	var wing := roundi(k / 3.0)
	return PORT if col < wing else (STARBOARD if col >= k - wing else MIDSHIP)


func _place() -> void:
	_cells = []
	var id := 1
	var last := _points.size() - 1
	for r in _points.size():
		var table := {}
		for col in _points[r]:
			var node := MapNode.new()
			node.id = id
			node.type = &"battle"
			node.tier = r
			node.erosion_band = r
			node.danger = 0 if r == 0 else (2 if r == last else 1)
			node.content_seed = _rng.randi()
			node.layout = {"row": r, "col": col, "side": side_of(col, _points[r])}
			_graph.add_node(node)
			table[col] = id
			id += 1
		_cells.append(table)
	var mids := _on_side(0, MIDSHIP)
	_graph.entry_ids = [int(_cells[0][mids[_rng.randi_range(0, mids.size() - 1)]])] as Array[int]
	# 首领在最底层的一头：不必打过它才走得通那一层
	_graph.goal_ids = [int(_cells[last][0 if _rng.randf() < 0.5 else _points[last] - 1])] as Array[int]


## 第 [param r] 层这一段里有哪几个（从左往右第几个）
func _on_side(r: int, side: int) -> Array[int]:
	var out: Array[int] = []
	for col in _points[r]:
		if side_of(col, _points[r]) == side:
			out.append(col)
	return out


## 同层挨着的相通；上下两层每处舷梯连同一段里的两个点。入口和首领不当梯口，一个点尽量只接一头的梯子
func _connect(c: DeckMapConfig) -> bool:
	for r in _points.size():
		for col in range(1, _points[r]):
			_graph.connect_nodes(int(_cells[r][col - 1]), int(_cells[r][col]), &"lateral")
	var landed: Array[int] = []     # 上面那层下来时落在哪几个
	for r in _points.size() - 1:
		var pairs := {}
		for side in SIDES:
			var from := _gates(r, side, landed)
			var to := _gates(r + 1, side, [])
			if not from.is_empty() and not to.is_empty():
				pairs[side] = [from[_rng.randi_range(0, from.size() - 1)], to[_rng.randi_range(0, to.size() - 1)]]
		if pairs.size() < c.stairs.x:
			build_note = "第 %d、%d 层之间只放得下 %d 处舷梯" % [r, r + 1, pairs.size()]
			return false
		landed = []
		for side in MapRng.shuffled(pairs.keys(), _rng).slice(0, _rng.randi_range(c.stairs.x, mini(c.stairs.y, pairs.size()))):
			_graph.connect_nodes(int(_cells[r][pairs[side][0]]), int(_cells[r + 1][pairs[side][1]]), &"forward")
			landed.append(int(pairs[side][1]))
	return true


func _gates(r: int, side: int, used: Array[int]) -> Array[int]:
	var all := _on_side(r, side).filter(func(col: int) -> bool:
		return not _graph.entry_ids.has(int(_cells[r][col])) and not _graph.goal_ids.has(int(_cells[r][col])))
	var free := all.filter(func(col: int) -> bool: return not used.has(col))
	return free if not free.is_empty() else all


#region 校验
func _validate_lattice(graph: MapGraph, v: MapValidation) -> void:
	MapGenerator.validate_common(graph, v)
	if graph == null or graph.node_count() == 0:
		return
	var points: Array = graph.layout_meta.get("points", [])
	var seen := {}
	for id in graph.node_ids():
		var n := graph.get_node(id)
		var r := int(n.layout.get("row", -1))
		var col := int(n.layout.get("col", -1))
		if r < 0 or r >= points.size() or col < 0 or col >= int(points[r]):
			v.fail(&"row", "节点 %d 不在甲板上（第 %d 层第 %d 个）" % [id, r, col])
			return
		seen[Vector2i(col, r)] = id
		if n.tier != r or n.erosion_band != r:
			v.fail(&"bands", "节点 %d 的难度档 %d、侵蚀档 %d 对不上第 %d 层" % [id, n.tier, n.erosion_band, r])
		if int(n.layout.get("side", 9)) != side_of(col, int(points[r])):
			v.fail(&"side", "节点 %d 记的哪一舷不对" % id)
	var stairs := {}
	for e in graph.edges:
		var a := graph.get_node(e.from_id).layout
		var b := graph.get_node(e.to_id).layout
		var down := absi(int(a["row"]) - int(b["row"]))
		if down == 0:
			if absi(int(a["col"]) - int(b["col"])) != 1:
				v.fail(&"deck", "%d 和 %d 不挨着，却有路" % [e.from_id, e.to_id])
		elif down > 1 or a["side"] != b["side"]:
			v.fail(&"stairs", "%d 和 %d 之间的舷梯跨了层或跨了舷" % [e.from_id, e.to_id])
		else:
			var up := mini(int(a["row"]), int(b["row"]))
			stairs[up] = int(stairs.get(up, 0)) + 1
	var lim: Array = graph.layout_meta.get("stairs", [2, 3])
	for r in points.size():
		if r < points.size() - 1 and (int(stairs.get(r, 0)) < int(lim[0]) or int(stairs.get(r, 0)) > int(lim[1])):
			v.fail(&"stairs", "第 %d、%d 层之间有 %d 处舷梯" % [r, r + 1, int(stairs.get(r, 0))])
		for col in range(1, int(points[r])):
			if graph.edge_between(int(seen.get(Vector2i(col - 1, r), -1)), int(seen.get(Vector2i(col, r), -1))) == null:
				v.fail(&"deck", "第 %d 层在第 %d 个那里断开了" % [r, col])
	LatticeTypeRules.validate(graph, v)
#endregion
