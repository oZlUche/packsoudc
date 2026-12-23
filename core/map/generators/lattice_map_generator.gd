## 格阵形态的生成器基类（第 8 阶段 8-2，报告 078）：沙漏、塔这类**分层格阵**共用的铺点、连边、断边、定类型、校验。
##
## 子类只回答「形状长什么样」（[method shape] 给一个 [LatticeShape]）和默认配置；层与层之间怎么连、
## 怎么保证每个点都到得了、类型怎么填，这里只写一遍。和环形生成器一样：造不出来换种子重试，绝不产出坏图。
##
## 铺法：每层在自己的格子里按填充率挑一些放点（第 0 层、最后一层、只许直上的层全填）；
## 层与层之间凡是列差不超过 forward_reach 的都先连上，同层挨着的连横边，然后按概率断 ——
## 断的时候守住「每个点向上至少一条、向下至少一条」，全图连通与「单向也到得了终点」就都成立。
## tier = 层号（越往上越难），侵蚀分档默认也是层号（可反过来：从终点那头侵蚀）。
@abstract
class_name LatticeMapGenerator
extends MapGenerator

var _shape: LatticeShape = null
var _graph: MapGraph = null
var _rng: RandomNumberGenerator = null
## row -> {col: id}
var _cells: Array[Dictionary] = []


## 由配置算出形状。配置不对返回 null 并在 build_note 里说
@abstract func shape(cfg: Resource) -> LatticeShape


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	_shape = shape(cfg)
	if _shape == null:
		return null
	var why := _shape.problem()
	if why != "":
		build_note = why
		return null
	if _shape.rules == null:
		_shape.rules = LatticeTypeRules.new()
	_rng = rng
	_graph = MapGraph.new()
	_graph.layout_kind = _shape.kind
	var cells_meta: Array = []
	var straight: Array = []
	for r in _shape.row_count():
		cells_meta.append((_shape.rows[r]["cols"] as Array).duplicate())
		if _shape.is_straight(r):
			straight.append(r)
	var goals_meta: Array = []
	for c in _shape.goal_cols():
		goals_meta.append([c, String(_shape.goals[c])])
	for c in _shape.goals_first:     # 两头出生：第 0 层那排终点（同列同类型，已在表里的不重记）
		if not _shape.goals.has(c):
			goals_meta.append([int(c), String(_shape.goals_first[c])])
	_graph.layout_meta = {
		"rows": _shape.row_count(), "cols": _shape.cols, "cells": cells_meta, "straight_rows": straight,
		"orientation": String(_shape.orientation), "goals": goals_meta,
		"forward_reach": _shape.forward_reach, "lateral_span": _shape.lateral_span,
		"one_way": _shape.one_way, "one_way_from_row": _shape.one_way_from_row,
		"erosion_reversed": _shape.erosion_reversed,
		"two_sided": _shape.two_sided, "mirror_tier": _shape.mirror_tier,
	}
	if not _shape.walls.is_empty():
		_graph.layout_meta["walls"] = _shape.walls.duplicate()
	if not _place_nodes():
		return null
	_link()
	_thin()
	_place_extras(cells_meta)
	var typer := LatticeTypeAssigner.new()
	if not typer.assign(_graph, _shape.rules, _rng):
		build_note = "类型分配失败：" + typer.note
		return null
	_assign_materials()
	return _graph


## 283（267 B / C）：每段的点记下产物表；每段再从定了型的普通搜索点（不是固定点）里挑 `material_nodes` 要的个数，写 `content.search_kind`。
## 本段搜索点不够时（283 §四 4 = A），把本段普通战斗点（不是固定点）改成搜索点补足；战斗点也不够，再用别的自由类型（事件 / 随机 / 宝箱）补。
## 有配额 / 覆盖的类型（商店 / 休息 / 精英）、出生点、终点、固定点都不动。随机数另起一条（由主随机数派生、不消耗它），同一种子的图形和其余类型与没有材料节点时一样
func _assign_materials() -> void:
	if _shape.segments.is_empty():
		return
	var krng := RandomNumberGenerator.new()
	krng.seed = hash([_rng.state, "material_kinds"])
	var free := _shape.rules.free_types()
	for seg in _shape.segments:
		var produce: Dictionary = seg.get("produce", {})
		var wants: Dictionary = seg.get("material_nodes", {})
		var seg_cols: Array = seg.get("cols", [])     # MAP05-A：只管这几列（两岸各一段）；空 = 整层
		var no_kinds: Array = seg.get("exclude_kinds", [])     # 这一段的资源点不许搜的种类（冰岸没有木料）
		var pool: Array[int] = []
		var spare: Array[int] = []
		var other: Array[int] = []
		for id in _graph.node_ids():
			var n := _graph.get_node(id)
			var r := int(n.layout.get("row", -1))
			if r < int(seg["from"]) or r > int(seg["to"]):
				continue
			if not seg_cols.is_empty() and not seg_cols.has(int(n.layout.get("col", -1))):
				continue
			if not no_kinds.is_empty():
				n.content[ResourceNodes.EXCLUDE] = no_kinds.duplicate()
			for t in produce:     # 倍率一律存成小数（存档往返）
				n.produce[String(t)] = float(produce[t])
			if n.layout.has("fixed"):
				continue
			if n.type == &"search":
				pool.append(id)
			elif n.type == &"battle":
				spare.append(id)
			elif free.has(String(n.type)):
				other.append(id)
		if wants.is_empty():
			continue
		pool.assign(MapRng.shuffled(pool, krng))
		var keys: Array = wants.keys()
		keys.sort()
		var wanted: Array = []
		for kind in keys:
			for i in int(wants[kind]):
				wanted.append(String(kind))
		wanted = MapRng.shuffled(wanted, krng)
		for id in MapRng.shuffled(spare, krng) + MapRng.shuffled(other, krng):
			if pool.size() >= wanted.size():
				break
			_graph.get_node(int(id)).type = &"search"
			pool.append(int(id))
		for i in mini(wanted.size(), pool.size()):
			_graph.get_node(pool[i]).content["search_kind"] = wanted[i]


#region 铺点
func _place_nodes() -> bool:
	_cells = []
	var last := _shape.row_count() - 1
	var next_id := 1
	var chosen: Array = []
	for r in _shape.row_count():
		var allowed: Array[int] = []
		allowed.assign(_shape.rows[r]["cols"])
		allowed.sort()
		var forced := {}
		# 只许直上的层两头的层得有对着的格子，不然线段接不上
		for rr in [r - 1, r + 1]:
			if _shape.is_straight(rr):
				for c in _shape.rows[rr]["cols"]:
					forced[int(c)] = true
		if r == last:
			for c in _shape.goal_cols():
				forced[c] = true
		for c in _shape.walls:     # 桥一定放点
			if allowed.has(c):
				forced[c] = true
		var picked: Array[int] = []
		# 全填的层：第 0 层、最后一层、直上层，以及直上层两头的层 —— 那两层里不对着线段的点靠横边走到线段口，
		# 所以它们得连成一片（横边也不断，见 _thin）
		if r == 0 or r == last or _shape.is_straight(r) or _shape.is_straight(r - 1) or _shape.is_straight(r + 1):
			picked = allowed.duplicate()
		else:
			var want := clampi(roundi(float(allowed.size()) * float(_shape.rows[r]["fill"])), 1, allowed.size())
			var pool: Array[int] = []
			pool.assign(MapRng.shuffled(allowed, _rng))
			for c in pool:
				if forced.has(c) and not picked.has(c):
					picked.append(c)
			for c in pool:
				if picked.size() >= want:
					break
				if not picked.has(c) and _has_backing(c, chosen[r - 1] if r > 0 else [], r):
					picked.append(c)
			# 下面那层每个点都得有向上的去处：没有的，在够得着的格子里补一个
			if r > 0:
				for c_below in chosen[r - 1]:
					if _within_reach(int(c_below), picked, r):
						continue
					var fix := _nearest_allowed(int(c_below), allowed, picked, r)
					if fix < 0:
						build_note = "第 %d 层的 %d 列向上没路可连" % [r - 1, c_below]
						return false
					picked.append(fix)
			picked.sort()
		chosen.append(picked)
	# 终点那一层与直上层也得给下面留路。直上层：线段口在下面那层得有点（其余的点横着走到线段口）
	for r in range(1, _shape.row_count()):
		if _shape.is_straight(r):
			for c in _shape.rows[r]["cols"]:
				if not (chosen[r - 1] as Array).has(int(c)):
					build_note = "第 %d 层的 %d 列是线段口，下面那层却没点" % [r, c]
					return false
			continue
		for c_below in chosen[r - 1]:
			if not _within_reach(int(c_below), chosen[r], r):
				build_note = "第 %d 层的 %d 列向上没路可连" % [r - 1, c_below]
				return false
	# 建点
	for r in _shape.row_count():
		var table := {}
		for c in chosen[r]:
			var n := MapNode.new()
			n.id = next_id
			next_id += 1
			n.type = &"battle"
			n.tier = _shape.tier_of(r)
			n.erosion_band = (last - r) if _shape.erosion_reversed else r
			n.danger = _shape.danger_of(r)
			n.content_seed = _rng.randi()
			n.layout = {"row": r, "col": int(c)}
			_graph.add_node(n)
			table[int(c)] = n.id
		_cells.append(table)
	# 出生点匀着放在第 0 层；终点是最后一层里形状说的那几格
	var row0: Array = _cells[0].keys()
	row0.sort()
	var k := _shape.entry_count
	if _shape.two_sided:
		k = 0     # 两头出生：各一个，放在不是终点的格子里离正中最近的那格
		for side in [[0, _shape.goals_first], [last, _shape.goals]]:
			var col := _middle_free(_cells[int(side[0])].keys(), side[1] as Dictionary)
			if col < 0:
				build_note = "第 %d 层除了终点没地方放出生点" % int(side[0])
				return false
			_graph.entry_ids.append(int(_cells[int(side[0])][col]))
	for i in k:
		@warning_ignore("integer_division")
		var idx := roundi(float(i) * float(row0.size() - 1) / float(maxi(1, k - 1))) if k > 1 else (row0.size() - 1) / 2
		var id: int = _cells[0][row0[idx]]
		if not _graph.entry_ids.has(id):
			_graph.entry_ids.append(id)
	_graph.goal_ids = [] as Array[int]
	for c in _shape.goal_cols():
		_graph.goal_ids.append(int(_cells[last][c]))
	var first: Array = _shape.goals_first.keys()
	first.sort()
	for c in first:
		if _cells[0].has(int(c)):
			_graph.goal_ids.append(int(_cells[0][int(c)]))
	return true


## 这层里不是终点、离正中最近的那格（并列取小的）；没有 -1
func _middle_free(cols: Array, goal_cols: Dictionary) -> int:
	var mid := float(_shape.cols - 1) * 0.5
	var best := -1
	var sorted := cols.duplicate()
	sorted.sort()
	for c in sorted:
		if goal_cols.has(int(c)):
			continue
		if best < 0 or absf(float(c) - mid) < absf(float(best) - mid):
			best = int(c)
	return best


## 281 §六：格阵之外另加的点（中轴的核心、钟房）。只连 links 那几格（同层），类型钉死（`layout.fixed`，类型分配不动）；
## 格子记进 layout_meta.cells，校验按格子认；核心记成终点
func _place_extras(cells_meta: Array) -> void:
	var last := _shape.row_count() - 1
	var next_id := 1
	for id in _graph.node_ids():
		next_id = maxi(next_id, id + 1)
	for x in _shape.extras:
		var r := int(x["row"])
		var c := int(x["col"])
		if _cells[r].has(c):
			continue
		var n := MapNode.new()
		n.id = next_id
		next_id += 1
		n.type = StringName(String(x["type"]))
		n.tier = _shape.tier_of(r)
		n.erosion_band = (last - r) if _shape.erosion_reversed else r
		n.danger = int(x["danger"]) if x.has("danger") else _shape.danger_of(r)
		n.content_seed = _rng.randi()
		n.layout = {"row": r, "col": c, "axis": true, "fixed": String(x["type"])}
		if String(x.get("event", "")) != "":
			n.content["event"] = String(x["event"])
		_graph.add_node(n)
		_cells[r][c] = n.id
		if not (cells_meta[r] as Array).has(c):
			(cells_meta[r] as Array).append(c)
		for lc in x.get("links", []):
			if _cells[r].has(int(lc)):
				_graph.connect_nodes(int(_cells[r][int(lc)]), n.id, &"lateral")
		if n.type == &"core":
			_graph.goal_ids.append(n.id)


## 第 r 层与它下面那层之间，一条边最多斜几列：直上层两头一律 0，其余按形状的 forward_reach
func _reach_at(r: int) -> int:
	return 0 if _shape.is_straight(r) or _shape.is_straight(r - 1) else _shape.forward_reach


## 这一列在下面那层有没有够得着的点
func _has_backing(c: int, below: Array, r: int) -> bool:
	return r == 0 or _within_reach(c, below, r)


## 第 r 层的 c 列，在相邻那层的 cols 里有没有够得着（列差不超过斜度）的点。向上向下问法一样
func _within_reach(c: int, cols: Array, r: int) -> bool:
	var reach := _reach_at(r)
	for other in cols:
		if absi(int(other) - c) <= reach:
			return true
	return false


func _nearest_allowed(c_below: int, allowed: Array[int], picked: Array[int], r: int) -> int:
	var reach := _reach_at(r)
	var best := -1
	for c in allowed:
		if picked.has(c) or absi(c - c_below) > reach:
			continue
		if best < 0 or absi(c - c_below) < absi(best - c_below):
			best = c
	return best
#endregion


#region 连边与断边
func _link() -> void:
	for r in range(1, _shape.row_count()):
		var reach := _reach_at(r)
		var directed := _shape.one_way and (r - 1) >= _shape.one_way_from_row
		for cb in _cells[r - 1]:
			for ca in _cells[r]:
				if absi(int(ca) - int(cb)) <= reach:
					var e := _graph.connect_nodes(int(_cells[r - 1][cb]), int(_cells[r][ca]), &"forward")
					if e != null:
						e.directed = directed
	for r in _shape.row_count():
		if not _shape.allows_lateral(r):
			continue
		var cols: Array = _cells[r].keys()
		cols.sort()
		for i in range(1, cols.size()):
			if int(cols[i]) - int(cols[i - 1]) - 1 <= _shape.lateral_span and not _over_wall(int(cols[i - 1]), int(cols[i])):
				_graph.connect_nodes(int(_cells[r][cols[i - 1]]), int(_cells[r][cols[i]]), &"lateral")


## 按概率断边，守住：每个点向上至少一条（最后一层除外）、向下至少一条（第 0 层除外）；
## 第 0 层与最后一层的横边不断（出生点之间、终点那层得连成一片）
func _thin() -> void:
	var last := _shape.row_count() - 1
	for raw in MapRng.shuffled(_graph.edges, _rng):
		var e := raw as MapEdge
		var ra := int(_graph.get_node(e.from_id).layout["row"])
		var rb := int(_graph.get_node(e.to_id).layout["row"])
		if ra == rb:
			var keep := ra == 0 or ra == last or _shape.is_straight(ra - 1) or _shape.is_straight(ra + 1) \
					or _on_wall(e.from_id) or _on_wall(e.to_id)
			if keep or _rng.randf() >= _shape.lateral_break_chance:
				continue
			_graph.remove_edge(e)
			continue
		if _rng.randf() >= _shape.forward_break_chance:
			continue
		var lower := e.from_id if ra < rb else e.to_id
		var upper := e.to_id if ra < rb else e.from_id
		if _count_dir(lower, 1) > 1 and _count_dir(upper, -1) > 1:
			_graph.remove_edge(e)


## MAP05-A：同层 [param a] 到 [param b] 之间（不含两头）有没有墙列
func _over_wall(a: int, b: int) -> bool:
	for w in _shape.walls:
		if w > mini(a, b) and w < maxi(a, b):
			return true
	return false


## 这个点在墙列上（桥）
func _on_wall(id: int) -> bool:
	return _shape.walls.has(int(_graph.get_node(id).layout.get("col", -1)))


## 这个点有几条边通向上（dir = 1）/ 下（dir = -1）一层
func _count_dir(id: int, dir: int) -> int:
	var r := int(_graph.get_node(id).layout["row"])
	var n := 0
	for e in _graph.edges_of(id):
		if int(_graph.get_node(e.other(id)).layout["row"]) == r + dir:
			n += 1
	return n


#endregion


#region 校验
## 格阵自己的规矩（规则从图上读，手改的图也能问）：边只连相邻层或同层邻格、直上层不横连、tier = 层号、
## 单向的图每个点都到得了终点；类型规则见 [LatticeTypeRules.validate]。
## 传送点先摘下来，它不是路（[method MapGenerator.run_without_portals]）
func validate(graph: MapGraph, v: MapValidation) -> void:
	run_without_portals(graph, func() -> void: _validate_lattice(graph, v))


func _validate_lattice(graph: MapGraph, v: MapValidation) -> void:
	super.validate(graph, v)
	if graph == null or graph.node_count() == 0:
		return
	var rows := int(graph.layout_meta.get("rows", 0))
	var reach := int(graph.layout_meta.get("forward_reach", 1))
	var span := int(graph.layout_meta.get("lateral_span", 1))
	var straight: Array = graph.layout_meta.get("straight_rows", [])
	var cells: Array = graph.layout_meta.get("cells", [])
	var reversed := bool(graph.layout_meta.get("erosion_reversed", false))
	var one_way := bool(graph.layout_meta.get("one_way", false))
	var from_row := int(graph.layout_meta.get("one_way_from_row", 0))
	var mirror := bool(graph.layout_meta.get("mirror_tier", false))
	var walls: Array = graph.layout_meta.get("walls", [])
	var taken := {}
	for id in graph.node_ids():
		var n := graph.get_node(id)
		var r := int(n.layout.get("row", -1))
		var c := int(n.layout.get("col", -1))
		if r < 0 or r >= rows:
			v.fail(&"row", "节点 %d 的层号 %d 不在 0～%d" % [id, r, rows - 1])
			continue
		if r < cells.size() and not (cells[r] as Array).has(c):
			v.fail(&"cell", "节点 %d 在第 %d 层的 %d 列，那里不是格子" % [id, r, c])
		var key := "%d:%d" % [r, c]
		if taken.has(key):
			v.fail(&"cell", "第 %d 层 %d 列上有两个点" % [r, c])
		taken[key] = true
		var want_tier := mini(r, rows - 1 - r) if mirror else r
		if n.tier != want_tier:
			v.fail(&"bands", "节点 %d 的 tier %d 不对（第 %d 层该是 %d）" % [id, n.tier, r, want_tier])
		if n.erosion_band != ((rows - 1 - r) if reversed else r):
			v.fail(&"bands", "节点 %d 的侵蚀分档对不上层号" % id)
	for e in graph.edges:
		var a := graph.get_node(e.from_id)
		var b := graph.get_node(e.to_id)
		var ra := int(a.layout.get("row", -1))
		var rb := int(b.layout.get("row", -1))
		var dc := absi(int(a.layout.get("col", 0)) - int(b.layout.get("col", 0)))
		var axis := bool(a.layout.get("axis", false)) or bool(b.layout.get("axis", false))     # 281：中轴另加的点挂在线段上
		if ra == rb:
			if straight.has(ra) and not axis:
				v.fail(&"straight", "第 %d 层只许直上直下，%d ↔ %d 却横着连了" % [ra, e.from_id, e.to_id])
			elif dc - 1 > span:
				v.fail(&"edge_length", "%d ↔ %d 同层隔了 %d 列，最多隔 %d 个空格" % [e.from_id, e.to_id, dc, span])
			for w in walls:
				var ca := int(a.layout.get("col", 0))
				var cb := int(b.layout.get("col", 0))
				if int(w) > mini(ca, cb) and int(w) < maxi(ca, cb):
					v.fail(&"wall", "%d ↔ %d 同层跨过了第 %d 列（河）" % [e.from_id, e.to_id, int(w)])
			if one_way and e.directed:
				v.fail(&"one_way", "同层的路 %d ↔ %d 不该是单向的" % [e.from_id, e.to_id])
		elif absi(ra - rb) != 1:
			v.fail(&"edge_length", "%d ↔ %d 跨了 %d 层，只能连相邻层" % [e.from_id, e.to_id, absi(ra - rb)])
		else:
			var lim := 0 if straight.has(ra) or straight.has(rb) else reach
			if dc > lim:
				v.fail(&"edge_length", "%d ↔ %d 斜了 %d 列，最多 %d" % [e.from_id, e.to_id, dc, lim])
			var lower_row := mini(ra, rb)
			var should := one_way and lower_row >= from_row
			if e.directed != should:
				v.fail(&"one_way", "%d ↔ %d 的方向和「不回头」设置对不上" % [e.from_id, e.to_id])
			elif e.directed and int(graph.get_node(e.from_id).layout["row"]) > int(graph.get_node(e.to_id).layout["row"]):
				v.fail(&"one_way", "%d → %d 是向下的单向路，不回头只许向上" % [e.from_id, e.to_id])
	# 单向的图：每个点都得走得到终点（回不了头的死胡同就是困死）
	if one_way and not graph.goal_ids.is_empty():
		var can := _reaches_goal(graph)
		var stuck: Array[int] = []
		for id in graph.node_ids():
			if not can.has(id):
				stuck.append(id)
		if not stuck.is_empty():
			v.fail(&"goal_from_all", "%d 个点顺着单向路走不到终点，例如 %s" % [stuck.size(), str(stuck.slice(0, mini(5, stuck.size())))])
	LatticeTypeRules.validate(graph, v)


## 顺着方向能走到终点的点（从终点倒着找）
static func _reaches_goal(graph: MapGraph) -> Dictionary:
	var seen := {}
	var queue: Array[int] = []
	for id in graph.goal_ids:
		if graph.has_node(id):
			seen[id] = true
			queue.append(id)
	var head := 0
	while head < queue.size():
		var id := queue[head]
		head += 1
		for e in graph.edges_of(id):
			var o := e.other(id)
			if e.passable_from(o) and not seen.has(o):
				seen[o] = true
				queue.append(o)
	return seen
#endregion
