## MOD-557：只看图本身，**独立**重建每片区的成员、出入口与危险档（不调区规则的出入口函数），
## 再按同样的几条规矩自己算一份该出的区提示。编辑器每做一个动作，就拿这份去比编辑器写进图里的区表和它给的校验。
## 只读：不改图。
class_name Mod557ZoneMirror
extends RefCounted

const RULES := ["zone_size", "zone_gate", "zone_connected"]


## {区号: {members, gates, road_gates, portal_gates, out_edges {口: 对外路数}, dangers, first_danger, mixed}}
## 出入口 = 区内一头连着区外的点（不管路的方向）；传送边单列。
static func rebuild(g: MapGraph) -> Dictionary:
	var members := {}
	for id in g.node_ids():
		var z := g.get_node(id).zone
		if z != 0:
			if not members.has(z):
				members[z] = []
			(members[z] as Array).append(id)
	var out := {}
	for z in members:
		var ids: Array = members[z]
		var inside := {}
		for id in ids:
			inside[int(id)] = true
		var road := {}
		var portal := {}
		var per := {}
		for e in g.edges:
			var a_in := inside.has(e.from_id)
			if a_in == inside.has(e.to_id):
				continue
			var gate: int = e.from_id if a_in else e.to_id
			if e.is_portal():
				portal[gate] = true
			else:
				road[gate] = true
			per[gate] = int(per.get(gate, 0)) + 1
		var all := {}
		all.merge(road)
		all.merge(portal)
		var dangers: Array = []
		for id in ids:
			dangers.append(g.get_node(int(id)).danger)
		var lo := 99
		var hi := -1
		for d in dangers:
			lo = mini(lo, int(d))
			hi = maxi(hi, int(d))
		out[z] = {"members": ids, "gates": _sorted(all.keys()), "road_gates": _sorted(road.keys()),
			"portal_gates": _sorted(portal.keys()), "out_edges": per, "dangers": dangers,
			"first_danger": int(dangers[0]), "mixed": lo != hi}
	return out


## 自己按区规矩算该出的区提示，键 "规则:区号"。只认第一个成员（编号最小）的危险档 —— 照编辑器的成员顺序；
## 出入口只数普通路（形态校验先把传送摘掉再查）。
## by_max = 改按成员里最高的危险判档（对照：看照现状有哪些提示被静音了）
static func own_zone_rules(g: MapGraph, mirror: Dictionary, by_max := false) -> Array:
	var rules := ZoneRules.from_graph(g)
	var keys: Array = []
	for z in _sorted(mirror.keys()):
		var info: Dictionary = mirror[z]
		var ids: Array = info.members
		var top := int(info.first_danger)
		if by_max:
			for d in (info.dangers as Array):
				top = maxi(top, int(d))
		if top < 2:
			continue
		if ids.size() < rules.min_size or ids.size() > rules.max_size:
			keys.append("zone_size:%d" % int(z))
		var n := (info.road_gates as Array).size()
		if n < 1 or n > rules.max_gates_for(ids.size()):
			keys.append("zone_gate:%d" % int(z))
		if not _roads_connect(g, ids):
			keys.append("zone_connected:%d" % int(z))
	keys.sort()
	return keys


## 区内只走普通路（两个方向都算）能不能连成一片
static func _roads_connect(g: MapGraph, ids: Array) -> bool:
	if ids.size() <= 1:
		return true
	var inside := {}
	for id in ids:
		inside[int(id)] = true
	var seen := {int(ids[0]): true}
	var queue: Array = [int(ids[0])]
	var head := 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		for e in g.edges:
			if e.is_portal():
				continue
			var nb := -1
			if e.from_id == at:
				nb = e.to_id
			elif e.to_id == at:
				nb = e.from_id
			if nb >= 0 and inside.has(nb) and not seen.has(nb):
				seen[nb] = true
				queue.append(nb)
	return seen.size() == ids.size()


## 编辑器写进图里的区表，整理成 {区号: {members, gates}}
static func stored(g: MapGraph) -> Dictionary:
	var out := {}
	for z in g.zones:
		var info: Dictionary = g.zones[z]
		out[int(z)] = {"members": _sorted(info.get("node_ids", [])), "gates": _sorted(info.get("gate_ids", []))}
	return out


## 编辑器校验里区规矩的那三条提示（区里的类型够不够另有规则，不在这里比），键 "规则:区号"
static func editor_zone_rules(result: Dictionary) -> Array:
	var keys: Array = []
	for f in all_failures(result):
		var rule := String(f["rule"])
		if not RULES.has(rule):
			continue
		keys.append("%s:%d" % [rule, zone_in(String(f["message"]))])
	keys.sort()
	return keys


## 校验结果里的全部提示（拦着的 + 只提醒的），每条 {rule, message, blocking}
static func all_failures(result: Dictionary) -> Array:
	var out: Array = []
	var blocking: MapValidation = result["blocking"]
	for f in blocking.failures:
		out.append({"rule": f["rule"], "message": f["message"], "blocking": true})
	for f in (result["advisory"] as Array):
		out.append({"rule": f["rule"], "message": f["message"], "blocking": false})
	return out


## 提示文字里「高危区 N」的 N；没有返回 -1
static func zone_in(message: String) -> int:
	var at := message.find("高危区 ")
	if at < 0:
		return -1
	var digits := ""
	for c in message.substr(at + 4):
		if c >= "0" and c <= "9":
			digits += c
		else:
			break
	return int(digits) if digits != "" else -1


## 能拿来比「撤回后是否回到原样」的整张图：点的区与危险、路（含种类、代价、方向、传送、布局）、区表、路的先后
static func snapshot(g: MapGraph) -> Dictionary:
	var nodes := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		nodes[id] = [n.zone, n.danger, String(n.type)]
	var edges: Array = []
	var order: Array = []
	for e in g.edges:
		var a := mini(e.from_id, e.to_id)
		var b := maxi(e.from_id, e.to_id)
		edges.append("%d-%d|%s|%d|%s|%s|%s" % [a, b, String(e.kind), e.action_cost, str(e.directed),
			str(e.is_portal()), JSON.stringify(e.layout, "", true)])
		order.append("%d-%d" % [a, b])
	edges.sort()
	return {"nodes": nodes, "edges": edges, "order": order, "zones": stored(g)}


## 两份快照差在哪：{nodes: [...], edges_gone: [...], edges_new: [...], order: bool, zones: [...]}
static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var nodes: Array = []
	for id in a.nodes:
		if not b.nodes.has(id):
			nodes.append("%d 没了" % int(id))
		elif str(a.nodes[id]) != str(b.nodes[id]):
			nodes.append("%d %s → %s" % [int(id), str(a.nodes[id]), str(b.nodes[id])])
	for id in b.nodes:
		if not a.nodes.has(id):
			nodes.append("%d 新增" % int(id))
	var gone: Array = []
	var fresh: Array = []
	for s in a.edges:
		if not (b.edges as Array).has(s):
			gone.append(s)
	for s in b.edges:
		if not (a.edges as Array).has(s):
			fresh.append(s)
	var zones: Array = []
	for z in a.zones:
		if not b.zones.has(z):
			zones.append("区 %d 没了" % int(z))
		elif str(a.zones[z]) != str(b.zones[z]):
			zones.append("区 %d %s → %s" % [int(z), str(a.zones[z]), str(b.zones[z])])
	for z in b.zones:
		if not a.zones.has(z):
			zones.append("区 %d 新增" % int(z))
	var order_changed: bool = str(a.order) != str(b.order) and gone.is_empty() and fresh.is_empty()
	return {"nodes": nodes, "edges_gone": gone, "edges_new": fresh, "order": order_changed, "zones": zones}


static func diff_empty(d: Dictionary) -> bool:
	return (d.nodes as Array).is_empty() and (d.edges_gone as Array).is_empty() \
		and (d.edges_new as Array).is_empty() and not bool(d.order) and (d.zones as Array).is_empty()


static func _sorted(raw: Array) -> Array:
	var out: Array = []
	for v in raw:
		out.append(int(v))
	out.sort()
	return out
