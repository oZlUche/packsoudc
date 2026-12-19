## MOD-539 高危区隔离前后的径向道路补连：从已铺节点独立复算候选连边的向内目标（同环整数距离、跨环按槽数投影，
## 第 1 环只有核心，按偏移、编号排序）与随机抽的条数，逐次对照原 _link_candidates 实际调 _link 的两端；
## 再在补连前的整图上独立重走 _repair_inward（区外、无向内邻居的点取最近的区外内环点），逐次对照实际补连与新增的边。
## 成图里每个区外点有没有直接向内的路，没有的分成：原来就没有候选、交叉让路、隔离删除，以及补连失败（无区外候选 / 交叉）、
## 补连借道、之后删除；另记它沿路（不算传送）还能不能走到核心。只读，不改宿主。
class_name Mod539Radial
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["", "small", "medium", "large"]


#region 独立复算
## 每环：槽位 -> 点
static func ring_maps(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		var r := int(n.layout.get("ring", 0))
		if r <= 0:
			continue
		(out.get_or_add(r, {}) as Dictionary)[int(n.layout.get("order", 0))] = id
	return out


static func ring_of(g: MapGraph, id: int) -> int:
	return int(g.get_node(id).layout.get("ring", 0))


static func slots_of(g: MapGraph, r: int) -> int:
	var table: Dictionary = g.layout_meta.get("ring_slots", {})
	return maxi(1, int(table.get(r, table.get(str(r), 1))))


## 两点的槽位偏移：同环用整数环距；跨环把内环点按槽数比例投到外环上量（小数）；带核心的算 0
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


## 够不够得着：环差不超过上限；同环偏移 ≤ 跨空槽上限 + 1；跨环偏移 ≤ 槽位上限 + 0.5
static func my_within(g: MapGraph, a: int, b: int, c: Dictionary) -> bool:
	var ra := ring_of(g, a)
	var rb := ring_of(g, b)
	if absi(ra - rb) > int(c["ring_off"]):
		return false
	if ra == rb:
		return my_offset(g, a, b) <= float(int(c["span"]) + 1)
	return my_offset(g, a, b) <= float(int(c["slot_off"])) + 0.5


## 内侧一环里够得着的点，按偏移、编号由近到远；第 1 环向内只有核心
static func my_near(g: MapGraph, maps: Dictionary, from_id: int, to_ring: int, c: Dictionary) -> Array:
	if to_ring <= 0:
		return [0]
	var out: Array = []
	var m: Dictionary = maps.get(to_ring, {})
	for o in m:
		if my_within(g, from_id, int(m[o]), c):
			out.append(int(m[o]))
	out.sort_custom(func(x: int, y: int) -> bool:
		var dx := my_offset(g, from_id, x)
		var dy := my_offset(g, from_id, y)
		return dx < dy or (dx == dy and x < y))
	return out


static func sorted_ids(m: Dictionary) -> Array:
	var orders: Array = m.keys()
	orders.sort()
	var out: Array = []
	for o in orders:
		out.append(int(m[o]))
	return out


## 候选：按环、按槽位重抽条数，取最近的几个；与记下的「候选」阶段 _link 两端逐次比
static func replay_cand(t: Dictionary) -> Dictionary:
	var g := MapGraph.from_dict(t["cand_graph"])
	var c: Dictionary = t["cfg"]
	var maps := ring_maps(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t["cand_rng"]["seed"])
	rng.state = int(t["cand_rng"]["state"])
	var expect: Array = []
	var near := {}
	var want := {}
	for r in range(1, int(c["count"]) + 1):
		for id: int in sorted_ids(maps.get(r, {})):
			var w := rng.randi_range(maxi(1, int(c["links"][0])), maxi(1, int(c["links"][1])))
			var nr := my_near(g, maps, id, r - 1, c)
			near[id] = nr
			want[id] = w
			for x in nr.slice(0, mini(w, nr.size())):
				expect.append([id, int(x)])
	var got: Array = []
	var failed: Array = []
	for l: Dictionary in t["links"]:
		if String(l["stage"]) == "候选":
			got.append([int(l["p"]), int(l["t"])])
			if (l["res"] as Array).is_empty():
				failed.append([int(l["p"]), int(l["t"])])
	var bad: Array = []
	if str(expect) != str(got):
		bad.append("候选连边不一致：复算 %d 次，实际 %d 次，首个不同 %s" % [expect.size(), got.size(), first_diff(expect, got)])
	return {"expect": expect, "got": got, "near": near, "want": want, "failed": failed, "bad": bad}


static func first_diff(a: Array, b: Array) -> String:
	for i in maxi(a.size(), b.size()):
		var x: Variant = a[i] if i < a.size() else null
		var y: Variant = b[i] if i < b.size() else null
		if str(x) != str(y):
			return "第 %d 个：复算 %s / 实际 %s" % [i + 1, str(x), str(y)]
	return "无"


static func has_inward(g: MapGraph, id: int) -> bool:
	var r := ring_of(g, id)
	for e in g.edges_of(id):
		if not e.is_portal() and ring_of(g, e.other(id)) == r - 1:
			return true
	return false


## 补连：在补连前的整图上按环、按槽位走；区外且没有向内路的点取最近的区外内环点（第 1 环为核心），
## 与记下的「补连」阶段 _link 逐次比，再把它新增的边接到图上，后面的点照新图判断
static func replay_repair(t: Dictionary) -> Dictionary:
	var g := MapGraph.from_dict(t["repair_graph"])
	var c: Dictionary = t["cfg"]
	var maps := ring_maps(g)
	var links: Array = []
	for l: Dictionary in t["links"]:
		if String(l["stage"]) == "补连":
			links.append(l)
	var rows := {}
	var bad: Array = []
	var k := 0
	for r in range(1, int(c["count"]) + 1):
		for id: int in sorted_ids(maps.get(r, {})):
			if g.get_node(id).zone != 0:
				continue
			if has_inward(g, id):
				continue
			var target := -1
			var nr := my_near(g, maps, id, r - 1, c)
			for x: int in nr:
				if g.get_node(x).zone == 0:
					target = x
					break
			var row := {"id": id, "r": r, "near": nr, "target": target, "res": [], "added": [], "out": "无区外候选"}
			if target >= 0:
				if k >= links.size():
					bad.append("补连少了一次：点 %d -> %d" % [id, target])
				else:
					var l: Dictionary = links[k]
					k += 1
					if int(l["p"]) != id or int(l["t"]) != target:
						bad.append("补连不一致：复算 %d -> %d，实际 %d -> %d" % [id, target, int(l["p"]), int(l["t"])])
					row["res"] = Array(l["res"]).duplicate()
					row["added"] = Array(l["added"]).duplicate()
					for key: String in l["added"]:
						var ab := key.split(":")
						var a := int(ab[0])
						var b := int(ab[1])
						g.connect_nodes(a, b, &"tangential" if ring_of(g, a) == ring_of(g, b) else &"radial")
					var res: Array = row["res"]
					if res.is_empty():
						row["out"] = "交叉"
					elif res.size() == 1:
						row["out"] = "补上"
					else:
						row["out"] = "借道"
			rows[id] = row
	if k != links.size():
		bad.append("补连多了 %d 次" % (links.size() - k))
	return {"rows": rows, "bad": bad}


static func key_inward(g: MapGraph, keys: Dictionary, id: int) -> Array:
	var out: Array = []
	var r := ring_of(g, id)
	for key: String in keys:
		if String(keys[key]) == "portal":
			continue
		var ab := key.split(":")
		var a := int(ab[0])
		var b := int(ab[1])
		if a != id and b != id:
			continue
		var o := b if a == id else a
		if g.has_node(o) and ring_of(g, o) == r - 1:
			out.append(key)
	return out


## 沿路（不算传送、照单行）从 id 走不走得到核心
static func reaches_core(g: MapGraph, id: int) -> bool:
	var seen := {id: true}
	var queue: Array[int] = [id]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		if cur == 0:
			return true
		for e in g.edges_of(cur):
			if e.is_portal() or not e.passable_from(cur):
				continue
			var o := e.other(cur)
			if not seen.has(o):
				seen[o] = true
				queue.append(o)
	return false


## 成图里每个区外点：候选、隔离、补连三步各自的结果，最后有没有直接向内的路，没有的话原因与还能否到核心
static func trace(t: Dictionary, cand: Dictionary, rep: Dictionary, final: MapGraph) -> Dictionary:
	var g := MapGraph.from_dict(t["repair_graph"])
	var rows := {}
	var tally := {}
	for id in final.node_ids():
		var n := final.get_node(id)
		var r := int(n.layout.get("ring", 0))
		if r <= 0 or n.zone != 0 or not g.has_node(id):
			continue
		var near: Array = cand.get("near", {}).get(id, my_near(g, ring_maps(g), id, r - 1, t["cfg"]))
		var after_cand := key_inward(g, t["after_cand"], id)
		var after_iso := key_inward(g, t["iso_after"], id)
		var cut: Array = []
		for key: String in key_inward(g, t["iso_before"], id):
			if not t["iso_after"].has(key):
				cut.append(key)
		var rr: Dictionary = rep["rows"].get(id, {})
		var fin := has_inward(final, id)
		var cause := ""
		if bool(t.get("preset", false)):
			cause = "样本预摆"
		elif near.is_empty():
			cause = "原来就没有候选"
		elif after_cand.is_empty():
			cause = "交叉让路"
		elif after_iso.is_empty():
			cause = "隔离删除"
		var why := ""
		if not fin:
			var out := String(rr.get("out", ""))
			if out == "无区外候选" or out == "交叉":
				why = "%s，补连失败（%s）" % [cause, out]
			elif out == "借道":
				why = "%s，补连借道" % cause
			elif rr.is_empty() and cause != "" and not after_iso.is_empty():
				why = cause
			elif rr.is_empty() and after_iso.is_empty():
				why = "%s，补连时在区内" % cause
			else:
				why = "之后删除"
		var row := {"id": id, "r": r, "near": near, "cause": cause, "after_cand": after_cand.size(), "cut": cut,
			"after_iso": after_iso.size(), "repair": String(rr.get("out", "不需要")), "target": int(rr.get("target", -1)),
			"final": fin, "why": why, "reach": reaches_core(final, id)}
		rows[id] = row
		if not fin:
			tally[why] = int(tally.get(why, 0)) + 1
	return {"rows": rows, "tally": tally}


## 四步之后的边数：候选后、隔离删掉（其中径向）、补连新增、成图（不算传送）与补连后到成图丢掉的
static func edge_sum(t: Dictionary, final: MapGraph) -> Dictionary:
	var g := MapGraph.from_dict(t["repair_graph"])
	var cut := 0
	var cut_radial := 0
	for key: String in t["iso_before"]:
		if not t["iso_after"].has(key):
			cut += 1
			if String(t["iso_before"][key]) == "radial":
				cut_radial += 1
	var added := {}
	for l: Dictionary in t["links"]:
		if String(l["stage"]) == "补连":
			for key: String in l["added"]:
				added[key] = true
	var fin := {}
	for e in final.edges:
		if not e.is_portal():
			fin[MapJunctions.edge_key(e.from_id, e.to_id)] = true
	var lost_added := 0
	for key: String in added:
		if not fin.has(key):
			lost_added += 1
	var before_rep := 0
	for e in g.edges:
		if not e.is_portal():
			before_rep += 1
	return {"after_cand": (t["after_cand"] as Dictionary).size(), "cut": cut, "cut_radial": cut_radial,
		"before_repair": before_rep, "repair_added": added.size(), "final": fin.size(), "repair_lost": lost_added}
#endregion


#region 定点样本
static func scenes() -> Array:
	return [
		{"name": "核心", "rings": {1: 4, 2: 6}, "fill": {1: [0, 1, 2, 3], 2: [0, 1, 2, 3, 4, 5]}, "zone": [[1, 2]],
			"steps": ["cand", "repair"], "cut": [[[1, 0], [0, 0]], [[1, 1], [0, 0]]]},
		{"name": "偏移边界 1.5 可连", "rings": {1: 4, 2: 6}, "fill": {1: [0, 1, 2, 3], 2: [0, 1, 2, 3, 4, 5]}, "links": [2, 2], "steps": ["cand"]},
		{"name": "偏移 2.0 够不着", "rings": {1: 4, 2: 8}, "fill": {1: [0, 1, 2, 3], 2: [0, 1, 2, 3, 4, 5, 6, 7]}, "links": [2, 2], "steps": ["cand"]},
		{"name": "等距候选", "rings": {1: 4, 2: 6}, "fill": {1: [1, 3], 2: [0]}, "steps": ["cand"]},
		{"name": "最近点在区内", "rings": {1: 4, 2: 6}, "fill": {1: [0, 1, 2, 3], 2: [0]}, "zone": [[1, 0]],
			"edges": [[[1, 0], [0, 0]], [[1, 1], [0, 0]], [[1, 2], [0, 0]], [[1, 3], [0, 0]]], "steps": ["repair"]},
		{"name": "补路交叉", "rings": {1: 6, 2: 12}, "slot_off": 2, "fill": {1: [0, 1, 2, 3, 4, 5], 2: [0, 1, 2]}, "zone": [[1, 0]],
			"edges": [[[1, 0], [0, 0]], [[1, 1], [0, 0]], [[1, 2], [0, 0]], [[1, 3], [0, 0]], [[1, 4], [0, 0]], [[1, 5], [0, 0]],
				[[2, 1], [1, 0]], [[2, 2], [1, 0]]], "steps": ["repair"]},
		{"name": "补路借道", "rings": {1: 6, 2: 12}, "slot_off": 2, "fill": {1: [0, 1, 2, 3, 4, 5], 2: [0, 1, 2]}, "zone": [[1, 0]],
			"edges": [[[1, 0], [0, 0]], [[1, 1], [0, 0]], [[1, 2], [0, 0]], [[1, 3], [0, 0]], [[1, 4], [0, 0]], [[1, 5], [0, 0]],
				[[2, 1], [1, 0]], [[2, 2], [1, 2]]], "steps": ["repair"]},
		{"name": "同环可到核心无内边", "rings": {1: 6, 2: 12}, "fill": {1: [0], 2: [0, 1, 2, 3, 4, 5]}, "steps": ["cand", "repair"]},
	]


static func sid(at: Array) -> int:
	return 0 if int(at[0]) == 0 else int(at[0]) * 100 + int(at[1]) + 1


## 直接摆生成器私有状态：核心 0，第 r 环槽位 o 的点编号 r*100+o+1；cut 是候选之后、补连之前删掉的边（代替隔离）
static func run_scene(s: Dictionary) -> Dictionary:
	var rings: Dictionary = s["rings"]
	var count := rings.size()
	var cfg := RingMapConfig.new()
	var specs: Array[RingSpec] = []
	for r in range(1, count + 1):
		var sp := RingSpec.new()
		sp.slots = int(rings[r])
		specs.append(sp)
	cfg.rings = specs
	var lk: Array = s.get("links", [1, 1])
	cfg.radial_links = Vector2i(int(lk[0]), int(lk[1]))
	cfg.edge_max_ring_offset = 1
	cfg.edge_max_slot_offset = int(s.get("slot_off", 1))
	cfg.tangential_span_max = int(s.get("span", 1))
	var g := MapGraph.new()
	g.layout_kind = &"ring"
	g.layout_meta = {"ring_count": count, "ring_slots": rings.duplicate(), "edge_max_ring_offset": 1,
		"edge_max_slot_offset": cfg.edge_max_slot_offset, "edge_max_arc_span": cfg.tangential_span_max}
	var core := MapNode.new()
	core.id = 0
	core.type = &"battle"
	core.layout = {"ring": 0, "order": 0}
	g.add_node(core)
	var slots_tab: Array = [{0: 0}]
	for r in range(1, count + 1):
		var map := {}
		for o: int in s["fill"].get(r, []):
			var n := MapNode.new()
			n.id = sid([r, o])
			n.type = &"battle"
			n.layout = {"ring": r, "order": o}
			for z: Array in s.get("zone", []):
				if int(z[0]) == r and int(z[1]) == o:
					n.zone = 1
			g.add_node(n)
			map[o] = n.id
		slots_tab.append(map)
	for e: Array in s.get("edges", []):
		var a := sid(e[0])
		var b := sid(e[1])
		g.connect_nodes(a, b, &"tangential" if ring_of(g, a) == ring_of(g, b) else &"radial")
	var gen := Mod539Gen.new()
	gen._cfg = cfg
	gen._graph = g
	gen._ring_slots = slots_tab
	gen._protected_nodes = {}
	gen._protected_edges = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 539
	gen._rng = rng
	gen.open_try()
	var steps: Array = s["steps"]
	if steps.has("cand"):
		gen._link_candidates()
	else:
		gen.cur["cand_graph"] = g.to_dict()
		gen.cur["cand_rng"] = {"seed": rng.seed, "state": rng.state}
		gen.cur["cfg"] = {"count": count, "links": lk, "ring_off": 1, "slot_off": cfg.edge_max_slot_offset, "span": cfg.tangential_span_max}
		gen.cur["after_cand"] = gen.edge_set()
		gen.cur["preset"] = true
	gen.cur["iso_before"] = gen.edge_set()
	for e: Array in s.get("cut", []):
		var edge := g.edge_between(sid(e[0]), sid(e[1]))
		if edge != null:
			g.remove_edge(edge)
	gen.cur["iso_after"] = gen.edge_set()
	if steps.has("repair"):
		gen._repair_inward()
	else:
		gen.cur["repair_graph"] = g.to_dict()
	var t: Dictionary = gen.cur
	var cand := replay_cand(t) if steps.has("cand") else {"near": {}, "bad": [], "failed": [], "expect": [], "got": []}
	var rep := replay_repair(t)
	if not steps.has("repair"):
		rep = {"rows": {}, "bad": []}
	var trc := trace(t, cand, rep, g)
	var bad: Array = (cand["bad"] as Array) + (rep["bad"] as Array)
	return {"name": s["name"], "cand": cand, "repair": rep, "trace": trc, "edges": edge_sum(t, g), "bad": bad}
#endregion


#region 实图
static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


## 一次生成：每次走到候选与补连的尝试都逐项重放；成图（最后一次）再逐点追原因与可达
static func real(sd: int, scale: String = "") -> Dictionary:
	var gen := Mod539Gen.new()
	var made := gen.generate(config(scale), sd)
	var bad: Array = []
	var rows: Array = []
	for t: Dictionary in gen.tries:
		if (t["repair_graph"] as Dictionary).is_empty():
			continue
		var cand := replay_cand(t)
		var rep := replay_repair(t)
		for x: String in (cand["bad"] as Array) + (rep["bad"] as Array):
			bad.append("第 %d 次：%s" % [int(t["attempt"]), x])
		var row := {"attempt": int(t["attempt"]), "cand": (cand["got"] as Array).size(), "cand_failed": (cand["failed"] as Array).size(),
			"repair": rep["rows"], "final": {}}
		if made != null and int(t["attempt"]) == gen.attempts_used:
			row["final"] = {"trace": trace(t, cand, rep, made), "edges": edge_sum(t, made)}
		rows.append(row)
	return {"seed": sd, "scale": scale, "made": made != null, "attempts": gen.attempts_used, "rows": rows, "bad": bad}


static func scan(scale: String, start: int, span: int) -> Dictionary:
	var out := {"scale": scale, "maps": 0, "made": 0, "tries": 0, "cand": 0, "cand_failed": 0, "repair": {}, "bad": 0,
		"final_nodes": 0, "lacking": 0, "why": {}, "reach": 0, "unreach": 0, "cut": 0, "cut_radial": 0, "repair_added": 0,
		"repair_lost": 0, "eg": {}, "need": {}}
	for sd in range(start, start + span):
		var r := real(sd, scale)
		out["maps"] += 1
		out["bad"] += (r["bad"] as Array).size()
		if r["made"]:
			out["made"] += 1
		for row: Dictionary in r["rows"]:
			out["tries"] += 1
			out["cand"] += int(row["cand"])
			out["cand_failed"] += int(row["cand_failed"])
			for id in row["repair"]:
				var o := String(row["repair"][id]["out"])
				out["repair"][o] = int(out["repair"].get(o, 0)) + 1
			var f: Dictionary = row["final"]
			if f.is_empty():
				continue
			var es: Dictionary = f["edges"]
			for k: String in ["cut", "cut_radial", "repair_added", "repair_lost"]:
				out[k] += int(es[k])
			for id in f["trace"]["rows"]:
				var trc: Dictionary = f["trace"]["rows"][id]
				out["final_nodes"] += 1
				if String(trc["repair"]) != "不需要":
					var nk := "%s / %s" % [trc["cause"], trc["repair"]]
					out["need"][nk] = int(out["need"].get(nk, 0)) + 1
				if bool(trc["final"]):
					continue
				out["lacking"] += 1
				var w := String(trc["why"])
				out["why"][w] = int(out["why"].get(w, 0)) + 1
				if not out["eg"].has(w):
					out["eg"][w] = [sd, int(id)]
				if bool(trc["reach"]):
					out["reach"] += 1
				else:
					out["unreach"] += 1
	return out


static func look(cfg: Mod539Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod539Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	return {"rows": rows}
#endregion
