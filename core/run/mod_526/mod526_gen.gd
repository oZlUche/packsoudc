## MOD-526：真实环图生成器的记录版。只在孤点收留与断开分量回接两步前后拍快照，并把这两步里每一次连边尝试记下来
## （起点、目标、返回的经过点、新增的边）。收留之前可以先跑一个「改造」回调造出测试情形（删边、改区、收紧规模上限），
## 改造只动这一张图，不改生成规则本身。
class_name Mod526Gen
extends RingMapGenerator

var perturb: Callable
var phase := ""
## 每次连边尝试：{phase, p, t, path, added}
var attempts: Array = []
var pre: Dictionary = {}
var mid: Dictionary = {}
var post: Dictionary = {}
var nbrs: Dictionary = {}
var max_size := 0
var touched: Dictionary = {}


func _rescue_stranded() -> void:
	if perturb.is_valid():
		touched = perturb.call(self)
	max_size = _rules().max_size
	for id in _graph.node_ids():
		nbrs[id] = Array(_spatial_neighbors(id)).duplicate()
	pre = snap()
	phase = "rescue"
	super._rescue_stranded()
	phase = ""
	mid = snap()


func _reconnect_islands() -> void:
	phase = "reconnect"
	super._reconnect_islands()
	phase = ""
	post = snap()


func _link(p: int, t: int, protect: bool, may_reroute: bool = true) -> Array[int]:
	if phase == "":
		return super._link(p, t, protect, may_reroute)
	var before := edge_keys(_graph)
	var path := super._link(p, t, protect, may_reroute)
	var added: Array = []
	for k in edge_keys(_graph):
		if not before.has(k):
			added.append(k)
	added.sort()
	var row := {"phase": phase, "p": p, "t": t, "path": Array(path).duplicate(), "added": added, "zone_p": _graph.get_node(p).zone, "zone_t": _graph.get_node(t).zone}
	attempts.append(row)
	return path


static func edge_keys(g: MapGraph) -> Dictionary:
	var out := {}
	for e in g.edges:
		if not (e as MapEdge).is_portal():
			out[MapJunctions.edge_key(e.from_id, e.to_id)] = true
	return out


func snap() -> Dictionary:
	var zone := {}
	for id in _graph.node_ids():
		zone[id] = _graph.get_node(id).zone
	var members := {}
	for z in _graph.zones:
		members[int(z)] = (_graph.zones[z]["node_ids"] as Array).duplicate()
	var keys: Array = edge_keys(_graph).keys()
	keys.sort()
	return {"edges": keys, "zone": zone, "members": members, "entries": Array(_graph.entry_ids).duplicate()}


func graph_of() -> MapGraph:
	return _graph


func cfg() -> RingMapConfig:
	return _cfg


func drop_edges_of(id: int, keep: Array = []) -> Array:
	var gone: Array = []
	for e in _graph.edges_of(id).duplicate():
		if keep.has(e.other(id)) or (e as MapEdge).is_portal():
			continue
		gone.append(MapJunctions.edge_key(e.from_id, e.to_id))
		_graph.remove_edge(e)
	return gone


func set_max(n: int) -> void:
	var r: ZoneRules = _rules().duplicate()
	r.max_size = n
	_cfg.zone_rules = r
