## MOD-502：地图节点读写往返。宿主路线：MapNode.to_dict / MapGraph.to_dict → JSON.stringify / parse_string → MapNode.from_dict / MapGraph.from_dict（内含 MapGraph.normalize）。
## 独立账按自己的规则列预期：JSON 只留数（整数读回成浮点）、字典键变字符串；宿主再把「绝对值小于 9e15 的整值浮点」归成整数，产物值一律转浮点。
## 每处差异分「JSON 本身」与「宿主转换」两类：JSON 单独往返已经不同的算 JSON，JSON 往返后仍相同而宿主读回后不同的算宿主。不写正式存档。
class_name Mod502Probe
extends RefCounted

## 整值浮点归整的上界（独立写一份，不读宿主）
const LIMIT := 9.0e15


## 仅 JSON 往返
static func json_trip(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))


## 宿主一轮：节点 → 字典 → JSON → 节点 → 字典
static func node_trip(d: Dictionary) -> Dictionary:
	return MapNode.from_dict(json_trip(d)).to_dict()


## 宿主一轮：整图
static func graph_trip(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(json_trip(g.to_dict()))


## 独立账：一个值经 JSON 再经宿主归整后应是什么
static func expect(v: Variant) -> Variant:
	if v is int:
		return _whole(float(v))
	if v is float:
		return _whole(v)
	if v is Dictionary:
		var out := {}
		for k in v:
			out[str(k)] = expect(v[k])
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return expect(x))
	if v is StringName:
		return String(v)
	return v


static func _whole(f: float) -> Variant:
	if absf(f) < LIMIT and floor(f) == f:
		return int(f)
	return f


## 两值逐层比较，列出差异：{path, before, after, t_before, t_after, by}；by = json / host
static func diff(before: Variant, after: Variant, path := "") -> Array:
	var out: Array = []
	if before is Dictionary and after is Dictionary:
		var keys: Array = (before as Dictionary).keys()
		for k in (after as Dictionary).keys():
			if not keys.has(k) and not keys.any(func(x: Variant) -> bool: return str(x) == str(k)):
				keys.append(k)
		for k in keys:
			var bk: Variant = k
			var ak: Variant = _key_in(after, k)
			var p := "%s.%s" % [path, str(k)]
			if not (before as Dictionary).has(bk):
				out.append({"path": p, "before": "<none>", "after": after[ak], "by": "host"})
			elif ak == null:
				out.append({"path": p, "before": before[bk], "after": "<none>", "by": "host"})
			else:
				if typeof(ak) != typeof(bk):
					out.append({"path": p + "<key>", "t_before": type_string(typeof(bk)), "t_after": type_string(typeof(ak)), "by": "json"})
				out.append_array(diff(before[bk], after[ak], p))
		return out
	if before is Array and after is Array and (before as Array).size() == (after as Array).size():
		for i in (before as Array).size():
			out.append_array(diff(before[i], after[i], "%s[%d]" % [path, i]))
		return out
	if typeof(before) == typeof(after) and before == after:
		return out
	# 数值：JSON 单独往返已丢值算 JSON；值没丢只是类型变了（或别的转换）算宿主
	var j: Variant = json_trip([before])[0]
	var by := "host"
	if (before is int or before is float) and (j is int or j is float):
		if float(j) != float(before) or (before is int and int(j) != before):
			by = "json"
	elif not (typeof(j) == typeof(before) and j == before):
		by = "json"
	out.append({"path": path, "before": before, "after": after, "t_before": type_string(typeof(before)), "t_after": type_string(typeof(after)), "by": by})
	return out


static func _key_in(d: Dictionary, k: Variant) -> Variant:
	if d.has(k):
		return k
	for x in d:
		if str(x) == str(k):
			return x
	return null


## 一张真实环图：每个点的差异条数（宿主第一轮）与第二轮是否与第一轮一致
static func real_graph(seed_: int) -> Dictionary:
	var g: MapGraph = RingMapGenerator.new().generate(RingMapConfig.sample(5), seed_)
	var g1 := graph_trip(g)
	var g2 := graph_trip(g1)
	var diffs: Array = []
	var produce_nodes := 0
	for id in g.node_ids():
		var a := g.get_node(id).to_dict()
		diffs.append_array(diff(a, g1.get_node(id).to_dict(), "n%d" % id))
		if not g.get_node(id).produce.is_empty():
			produce_nodes += 1
	return {"nodes": g.node_ids().size(), "edges": g.edges.size(), "diffs": diffs, "produce_nodes": produce_nodes,
		"stable": JSON.stringify(g1.to_dict()) == JSON.stringify(g2.to_dict()), "graph": g, "g1": g1}
