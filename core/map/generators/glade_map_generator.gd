## MAP06-A 林中空地（缠根林海）的生成器。点和路自己铺，定类型、资源点、撤离点沿用 [LatticeMapGenerator] 那一套：
## 把每块空地当作一「层」（`layout.row`），按离入口多远排（0 = 入口，最后 = 首领），所以难度、奖励和侵蚀都从入口往外推。
##
## `layout` = {row 第几块, col 全图唯一的列号（row × 10 + 块里第几个）, slot 块里第几个}；块里的点按 slot 绕成一圈。
## `layout_meta.glades`：每块 {bias 偏向（入口空串）, arm 在哪边路上（0 / 1，入口和首领 −1）, step 那边路上第几块, of 那边路一共几块, points 几个点}
class_name GladeMapGenerator
extends LatticeMapGenerator

const ID := &"glade"
const COL_STRIDE := 10
const ENTRY_BIAS := ""

var _glades: Array[Dictionary] = []


func default_config() -> Resource:
	return GladeMapConfig.sample()


func shape(cfg: Resource) -> LatticeShape:
	var c := cfg as GladeMapConfig
	if c == null:
		build_note = "空地图要的是 GladeMapConfig"
		return null
	if c.glades < 4:
		build_note = "空地至少四块：现在 %d 块" % c.glades
		return null
	if c.points.x > c.points.y or c.points.x < c.glades * GladeMapConfig.POINTS_MIN or c.points.y > c.glades * GladeMapConfig.POINTS_MAX:
		build_note = "%d 块空地放不下 %s 个点（每块 %d～%d 个）" % [c.glades, c.points, GladeMapConfig.POINTS_MIN, GladeMapConfig.POINTS_MAX]
		return null
	if c.biases.is_empty():
		build_note = "没写空地的偏向"
		return null
	var s := LatticeShape.new()
	s.kind = ID
	s.rules = c.rules.duplicate(true) if c.rules != null else LatticeTypeRules.new()
	return s


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	_shape = shape(cfg)
	if _shape == null:
		return null
	var c := cfg as GladeMapConfig
	_rng = rng
	_plan(c)
	_graph = MapGraph.new()
	_graph.layout_kind = ID
	var cells: Array = []
	for r in _glades.size():
		cells.append(range(r * COL_STRIDE, r * COL_STRIDE + int(_glades[r]["points"])))
	_graph.layout_meta = {"rows": _glades.size(), "cols": _glades.size() * COL_STRIDE, "cells": cells, "glades": _glades.duplicate(true)}
	_place()
	_connect()
	_dress(c)
	var typer := LatticeTypeAssigner.new()
	if not typer.assign(_graph, _shape.rules, _rng):
		build_note = "类型分配失败：" + typer.note
		return null
	_assign_materials()
	if not _ensure_sure(c):
		return null
	return _graph


## 排空地：圈上 0 是入口、最远那块是首领，中间两边路；离入口近的排前面，一样近的免费撤离那边先。再分点数和偏向
func _plan(c: GladeMapConfig) -> void:
	var n := c.glades
	@warning_ignore("integer_division")
	var short := n / 2 - 1
	var arms: Array[int] = [short, n - 2 - short]     # 两边各几块；单数时一边多一块
	if _rng.randf() < 0.5:
		arms.reverse()
	# arm 0 = 免费撤离那边
	_glades = [{"bias": ENTRY_BIAS, "arm": -1, "step": 0, "of": 0}]
	for step in maxi(arms[0], arms[1]):
		for arm in 2:
			if step < arms[arm]:
				_glades.append({"bias": "", "arm": arm, "step": step, "of": arms[arm]})
	_glades.append({"bias": "", "arm": -1, "step": 0, "of": 0})
	var left := _rng.randi_range(c.points.x, c.points.y)
	for g in _glades:
		g["points"] = GladeMapConfig.POINTS_MIN
		left -= GladeMapConfig.POINTS_MIN
	while left > 0:
		var g := _glades[_rng.randi_range(0, n - 1)]
		if int(g["points"]) < GladeMapConfig.POINTS_MAX:
			g["points"] = int(g["points"]) + 1
			left -= 1
	# 偏向：每一轮把几种各发一次再洗，所以几种都有；先发中间的空地，首领那块最后（小图中间只有两块，第三种落在首领那块）
	var bag: Array = []
	for r in range(1, n):
		if bag.is_empty():
			bag = MapRng.shuffled(c.bias_ids(), _rng)
		_glades[r]["bias"] = bag.pop_back()


func _place() -> void:
	_cells = []
	var id := 1
	var last := _glades.size() - 1
	for r in _glades.size():
		var table := {}
		for slot in int(_glades[r]["points"]):
			var node := MapNode.new()
			node.id = id
			node.type = &"battle"
			node.tier = r
			node.erosion_band = r
			node.danger = _danger(r)
			node.content_seed = _rng.randi()
			node.layout = {"row": r, "col": r * COL_STRIDE + slot, "slot": slot}
			_graph.add_node(node)
			table[slot] = id
			id += 1
		_cells.append(table)
	# 入口和首领都不站在小路口上：穿过那块空地不必经过它们
	_graph.entry_ids = [int(_cells[0][_quiet_slot(0)])] as Array[int]
	_graph.goal_ids = [int(_cells[last][_quiet_slot(last)])] as Array[int]


## 这块空地的危险：入口 0、首领 2、中间 1
func _danger(r: int) -> int:
	return 0 if r == 0 else (2 if r == _glades.size() - 1 else 1)


## 块里两个小路口：0 号，和对面那个
func _gate(r: int, side: int) -> int:
	@warning_ignore("integer_division")
	return 0 if side == 0 else int(_glades[r]["points"]) / 2


## 不是小路口的点里随机一个
func _quiet_slot(r: int) -> int:
	var pool: Array[int] = []
	for slot in int(_glades[r]["points"]):
		if slot != _gate(r, 0) and slot != _gate(r, 1):
			pool.append(slot)
	return pool[_rng.randi_range(0, pool.size() - 1)]


## 块里绕一圈；块与块按圈连小路，每块两头的小路各用一个口
func _connect() -> void:
	for r in _cells.size():
		var k := _cells[r].size()
		for slot in k:
			_graph.connect_nodes(int(_cells[r][slot]), int(_cells[r][(slot + 1) % k]), &"lateral")
	var ring := ring_of(_glades)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		_graph.connect_nodes(int(_cells[a][_gate(a, 0)]), int(_cells[b][_gate(b, 1)]), &"forward")


## 绕圈一周经过哪几块：入口 → 0 号路由近到远 → 首领 → 1 号路由远到近
static func ring_of(glades: Array) -> Array[int]:
	var out: Array[int] = [0]
	for r in glades.size():
		if int(glades[r]["arm"]) == 0:
			out.append(r)
	out.append(glades.size() - 1)
	for r in range(glades.size() - 1, -1, -1):
		if int(glades[r]["arm"]) == 1:
			out.append(r)
	return out


## 把偏向翻成类型规则和资源段；撤离：免费的在 0 号路第一块（入口隔壁），付费的在 1 号路中段
func _dress(c: GladeMapConfig) -> void:
	var rules := _shape.rules
	rules.col_weights = []
	rules.haven_from_row = 1
	var free_row := -1
	var paid_row := -1
	for r in _glades.size():
		var g := _glades[r]
		if int(g["arm"]) == 0 and int(g["step"]) == 0:
			free_row = r
		@warning_ignore("integer_division")
		if int(g["arm"]) == 1 and int(g["step"]) == int(g["of"]) / 2:
			paid_row = r
		if g["bias"] == ENTRY_BIAS:
			continue
		var b: Dictionary = c.biases[g["bias"]]
		if b.has("weights"):
			rules.col_weights.append({"cols": _graph.layout_meta["cells"][r], "weights": b["weights"]})
		_shape.segments.append({"from": r, "to": r, "produce": b.get("produce", {}), "material_nodes": b.get("material_nodes", {}),
			"exclude_kinds": b.get("exclude_kinds", [])})
	rules.extract_per_row = true
	rules.extract_rows = [free_row, paid_row] as Array[int]
	rules.extract_count = Vector2i(2, 2)


## 偏向要的资源点放齐了没有；偏向说了「至少几个」的类型，不够就从这块能随便换的点（资源点不动）里改。凑不出来 = 这张不要
func _ensure_sure(c: GladeMapConfig) -> bool:
	var free := _shape.rules.free_types()
	for r in _glades.size():
		if _glades[r]["bias"] == ENTRY_BIAS:
			continue
		var kinds: Dictionary = (c.biases[_glades[r]["bias"]] as Dictionary).get("material_nodes", {})
		for kind in kinds:
			var placed := _cells[r].values().filter(func(id: int) -> bool: return _graph.get_node(id).content.get("search_kind", "") == String(kind))
			if placed.size() < int(kinds[kind]):
				build_note = "第 %d 块空地放不下 %d 个 %s" % [r, int(kinds[kind]), kind]
				return false
		var sure: Dictionary = (c.biases[_glades[r]["bias"]] as Dictionary).get("sure", {})
		for t in sure:
			var have := 0
			var spare: Array[int] = []
			for slot in _cells[r]:
				var node := _graph.get_node(int(_cells[r][slot]))
				if node.type == StringName(String(t)):
					have += 1
				elif free.has(String(node.type)) and not node.content.has("search_kind") and not _graph.entry_ids.has(node.id) and not _graph.goal_ids.has(node.id):
					spare.append(node.id)
			var need := maxi(0, int(sure[t]) - have)
			if spare.size() < need:
				build_note = "第 %d 块空地放不下 %d 个 %s" % [r, int(sure[t]), t]
				return false
			for id in MapRng.shuffled(spare, _rng).slice(0, need):
				_graph.get_node(int(id)).type = StringName(String(t))
	return true


#region 校验
func _validate_lattice(graph: MapGraph, v: MapValidation) -> void:
	MapGenerator.validate_common(graph, v)
	if graph == null or graph.node_count() == 0:
		return
	var glades: Array = graph.layout_meta.get("glades", [])
	var trails := {}
	var count := {}
	for id in graph.node_ids():
		var n := graph.get_node(id)
		var r := int(n.layout.get("row", -1))
		if r < 0 or r >= glades.size():
			v.fail(&"row", "节点 %d 在第 %d 块空地，只有 %d 块" % [id, r, glades.size()])
			return
		count[r] = int(count.get(r, 0)) + 1
		if n.tier != r or n.erosion_band != r:
			v.fail(&"bands", "节点 %d 的难度档 %d、侵蚀档 %d 对不上第 %d 块" % [id, n.tier, n.erosion_band, r])
	for r in glades.size():
		if int(count.get(r, 0)) < GladeMapConfig.POINTS_MIN or int(count.get(r, 0)) > GladeMapConfig.POINTS_MAX:
			v.fail(&"glade_size", "第 %d 块空地有 %d 个点" % [r, int(count.get(r, 0))])
		if not _whole(graph, r):
			v.fail(&"glade_whole", "第 %d 块空地里面不相通" % r)
	for e in graph.edges:
		var a := int(graph.get_node(e.from_id).layout["row"])
		var b := int(graph.get_node(e.to_id).layout["row"])
		if a == b:
			continue
		var key := Vector2i(mini(a, b), maxi(a, b))
		if trails.has(key):
			v.fail(&"trail", "第 %d 块和第 %d 块之间不止一条小路" % [key.x, key.y])
		trails[key] = true
	var ring := ring_of(glades)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		if not trails.erase(Vector2i(mini(a, b), maxi(a, b))):
			v.fail(&"trail", "第 %d 块和第 %d 块之间没有小路，圈断了" % [a, b])
	for key: Vector2i in trails:
		v.fail(&"trail", "第 %d 块和第 %d 块不挨着，却有小路" % [key.x, key.y])
	LatticeTypeRules.validate(graph, v)


## 只走这一块里面的点，块里是不是都到得了
static func _whole(graph: MapGraph, r: int) -> bool:
	var inside := {}
	for id in graph.node_ids():
		if int(graph.get_node(id).layout["row"]) == r:
			inside[id] = true
	if inside.is_empty():
		return false
	var from: int = inside.keys()[0]
	return graph.spread({from: 0}, [from] as Array[int], inside).size() == inside.size()
#endregion
