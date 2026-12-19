## MOD-511：路线风格向周边节点传播与权重混合。台架手搭一张环图片段（点都在 1 环、区 0、危险 0），路线成员表与风格自己写，
## 配置只给环模板权重与几种路线风格；宿主读 RingTypeAssigner 的 _nearest_style、_weights_for 与静态 _blend_mix（实例只做 _index_routes，不跑分配）。
## 独立账从路线成员表逐层外扩找最近风格（路线点不再往外走，同层碰到不止一种风格 = 没有），按「环权重一半 + 风格按环总量归一后一半」算混合表，
## 列每种类型的份额与总量。另在真实环图上，把分配后写进 layout 的 near_style 与独立账逐点对照。
class_name Mod511Bench
extends RefCounted

const STEPS := 4

var cfg: Dictionary
var graph: MapGraph = null
var conf: RingMapConfig = null
var asg: RingTypeAssigner = null
## 独立账：路线成员（id → 风格编号表）、边表行
var member: Dictionary = {}
var rows: Array = []


## p_edges：[[a, b], ...]；p_routes：[[风格, [ids]], ...]；p_styles：{风格: mix}；p_ring：环模板权重
static func make(p_nodes: int, p_edges: Array, p_routes: Array, p_styles: Dictionary, p_ring: Dictionary, raw: Variant = {}) -> Mod511Bench:
	var b := Mod511Bench.new()
	b.cfg = Mod511Keys.resolve(raw)
	b.graph = MapGraph.new()
	for i in range(1, p_nodes + 1):
		var n := MapNode.new()
		n.id = i
		n.layout = {"ring": 1}
		b.graph.add_node(n)
	for e in p_edges:
		b.graph.connect_nodes(int(e[0]), int(e[1]))
		b.rows.append([int(e[0]), int(e[1])])
	for r in p_routes:
		var ids: Array = (r[1] as Array).duplicate()
		b.graph.routes.append({"node_ids": ids, "style": String(r[0])})
		for id in ids:
			(b.member.get_or_add(int(id), []) as Array).append(String(r[0]))
	b.conf = RingMapConfig.new()
	b.conf.ring_template = RingSpec.new()
	b.conf.ring_template.type_weights = p_ring.duplicate()
	for sid in p_styles:
		var s := RouteStyle.new()
		s.id = StringName(sid)
		s.mix = (p_styles[sid] as Dictionary).duplicate()
		b.conf.routes.append(s)
	b.asg = RingTypeAssigner.new()
	b.asg._g = b.graph
	b.asg._cfg = b.conf
	b.asg._index_routes()
	return b


## 宿主：最近风格编号（没有 = ""）与权重表
func host(id: int) -> Dictionary:
	var s: RouteStyle = asg._nearest_style(id)
	return {"style": String(s.id) if s != null else "", "weights": asg._weights_for(id)}


## 独立账：逐层外扩；返回 {style, depth, seen_styles}
func own_style(id: int) -> Dictionary:
	if not bool(cfg.on):
		return {}
	var seen := {id: true}
	var layer := [id]
	for d in range(1, STEPS + 1):
		var next := []
		var hit := {}
		for cur in layer:
			for nb in _nbs(cur):
				if seen.has(nb):
					continue
				seen[nb] = true
				if member.has(nb):
					for s in member[nb]:
						hit[s] = true
				else:
					next.append(nb)
		if not hit.is_empty():
			var names: Array = hit.keys()
			names.sort()
			var ok := names.size() == 1 and _defined(String(names[0]))
			return {"style": String(names[0]) if ok else "", "depth": d, "seen_styles": names}
		layer = next
	return {"style": "", "depth": -1, "seen_styles": []}


func _defined(sid: String) -> bool:
	for s in conf.routes:
		if String(s.id) == sid:
			return true
	return false


func _nbs(id: int) -> Array:
	var out := []
	for r in rows:
		if int(r[0]) == id and not out.has(int(r[1])):
			out.append(int(r[1]))
		elif int(r[1]) == id and not out.has(int(r[0])):
			out.append(int(r[0]))
	return out


## 独立账：混合表（ring 一半；mix 按自身总量归一、乘 ring 总量、再一半；mix 总量不正时只留 ring 一半）
static func own_blend(ring: Dictionary, mix: Dictionary) -> Dictionary:
	var rt := 0.0
	for k in ring:
		rt += float(ring[k])
	var mt := 0.0
	for k in mix:
		mt += float(mix[k])
	var out := {}
	for k in ring:
		out[str(k)] = float(ring[k]) / 2.0
	if mt > 0.0:
		for k in mix:
			out[str(k)] = float(out.get(str(k), 0.0)) + float(mix[k]) * rt / mt / 2.0
	return out


## 份额与总量
static func shares(w: Dictionary) -> Dictionary:
	var total := 0.0
	for k in w:
		total += float(w[k])
	var keys: Array = w.keys()
	keys.sort()
	var out := {}
	for k in keys:
		out[k] = snappedf(float(w[k]) / total, 0.0001) if total > 0.0 else 0.0
	return {"total": snappedf(total, 0.0001), "share": out}


## 真实环图：路线外、区 0 的点，分配写下的 near_style 与独立账逐点比
static func real(seed_: int) -> Dictionary:
	var g: MapGraph = RingMapGenerator.new().generate(RingMapConfig.sample(5), seed_)
	var b := Mod511Bench.new()
	b.cfg = Mod511Keys.resolve({})
	b.graph = g
	b.conf = RingMapConfig.sample(5)
	for e in g.edges:
		b.rows.append([e.from_id, e.to_id])
	for r in g.routes:
		for id in (r["node_ids"] as Array):
			(b.member.get_or_add(int(id), []) as Array).append(String(r.get("style", "")))
	var off := 0
	var tagged := 0
	var bad: Array = []
	for id in g.node_ids():
		var n := g.get_node(id)
		if b.member.has(id) or n.zone != 0 or n.type == &"spawn" or g.goal_ids.has(id):
			continue
		off += 1
		var want := String(b.own_style(id).style)
		var got := String(n.layout.get("near_style", ""))
		if got != "":
			tagged += 1
		if got != "" and want != got:
			bad.append([id, got, want])
	# 写了 near_style 的只有走到「按权重抽」那一步的点；先被别的步骤定了类型的点不写，这里只比写了的
	return {"off_route": off, "tagged": tagged, "mismatch": bad, "routes": g.routes.size()}
