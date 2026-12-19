## MOD-540 高危区岔出和作废后遗留的保护边：从 _spawn_zone 调用前的整图、路线、可岔标记、各路线已岔片数、尽头与受保护点，
## 自己列岔出候选（路线额度、锚点条件、首点空且还有第二步），用记下的随机状态自己洗牌，与原方法实际逐个试连的锚点、首点和结果逐次比；
## 从 _finalize_zones 调用前的各片成员与区号自己走吸收锚点、作废与登记，比片数、成员、缺额和跳过数；
## 再从作废区遗留的保护标记（只认标记，边照留）看它们挨着哪片区、实际有没有被隔离留成口，并与「同种子、只在副本里摘掉这些标记」的生成逐段比。
## 只读，不改宿主，也不改原图。
class_name Mod540Zone
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["", "small", "medium", "large"]


#region 独立复算
static func ring_maps(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		var r := ring_of(g, id)
		if r > 0:
			(out.get_or_add(r, {}) as Dictionary)[int(g.get_node(id).layout.get("order", 0))] = id
	return out


static func ring_of(g: MapGraph, id: int) -> int:
	return int(g.get_node(id).layout.get("ring", 0))


static func slots_of(g: MapGraph, r: int) -> int:
	var table: Dictionary = g.layout_meta.get("ring_slots", {})
	return maxi(1, int(table.get(r, table.get(str(r), 1))))


static func my_offset(g: MapGraph, a: int, b: int) -> float:
	var ra := ring_of(g, a)
	var rb := ring_of(g, b)
	if ra == 0 or rb == 0:
		return 0.0
	var oa := int(g.get_node(a).layout["order"])
	var ob := int(g.get_node(b).layout["order"])
	if ra == rb:
		var s := slots_of(g, ra)
		var d := absi(oa - ob) % s
		return float(mini(d, s - d))
	var outer_o := oa if ra > rb else ob
	var inner_o := ob if ra > rb else oa
	var s_out := float(slots_of(g, maxi(ra, rb)))
	var s_in := float(slots_of(g, mini(ra, rb)))
	var diff := fposmod(float(inner_o) / s_in * s_out - float(outer_o), s_out)
	return minf(diff, s_out - diff)


static func my_within(g: MapGraph, a: int, b: int, c: Dictionary) -> bool:
	var ra := ring_of(g, a)
	var rb := ring_of(g, b)
	if absi(ra - rb) > int(c["ring_off"]):
		return false
	if ra == rb:
		return my_offset(g, a, b) <= float(int(c["span"]) + 1)
	return my_offset(g, a, b) <= float(int(c["slot_off"])) + 0.5


## 同环朝一个方向找下一个有点的槽位，最多跨空槽上限 + 1 格
static func my_next(g: MapGraph, maps: Dictionary, r: int, slot: int, dir: int, c: Dictionary) -> int:
	var slots := slots_of(g, r)
	var m: Dictionary = maps.get(r, {})
	for k in range(1, mini(slots - 1, int(c["span"]) + 1) + 1):
		var s := posmod(slot + dir * k, slots)
		if m.has(s):
			return int(m[s])
	return -1


## 挨着的点：同环两侧，再加内外两环够得着的（按偏移、编号）
static func my_neighbors(g: MapGraph, maps: Dictionary, id: int, c: Dictionary) -> Array:
	var out: Array = []
	var r := ring_of(g, id)
	if r <= 0:
		return out
	var slot := int(g.get_node(id).layout["order"])
	for d in [-1, 1]:
		var n := my_next(g, maps, r, slot, d, c)
		if n >= 0 and not out.has(n):
			out.append(n)
	for rr in [r - 1, r + 1]:
		if rr < 1 or rr > int(c["count"]):
			continue
		var near: Array = []
		var m: Dictionary = maps.get(rr, {})
		for o in m:
			if my_within(g, id, int(m[o]), c):
				near.append(int(m[o]))
		near.sort_custom(func(x: int, y: int) -> bool:
			var dx := my_offset(g, id, x)
			var dy := my_offset(g, id, y)
			return dx < dy or (dx == dy and x < y))
		out.append_array(near)
	return out


static func my_free(g: MapGraph, id: int, prot: Dictionary) -> bool:
	if id == 0 or prot.has(id) or g.entry_ids.has(id):
		return false
	return g.get_node(id).zone == 0


## 岔出候选：[锚点, 首点, 路线]，和原方法同样的列举次序；另记被排除的原因
static func my_options(b: Dictionary) -> Dictionary:
	var g := MapGraph.from_dict(b["graph"])
	var c: Dictionary = b["cfg"]
	var maps := ring_maps(g)
	var prot := {}
	for id in b["prot_nodes"]:
		prot[int(id)] = true
	var ends := {}
	for id in b["ends"]:
		ends[int(id)] = true
	var r := int(b["r"])
	var opts: Array = []
	var why := {}
	for i in (b["paths"] as Array).size():
		if not bool(b["spawns"][i]):
			why["路线禁生"] = int(why.get("路线禁生", 0)) + 1
			continue
		if int(b["on_route"].get(i, 0)) >= int(b["per_route"]):
			why["路线额度已满"] = int(why.get("路线额度已满", 0)) + 1
			continue
		for anchor: int in b["paths"][i]:
			if anchor == 0 or ring_of(g, anchor) != r:
				continue
			var w := ""
			if g.entry_ids.has(anchor):
				w = "锚点是出生点"
			elif g.get_node(anchor).zone != 0:
				w = "锚点已入区"
			elif ends.has(anchor):
				w = "锚点是路线尽头"
			if w != "":
				why[w] = int(why.get(w, 0)) + 1
				continue
			for first: int in my_neighbors(g, maps, anchor, c):
				if not my_free(g, first, prot):
					continue
				var ok := false
				for second: int in my_neighbors(g, maps, first, c):
					if second != anchor and my_free(g, second, prot):
						ok = true
						break
				if ok:
					opts.append([anchor, first, i])
				else:
					why["首点没有第二步"] = int(why.get("首点没有第二步", 0)) + 1
	return {"options": opts, "why": why}


static func my_shuffle(n: int, rs: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(rs["seed"])
	rng.state = int(rs["state"])
	var out: Array = []
	for i in n:
		out.append(i)
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


## 一次岔出：候选、洗牌后的试连次序，与实际逐次试连比
static func replay_spawn(rec: Dictionary) -> Dictionary:
	var b: Dictionary = rec["before"]
	var mo := my_options(b)
	var opts: Array = mo["options"]
	var order := my_shuffle(opts.size(), b["rng"]) if not opts.is_empty() else []
	var links: Array = rec["links"]
	var bad: Array = []
	var failed := 0
	for k in links.size():
		var l: Dictionary = links[k]
		if k >= order.size():
			bad.append("多试了一次：%d-%d" % [int(l["p"]), int(l["t"])])
			break
		var o: Array = opts[int(order[k])]
		if int(l["p"]) != int(o[0]) or int(l["t"]) != int(o[1]):
			bad.append("第 %d 次试连不一致：复算 %d-%d，实际 %d-%d" % [k + 1, int(o[0]), int(o[1]), int(l["p"]), int(l["t"])])
			break
		if (l["res"] as Array).is_empty():
			failed += 1
	var made := bool(rec["made"])
	if made:
		var last: Dictionary = links[-1] if not links.is_empty() else {}
		if last.is_empty() or (last["res"] as Array).is_empty() or failed != links.size() - 1:
			bad.append("岔出成功但试连记录不对")
		elif int(rec["head"]["anchor"]) != int(last["p"]) or int(rec["head"]["first"]) != int(last["t"]):
			bad.append("岔出的锚点 / 首点与最后一次试连不一致")
	elif failed != opts.size() or links.size() != opts.size():
		bad.append("没岔出，但没把 %d 个候选试完（试 %d 次）" % [opts.size(), links.size()])
	return {"r": int(b["r"]), "options": opts, "why": mo["why"], "order": order, "tries": links.size(), "failed": failed, "made": made,
		"head": rec["head"], "bad": bad}


## 收尾：按岔出顺序吸收锚点、作废、登记，比片数与成员、缺额、跳过
static func replay_finalize(f: Dictionary) -> Dictionary:
	var b: Dictionary = f["before"]
	var zone := {}
	for k in b["zone"]:
		zone[int(k)] = int(b["zone"][k])
	var entries := {}
	for id in b["entries"]:
		entries[int(id)] = true
	var ends := {}
	for id in b["ends"]:
		ends[int(id)] = true
	var rows: Array = []
	var zones := {}
	var gate_links: Array = []
	var new_links: Array = []
	for h: Dictionary in b["heads"]:
		var mem: Array = (h["members"] as Array).duplicate()
		var anchor := int(h["anchor"])
		var id := int(h["id"])
		var row := {"id": id, "anchor": anchor, "first": int(h["first"]), "grown": mem.size(), "absorbed": false, "out": "", "members": []}
		var blocked := ""
		if mem.size() < int(b["min"]):
			if anchor == 0:
				blocked = "锚点是核心"
			elif entries.has(anchor):
				blocked = "锚点是出生点"
			elif ends.has(anchor):
				blocked = "锚点是路线尽头"
			elif int(zone.get(anchor, 0)) != 0:
				blocked = "锚点已入区"
			else:
				mem.append(anchor)
				zone[anchor] = id
				row["absorbed"] = true
				new_links.append([anchor, int(h["first"])])
		if mem.size() < int(b["min"]):
			for m in mem:
				zone[int(m)] = 0
			row["out"] = "作废（%s）" % (blocked if blocked != "" else "吸收后仍不足")
		else:
			if not bool(row["absorbed"]):
				gate_links.append([anchor, int(h["first"])])
			mem.sort()
			zones[id] = mem
			row["out"] = "吸收锚点才够" if bool(row["absorbed"]) else "登记"
		row["members"] = mem
		rows.append(row)
	var made := zones.size()
	var missing := maxi(0, int(b["range"][0]) - made)
	var skipped := 0 if missing > 0 else maxi(0, int(b["target"]) - made)
	var bad: Array = []
	if str(zones) != str(f["zones"]):
		bad.append("登记的片与成员不一致：复算 %s / 实际 %s" % [str(zones), str(f["zones"])])
	if missing != int(f["missing"]) or skipped != int(f["skipped"]):
		bad.append("缺额 / 跳过不一致：复算 %d / %d，实际 %d / %d" % [missing, skipped, int(f["missing"]), int(f["skipped"])])
	if str(gate_links) != str(f["gate_links"]) or str(new_links) != str(f["new_links"]):
		bad.append("岔出边或吸收边记录不一致")
	return {"rows": rows, "made": made, "missing": missing, "skipped": skipped, "bad": bad}


## 遗留标记各挨着什么：用 _link_zone_trees 之后的图看两端所在区，再看隔离之后是否被留成口
static func effects(t: Dictionary) -> Array:
	var out: Array = []
	if (t["trees_graph"] as Dictionary).is_empty():
		return out
	var g := MapGraph.from_dict(t["trees_graph"])
	var gates: Dictionary = (t["after_iso"] as Dictionary).get("gates", {})
	var iso_edges: Dictionary = (t["after_iso"] as Dictionary).get("edges", {})
	for k: String in t["leftover"]:
		var ab := k.split(":")
		var a := int(ab[0])
		var b := int(ab[1])
		var e := g.edge_between(a, b)
		var za := g.get_node(a).zone
		var zb := g.get_node(b).zone
		var kind := String(e.kind) if e != null else "无边"
		var cls := ""
		var gate := -1
		if e == null:
			cls = "只有标记、没有边"
		elif za != 0 and zb != 0 and za != zb:
			cls = "两区之间"
		elif za != 0 and zb != 0:
			cls = "区内"
		elif za != 0 or zb != 0:
			cls = "存活区边界"
			gate = a if za != 0 else b
		else:
			cls = "区外%s" % ("同环边" if kind == "tangential" else "径向边")
		var row := {"key": k, "kind": kind, "class": cls, "zones": [za, zb], "kept_iso": iso_edges.has(k)}
		if gate >= 0:
			var z := g.get_node(gate).zone
			row["gate"] = gate
			row["is_gate"] = (gates.get(z, []) as Array).has(gate)
		out.append(row)
	return out


static func sorted_keys(d: Dictionary) -> Array:
	var ks: Array = d.keys()
	ks.sort()
	return ks


static func dict_diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var only_a: Array = []
	var only_b: Array = []
	for k in a:
		if not b.has(k):
			only_a.append(k)
	for k in b:
		if not a.has(k):
			only_b.append(k)
	only_a.sort()
	only_b.sort()
	return {"orig": only_a, "copy": only_b}


## 原图那份与摘标记那份同一次尝试逐段比：遗留标记、保护标记、实际边、隔离后的口与边、拆弧之后的边；给出第一段不同
static func compare_try(a: Dictionary, b: Dictionary) -> Dictionary:
	var stages: Array = []
	var marks := dict_diff(list_set(a["marks_after_trees"]), list_set(b["marks_after_trees"]))
	stages.append(["标记", (marks["orig"] as Array) == (a["leftover"] as Array) and (marks["copy"] as Array).is_empty(), marks])
	var e1 := dict_diff(a["edges_after_trees"], b["edges_after_trees"])
	stages.append(["铺树后的边", (e1["orig"] as Array).is_empty() and (e1["copy"] as Array).is_empty(), e1])
	var ga: Dictionary = (a["after_iso"] as Dictionary).get("gates", {})
	var gb: Dictionary = (b["after_iso"] as Dictionary).get("gates", {})
	stages.append(["隔离后的口", str(ga) == str(gb), {"orig": ga, "copy": gb}])
	var e2 := dict_diff((a["after_iso"] as Dictionary).get("edges", {}), (b["after_iso"] as Dictionary).get("edges", {}))
	stages.append(["隔离后的边", (e2["orig"] as Array).is_empty() and (e2["copy"] as Array).is_empty(), e2])
	var e3 := dict_diff(a["after_break"], b["after_break"])
	stages.append(["拆弧后的边", (e3["orig"] as Array).is_empty() and (e3["copy"] as Array).is_empty(), e3])
	var first := ""
	for s: Array in stages:
		if not bool(s[1]) and first == "":
			first = String(s[0])
	return {"first": first, "stages": stages}


static func list_set(a: Array) -> Dictionary:
	var out := {}
	for k in a:
		out[String(k)] = true
	return out


static func graph_sum(g: MapGraph) -> Dictionary:
	if g == null:
		return {}
	var zones := {}
	for z in g.zones:
		zones[int(z)] = {"nodes": Array(g.zones[z]["node_ids"]).duplicate(), "gates": Array(g.zones[z].get("gate_ids", [])).duplicate()}
	var edges := {}
	for e in g.edges:
		if not e.is_portal():
			edges[MapJunctions.edge_key(e.from_id, e.to_id)] = String(e.kind)
	var types := {}
	for id in g.node_ids():
		types[id] = String(g.get_node(id).type)
	return {"zones": zones, "edges": edges, "types": types}
#endregion


#region 定点样本
## 点编号 r*100+o+1，核心 0。
static func sid(at: Array) -> int:
	return 0 if int(at[0]) == 0 else int(at[0]) * 100 + int(at[1]) + 1


static func ids(ats: Array) -> Array:
	return ats.map(func(x: Variant) -> int: return sid(x))


static func scenes() -> Array:
	var full := {1: [0, 1, 2, 3, 4, 5], 2: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 3: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]}
	var rings := {1: 6, 2: 12, 3: 12}
	var p0 := [[3, 0], [2, 0], [1, 0]]
	var p1 := [[3, 6], [2, 6], [1, 3]]
	return [
		{"name": "路线禁生", "kind": "spawn", "rings": rings, "fill": full, "r": 2, "paths": [p0, p1], "spawns": [false, true]},
		{"name": "路线额度已满", "kind": "spawn", "rings": rings, "fill": full, "r": 2, "paths": [p0, p1], "spawns": [true, true], "on_route": {0: 1}},
		{"name": "入口和终点排除", "kind": "spawn", "rings": rings, "fill": full, "r": 2, "paths": [p0, p1, [[3, 3], [2, 3], [1, 1]]],
			"spawns": [true, true, true], "entries": [[2, 0], [2, 7]], "ends": [[2, 6]]},
		{"name": "首点没有第二步", "kind": "spawn", "rings": rings, "fill": {1: [0, 1, 2, 3, 4, 5], 2: [0, 1]}, "r": 2,
			"paths": [[[2, 0], [1, 0]]], "spawns": [true], "prot": [[1, 0], [1, 1]]},
		{"name": "首边冲突换选", "kind": "spawn", "rings": rings, "fill": full, "r": 2, "paths": [p0], "spawns": [true],
			"edges": [[[3, 0], [2, 1]], [[3, 0], [2, 11]]], "want_fail": true},
		{"name": "吸收锚点才达下限", "kind": "finalize", "rings": rings, "fill": full, "range": [1, 1],
			"heads": [{"anchor": [2, 0], "first": [2, 1], "members": [[2, 1], [2, 2]]}]},
		{"name": "可选区作废", "kind": "finalize", "rings": rings, "fill": full, "range": [1, 2], "entries": [[2, 6]],
			"heads": [{"anchor": [2, 0], "first": [2, 1], "members": [[2, 1], [2, 2], [2, 3]]},
				{"anchor": [2, 6], "first": [2, 7], "members": [[2, 7], [2, 8]]}]},
		{"name": "必需区不足", "kind": "finalize", "rings": rings, "fill": full, "range": [2, 2], "ends": [[2, 6]],
			"heads": [{"anchor": [2, 0], "first": [2, 1], "members": [[2, 1], [2, 2], [2, 3]]},
				{"anchor": [2, 6], "first": [2, 7], "members": [[2, 7], [2, 8]]}]},
		{"name": "同锚两区：后者作废，岔出边成了前者的口", "kind": "finalize", "rings": rings, "fill": full, "range": [1, 2],
			"heads": [{"anchor": [2, 5], "first": [2, 4], "members": [[2, 4], [2, 3]]},
				{"anchor": [2, 5], "first": [2, 6], "members": [[2, 6], [2, 7]]}], "edges": [[[2, 3], [2, 2]]], "isolate": true, "want_diff": true},
	]


static func base_gen(s: Dictionary, strip: bool) -> Mod540Gen:
	var rings: Dictionary = s["rings"]
	var count := rings.size()
	var cfg := RingMapConfig.new()
	var specs: Array[RingSpec] = []
	for r in range(1, count + 1):
		var sp := RingSpec.new()
		sp.slots = int(rings[r])
		specs.append(sp)
	cfg.rings = specs
	cfg.edge_max_ring_offset = 1
	cfg.edge_max_slot_offset = 1
	cfg.tangential_span_max = 1
	var prof := MapScaleProfile.new()
	prof.rings = Vector2i(1, 9)
	prof.zones_per_route = 1
	prof.zone_size = Vector2i(3, 4)
	cfg.scales = [prof] as Array[MapScaleProfile]
	var g := MapGraph.new()
	g.layout_kind = &"ring"
	g.layout_meta = {"ring_count": count, "ring_slots": rings.duplicate(), "edge_max_ring_offset": 1, "edge_max_slot_offset": 1,
		"edge_max_arc_span": 1, "pivot_links": [], "pivot_arcs": []}
	var core := MapNode.new()
	core.id = 0
	core.type = &"battle"
	core.layout = {"ring": 0, "order": 0}
	g.add_node(core)
	var tab: Array = [{0: 0}]
	for r in range(1, count + 1):
		var map := {}
		for o: int in s["fill"].get(r, []):
			var n := MapNode.new()
			n.id = sid([r, o])
			n.type = &"battle"
			n.layout = {"ring": r, "order": o}
			g.add_node(n)
			map[o] = n.id
		tab.append(map)
	var ents: Array[int] = []
	for at: Array in s.get("entries", []):
		ents.append(sid(at))
	g.entry_ids = ents
	for e: Array in s.get("edges", []):
		var a := sid(e[0])
		var b := sid(e[1])
		g.connect_nodes(a, b, &"tangential" if ring_of(g, a) == ring_of(g, b) else &"radial")
	var gen := Mod540Gen.new()
	gen.strip = strip
	gen._cfg = cfg
	gen._graph = g
	gen._ring_slots = tab
	gen._protected_nodes = {}
	for at: Array in s.get("prot", []):
		gen._protected_nodes[sid(at)] = true
	gen._protected_edges = {}
	gen._route_ends = {}
	for at: Array in s.get("ends", []):
		gen._route_ends[sid(at)] = true
	gen._zone_heads = [] as Array[Dictionary]
	gen._zone_links = []
	gen._zone_gate_links = []
	gen._zones_on_route = {}
	for i in s.get("on_route", {}):
		var arr: Array[int] = []
		for k in int(s["on_route"][i]):
			arr.append(90 + k)
		gen._zones_on_route[int(i)] = arr
	var paths: Array = []
	var styles: Array[RouteStyle] = []
	for i in (s.get("paths", []) as Array).size():
		var p: Array[int] = []
		for at: Array in s["paths"][i]:
			p.append(sid(at))
		paths.append(p)
		var st := RouteStyle.new()
		st.spawns_zones = bool(s["spawns"][i])
		styles.append(st)
	gen._paths = paths
	gen._styles = styles
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s.get("seed", 540))
	gen._rng = rng
	gen.open_try()
	return gen


## 收尾情形：按给的成员摆好区号、生长树记录与保护标记（岔出边与生长边都当场建好、记保护），再调原 _finalize_zones 与 _link_zone_trees
static func run_finalize(s: Dictionary, strip: bool) -> Dictionary:
	var gen := base_gen(s, strip)
	var g := gen._graph
	gen._zone_range = Vector2i(int(s["range"][0]), int(s["range"][1]))
	gen._zone_target = (s["heads"] as Array).size()
	gen.cur["before_lay"] = {}
	for i in (s["heads"] as Array).size():
		var h: Dictionary = s["heads"][i]
		var mem: Array[int] = []
		for at: Array in h["members"]:
			mem.append(sid(at))
		var head := {"id": i + 1, "cap": 4, "anchor": sid(h["anchor"]), "first": sid(h["first"]), "members": mem}
		gen._zone_heads.append(head)
		var chain: Array = [[int(head["anchor"]), int(head["first"])]]
		for k in range(1, mem.size()):
			chain.append([mem[k - 1], mem[k]])
			gen._zone_links.append([mem[k - 1], mem[k]])
		for pair: Array in chain:
			var a := int(pair[0])
			var b := int(pair[1])
			if g.edge_between(a, b) == null:
				g.connect_nodes(a, b, &"tangential" if ring_of(g, a) == ring_of(g, b) else &"radial")
			var key := MapJunctions.edge_key(a, b)
			gen._protected_edges[key] = true
			if not (gen.cur["marks"] as Dictionary).has(key):
				gen.cur["marks"][key] = i + 1
		for m in mem:
			g.get_node(m).zone = i + 1
			g.get_node(m).danger = 2
	gen._finalize_zones()
	gen._link_zone_trees()
	if bool(s.get("isolate", false)):
		gen._isolate_zones()
	else:
		gen.cur["after_iso"] = {"edges": gen.edge_set(), "gates": {}}
	gen.cur["after_break"] = gen.edge_set()
	return gen.cur


static func run_scene(s: Dictionary) -> Dictionary:
	var sd := 540
	if String(s["kind"]) == "spawn":
		var gen: Mod540Gen = null
		# 「首边冲突换选」要第一次试连就撞上交叉：从 540 起找第一个这样的随机种子（固定可重放）
		for k in 50:
			gen = base_gen(s.merged({"seed": 540 + k}, true), false)
			gen._spawn_zone(int(s["r"]))
			sd = 540 + k
			var links: Array = gen.cur["spawns"][0]["links"]
			if not bool(s.get("want_fail", false)) or (not links.is_empty() and (links[0]["res"] as Array).is_empty()):
				break
		var rp := replay_spawn(gen.cur["spawns"][0])
		return {"name": s["name"], "kind": "spawn", "seed": sd, "spawn": rp, "bad": rp["bad"]}
	var a := {}
	var b := {}
	# 同锚两区：要隔离抽到只留 1 个口，遗留标记才看得出差别；从 540 起找第一个这样的随机种子（固定可重放）
	for k in 50:
		sd = 540 + k
		a = run_finalize(s.merged({"seed": sd}, true), false)
		b = run_finalize(s.merged({"seed": sd}, true), true)
		if not bool(s.get("want_diff", false)) or compare_try(a, b)["first"] != "":
			break
	var rf := replay_finalize(a["finalize"])
	var cmp := compare_try(a, b)
	return {"name": s["name"], "kind": "finalize", "seed": sd, "finalize": rf, "leftover": a["leftover"], "effects": effects(a), "compare": cmp,
		"gates": [(a["after_iso"] as Dictionary).get("gates", {}), (b["after_iso"] as Dictionary).get("gates", {})], "bad": rf["bad"]}
#endregion


#region 实图
static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


## 同种子两份：原样一份（逐次重放岔出与收尾、列遗留标记与它挨着什么），只摘遗留标记一份；逐次尝试逐段比，再比成图
static func real(sd: int, scale: String = "") -> Dictionary:
	var ga := Mod540Gen.new()
	var made_a := ga.generate(config(scale), sd)
	var gb := Mod540Gen.new()
	gb.strip = true
	var made_b := gb.generate(config(scale), sd)
	var bad: Array = []
	var rows: Array = []
	for i in ga.tries.size():
		var t: Dictionary = ga.tries[i]
		var spawns: Array = []
		for rec: Dictionary in t["spawns"]:
			var rp := replay_spawn(rec)
			spawns.append(rp)
			for x: String in rp["bad"]:
				bad.append("第 %d 次岔出：%s" % [i + 1, x])
		var fin := {}
		if not (t["finalize"] as Dictionary).is_empty():
			fin = replay_finalize(t["finalize"])
			for x: String in fin["bad"]:
				bad.append("第 %d 次收尾：%s" % [i + 1, x])
		var cmp := compare_try(t, gb.tries[i]) if i < gb.tries.size() and not (t["trees_graph"] as Dictionary).is_empty() else {}
		rows.append({"attempt": i + 1, "spawns": spawns, "finalize": fin, "leftover": t["leftover"], "effects": effects(t), "compare": cmp})
	var sa := graph_sum(made_a)
	var sb := graph_sum(made_b)
	var fd := {}
	if made_a != null and made_b != null:
		fd = {"zones": str(sa["zones"]) == str(sb["zones"]), "edges": dict_diff(sa["edges"], sb["edges"]), "types": str(sa["types"]) == str(sb["types"])}
	return {"seed": sd, "scale": scale, "made": [made_a != null, made_b != null], "attempts": [ga.attempts_used, gb.attempts_used],
		"rows": rows, "final": fd, "bad": bad}


static func scan(scale: String, start: int, span: int) -> Dictionary:
	var out := {"scale": scale, "maps": 0, "made": 0, "tries": 0, "spawns": 0, "spawned": 0, "no_option": 0, "options": 0, "failed": 0,
		"why": {}, "heads": 0, "outs": {}, "missing": 0, "skipped": 0, "left_tries": 0, "left": 0, "classes": {}, "forced_gate": 0,
		"diff_tries": 0, "first": {}, "final_diff": 0, "attempts_diff": 0, "bad": 0, "eg": {}}
	for sd in range(start, start + span):
		var r := real(sd, scale)
		out["maps"] += 1
		out["bad"] += (r["bad"] as Array).size()
		if bool(r["made"][0]):
			out["made"] += 1
		if int(r["attempts"][0]) != int(r["attempts"][1]) or bool(r["made"][0]) != bool(r["made"][1]):
			out["attempts_diff"] += 1
		var fd: Dictionary = r["final"]
		if not fd.is_empty() and (not bool(fd["zones"]) or not bool(fd["types"]) or not (fd["edges"]["orig"] as Array).is_empty() or not (fd["edges"]["copy"] as Array).is_empty()):
			out["final_diff"] += 1
			if not out["eg"].has("final"):
				out["eg"]["final"] = sd
		for row: Dictionary in r["rows"]:
			out["tries"] += 1
			for sp: Dictionary in row["spawns"]:
				out["spawns"] += 1
				out["options"] += (sp["options"] as Array).size()
				out["failed"] += int(sp["failed"])
				if bool(sp["made"]):
					out["spawned"] += 1
				if (sp["options"] as Array).is_empty():
					out["no_option"] += 1
				for w in sp["why"]:
					out["why"][w] = int(out["why"].get(w, 0)) + int(sp["why"][w])
			var fin: Dictionary = row["finalize"]
			if not fin.is_empty():
				for h: Dictionary in fin["rows"]:
					out["heads"] += 1
					var o := String(h["out"])
					out["outs"][o] = int(out["outs"].get(o, 0)) + 1
				if int(fin["missing"]) > 0:
					out["missing"] += 1
				if int(fin["skipped"]) > 0:
					out["skipped"] += 1
			if not (row["leftover"] as Array).is_empty():
				out["left_tries"] += 1
				out["left"] += (row["leftover"] as Array).size()
				if not out["eg"].has("left"):
					out["eg"]["left"] = sd
			for ef: Dictionary in row["effects"]:
				var c := String(ef["class"])
				out["classes"][c] = int(out["classes"].get(c, 0)) + 1
				if bool(ef.get("is_gate", false)):
					out["forced_gate"] += 1
					if not out["eg"].has("gate"):
						out["eg"]["gate"] = sd
			var cmp: Dictionary = row["compare"]
			if not cmp.is_empty() and String(cmp["first"]) != "":
				out["diff_tries"] += 1
				var f := String(cmp["first"])
				out["first"][f] = int(out["first"].get(f, 0)) + 1
	return out


static func look(cfg: Mod540Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod540Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	return {"rows": rows}
#endregion
