## MOD-645 隔离副本：附加点先全部铺好，再统一连边。
## 铺点那一遍与原入口逐行相同（同样跳过占格、同样的编号与内容种子、同样消耗随机数），
## 只把连边挪到第二遍：此时同层后置的附加点已经在格子里，所以声明的先后不再决定有没有这条路。
## 两头互相声明、同一列写两次都只连一条。不改形状、规模、路网或随机序列
class_name Mod645TwoPassGen
extends Mod645ShapeGen


func _init(p_shape: LatticeShape = null) -> void:
	super(p_shape)


func _place_extras(cells_meta: Array) -> void:
	var last := _shape.row_count() - 1
	var next_id := 1
	for id in _graph.node_ids():
		next_id = maxi(next_id, id + 1)
	var placed: Array = []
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
		placed.append([x, n.id])
		if n.type == &"core":
			_graph.goal_ids.append(n.id)
	for p in placed:
		var x: Dictionary = p[0]
		var id: int = p[1]
		var r := int(x["row"])
		for lc in x.get("links", []):
			var c := int(lc)
			if not _cells[r].has(c):
				continue
			var o := int(_cells[r][c])
			if o == id or _linked(o, id):
				continue
			_graph.connect_nodes(o, id, &"lateral")


func _linked(a: int, b: int) -> bool:
	for e in _graph.edges_of(a):
		if e.other(a) == b:
			return true
	return false
