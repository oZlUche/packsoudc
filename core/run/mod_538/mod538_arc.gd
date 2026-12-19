## MOD-538 路线终点与通向邻路的出口弧段：从调用前的槽表、保护点、高危区与各路线独立重走两侧（跳空槽、跨零、截断、绕回），
## 照「能相遇优先、其次空点多、等长留 +1」选边，按弧长上限与尾段预留算入路点、尽头、尾段与保护边，与原 _lay_exit_arc 逐项比；
## 实图再核成图里弧上与尾段的边是否还在、路线与 exit_ids 的归属。合成情形直接摆生成器私有状态后调原方法。只读，不改宿主。
class_name Mod538Arc
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["", "small", "medium", "large"]


#region 独立重走
static func my_next(slot: int, dir: int, slots: int, span: int, map: Dictionary) -> int:
	for k in range(1, mini(slots - 1, span + 1) + 1):
		var s := posmod(slot + dir * k, slots)
		if map.has(s):
			return s
	return -1


static func route_of(id: int, paths: Array, me: int) -> int:
	for j in paths.size():
		if j != me and (paths[j] as Array).has(id):
			return j
	return -1


## 一侧：空点、相遇点与路线、停下原因、经过的槽（看跨零）
static func my_side(b: Dictionary, dir: int) -> Dictionary:
	var map: Dictionary = b["map"]
	var me := int(b["i"])
	var head := int((b["paths"][me] as Array)[-1])
	var slot := int(b["head_slot"])
	var free: Array = []
	var meets := -1
	var route := -1
	var why := "走满"
	var crossed := false
	var walked: Array = []
	for _k in map.size():
		var nx := my_next(slot, dir, int(b["slots"]), int(b["span"]), map)
		if nx < 0:
			why = "空白截断"
			break
		var wrap_ := (dir > 0 and nx < slot) or (dir < 0 and nx > slot)
		slot = nx
		var id := int(map[slot])
		if id == head:
			why = "绕回路线头"
			break
		if wrap_:
			crossed = true
		walked.append(slot)
		var prot := (b["protected"] as Array).has(id)
		var zone := (b["zone"] as Array).has(id)
		if prot or zone:
			route = route_of(id, b["paths"], me)
			if route >= 0:
				meets = id
				why = "相遇路线 %d" % route
			else:
				why = "受保护非路线点" if prot else "高危区点"
			break
		free.append(id)
	return {"dir": dir, "free": free, "meets": meets, "route": route, "why": why, "crossed": crossed, "walked": walked}


static func my_arc(b: Dictionary) -> Dictionary:
	var plus := my_side(b, 1)
	var minus := my_side(b, -1)
	var pick := plus
	var tie := false
	var pm := int(plus["meets"]) >= 0
	var mm := int(minus["meets"]) >= 0
	if pm != mm:
		pick = plus if pm else minus
	elif (minus["free"] as Array).size() > (plus["free"] as Array).size():
		pick = minus
	else:
		tie = (minus["free"] as Array).size() == (plus["free"] as Array).size()
	var free: Array = pick["free"]
	var meets := int(pick["meets"])
	var arc_max := roundi(float(int(b["r"]) - 1) * float(b["factor"])) + 1
	var room := free.size() - 1 if meets >= 0 else free.size()
	var take := maxi(0, mini(arc_max, room))
	var me := int(b["i"])
	var path: Array = (b["paths"][me] as Array).duplicate()
	var edges: Array = []
	for k in take:
		edges.append(MapJunctions.edge_key(int(path[-1]), int(free[k])))
		path.append(free[k])
	var end := int(path[-1])
	var tail: Array = []
	var arc: Array = []
	if meets >= 0:
		tail = free.slice(take)
		var prev := end
		for id in tail + [meets]:
			edges.append(MapJunctions.edge_key(prev, int(id)))
			prev = int(id)
		arc = [end] + tail + [meets]
	var dup := path.count(end) > 1 or route_of(end, b["paths"], me) >= 0
	return {"plus": plus, "minus": minus, "pick": int(pick["dir"]), "tie": tie, "arc_max": arc_max, "room": room, "take": take,
		"path": path, "end": end, "tail": tail, "meets": meets, "route": int(pick["route"]), "arc": arc, "edges": edges,
		"capped": take < room, "immediate": meets >= 0 and free.is_empty(), "crossed": bool(pick["crossed"]), "end_dup": dup,
		"reserve_ok": meets < 0 or free.is_empty() or tail.size() >= 1}


static func compare(c: Dictionary) -> Array:
	var b: Dictionary = c["before"]
	var a: Dictionary = c["after"]
	var m := my_arc(b)
	var bad: Array = []
	if str(m["path"]) != str(a["path"]):
		bad.append("路线：原 %s，独立 %s" % [a["path"], m["path"]])
	if int(m["end"]) != int(a["end"]) or not bool(a["ended"]):
		bad.append("尽头：原 %d，独立 %d" % [a["end"], m["end"]])
	if str(m["tail"]) != str(a["tail"]) or bool(a["has_tail"]) != (int(m["meets"]) >= 0):
		bad.append("尾段：原 %s，独立 %s" % [a["tail"], m["tail"]])
	var want_arcs: Array = []
	if int(m["meets"]) >= 0:
		want_arcs.append({"routes": [mini(int(b["i"]), int(m["route"])), maxi(int(b["i"]), int(m["route"]))], "node_ids": m["arc"]})
	if str(want_arcs) != str(a["arcs"]):
		bad.append("换乘弧：原 %s，独立 %s" % [a["arcs"], want_arcs])
	for k: String in m["edges"]:
		if not (a["prot_edges"] as Dictionary).has(k):
			bad.append("保护边 %s 原没有" % k)
	for k: String in a["new_edges"]:
		if not (m["edges"] as Array).has(k):
			bad.append("原多出保护边 %s" % k)
	for id in m["arc"] + (m["path"] as Array).slice((b["paths"][int(b["i"])] as Array).size()):
		if not (a["prot_nodes"] as Dictionary).has(int(id)):
			bad.append("点 %d 原没保护" % int(id))
	return bad
#endregion


#region 合成情形（第 2 环，槽 → 点编号 = 槽 + 1；本路线头在 head 槽；别的路线各占一个槽）
static func scenes() -> Array:
	return [
		{"name": "两侧等长", "slots": 8, "fill": [0, 1, 2, 3, 4, 5, 6, 7], "head": 0, "others": [4]},
		{"name": "较短侧能会合", "slots": 8, "fill": [0, 1, 2, 3, 4, 5, 6, 7], "head": 0, "others": [2], "guard": [5]},
		{"name": "立即相遇", "slots": 8, "fill": [0, 1, 2, 3, 4, 5, 6, 7], "head": 0, "others": [1], "guard": [7]},
		{"name": "横跨零槽", "slots": 8, "fill": [0, 1, 2, 3, 4, 5, 6, 7], "head": 6, "others": [2]},
		{"name": "空白截断", "slots": 12, "fill": [0, 1, 2, 7], "head": 0, "others": [7], "span": 2},
		{"name": "受保护的非路线点", "slots": 8, "fill": [0, 1, 2, 3, 4, 5, 6, 7], "head": 0, "others": [], "guard": [2], "zone": [6]},
		{"name": "弧长上限", "slots": 12, "fill": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], "head": 0, "others": [6]},
		{"name": "绕回路线头", "slots": 6, "fill": [0, 1, 2, 3, 4, 5], "head": 0, "others": []},
	]


static func run_scene(s: Dictionary) -> Dictionary:
	var gen := Mod538Gen.new()
	var cfg := RingMapConfig.new()
	var specs: Array[RingSpec] = []
	for _k in 3:
		var sp := RingSpec.new()
		sp.slots = int(s["slots"])
		specs.append(sp)
	cfg.rings = specs
	cfg.tangential_span_max = int(s.get("span", 3))
	cfg.route_length_factor = 1.5
	var g := MapGraph.new()
	g.layout_meta = {"pivot_arcs": []}
	var map := {}
	for slot: int in s["fill"]:
		var n := MapNode.new()
		n.id = slot + 1
		n.type = &"battle"
		n.layout = {"ring": 2, "order": slot}
		n.zone = 1 if (s.get("zone", []) as Array).has(slot) else 0
		g.add_node(n)
		map[slot] = slot + 1
	gen._cfg = cfg
	gen._graph = g
	gen._ring_slots = [{}, {}, map, {}]
	gen._protected_nodes = {}
	gen._protected_edges = {}
	gen._route_ends = {}
	gen._exit_tails = {}
	gen._pivot_done = {}
	gen._pivot_rings = [] as Array[int]
	var paths: Array = [[int(s["head"]) + 1] as Array[int]]
	gen._protected_nodes[int(s["head"]) + 1] = true
	for slot: int in s["others"]:
		paths.append([slot + 1] as Array[int])
		gen._protected_nodes[slot + 1] = true
	for slot: int in s.get("guard", []):
		gen._protected_nodes[slot + 1] = true
	gen._lay_exit_arc(0, 2, paths)
	var c: Dictionary = gen.calls[0]
	var m := my_arc(c["before"])
	return {"name": s["name"], "mine": m, "after": c["after"], "bad": compare(c)}
#endregion


#region 实图
static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


## 一次生成：每次出口弧逐项重放；成图（最后一次）核弧上与尾段的边、路线尽头、exit_ids 与相遇路线
static func real(sd: int, scale: String = "") -> Dictionary:
	var gen := Mod538Gen.new()
	var made := gen.generate(config(scale), sd)
	var rows: Array = []
	var bad: Array = []
	for c: Dictionary in gen.calls:
		var b := compare(c)
		for x in b:
			bad.append("第 %d 次：%s" % [int(c["attempt"]), x])
		var row := {"attempt": int(c["attempt"]), "i": int(c["before"]["i"]), "r": int(c["before"]["r"]), "mine": my_arc(c["before"]), "kept": {}}
		if made != null and int(c["attempt"]) == gen.attempts_used:
			row["kept"] = kept(made, row["mine"], int(c["before"]["i"]))
		rows.append(row)
	return {"seed": sd, "scale": scale, "made": made != null, "attempts": gen.attempts_used, "rows": rows, "bad": bad}


## 成图里：弧上与尾段的边还在几条、哪条没了；路线尽头仍是 end、exit_ids = 尾段、相遇点仍在相遇路线上；两端在弧内连通
static func kept(g: MapGraph, m: Dictionary, i: int) -> Dictionary:
	var lost: Array = []
	for k: String in m["edges"]:
		var ab := k.split(":")
		if g.edge_between(int(ab[0]), int(ab[1])) == null:
			lost.append(k)
	var route: Dictionary = g.routes[i] if i < g.routes.size() else {}
	var ids: Array = route.get("node_ids", [])
	var end_ok := not ids.is_empty() and int(ids[-1]) == int(m["end"])
	var exit_ok := str(Array(route.get("exit_ids", []))) == str(m["tail"]) if int(m["meets"]) >= 0 else not route.has("exit_ids")
	var meet_ok := true
	if int(m["meets"]) >= 0:
		var other: Dictionary = g.routes[int(m["route"])]
		meet_ok = (other.get("node_ids", []) as Array).has(int(m["meets"]))
	return {"edges": (m["edges"] as Array).size(), "lost": lost, "end_ok": end_ok, "exit_ok": exit_ok, "meet_ok": meet_ok,
		"linked": lost.is_empty(), "end_type": String(g.get_node(int(m["end"])).type)}


static func scan(scale: String, start: int, span: int) -> Dictionary:
	var out := {"scale": scale, "maps": 0, "made": 0, "calls": 0, "meets": 0, "no_meet": {}, "tie": 0, "immediate": 0, "crossed": 0,
		"capped": 0, "tail": {}, "end_dup": 0, "reserve_bad": 0, "final": 0, "lost": 0, "end_bad": 0, "exit_bad": 0, "meet_bad": 0,
		"end_types": {}, "bad": 0, "eg_lost": -1, "dup_final": 0, "eg_dup": -1}
	for sd in range(start, start + span):
		var r := real(sd, scale)
		out["maps"] += 1
		out["bad"] += (r["bad"] as Array).size()
		if r["made"]:
			out["made"] += 1
		for row: Dictionary in r["rows"]:
			var m: Dictionary = row["mine"]
			out["calls"] += 1
			if int(m["meets"]) >= 0:
				out["meets"] += 1
				var tl := mini((m["tail"] as Array).size(), 3)
				var key := "%d" % tl if tl < 3 else "3+"
				out["tail"][key] = int(out["tail"].get(key, 0)) + 1
			else:
				var side: Dictionary = m["plus"] if int(m["pick"]) > 0 else m["minus"]
				var w := String(side["why"])
				out["no_meet"][w] = int(out["no_meet"].get(w, 0)) + 1
			for f: String in ["tie", "immediate", "crossed", "capped", "end_dup"]:
				if bool(m[f]):
					out[f] += 1
			if bool(m["end_dup"]) and int(out["eg_dup"]) < 0:
				out["eg_dup"] = sd
			if not bool(m["reserve_ok"]):
				out["reserve_bad"] += 1
			var kp: Dictionary = row["kept"]
			if kp.is_empty():
				continue
			out["final"] += 1
			if bool(m["end_dup"]):
				out["dup_final"] += 1
			if not (kp["lost"] as Array).is_empty():
				out["lost"] += 1
				if int(out["eg_lost"]) < 0:
					out["eg_lost"] = sd
			if not bool(kp["end_ok"]):
				out["end_bad"] += 1
			if not bool(kp["exit_ok"]):
				out["exit_bad"] += 1
			if not bool(kp["meet_ok"]):
				out["meet_bad"] += 1
			var et := String(kp["end_type"])
			out["end_types"][et] = int(out["end_types"].get(et, 0)) + 1
	return out


static func look(cfg: Mod538Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod538Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	return {"rows": rows}
#endregion
