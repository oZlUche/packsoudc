## MOD-536：多条路线向内推进时的绕行与合流的核对。
##
## 只读宿主：用一个只记录、不改行为的 [RingMapGenerator] 子类，在每一环 [method RingMapGenerator._advance_ring] 落子之前，
## 从各路线末端独立枚举直达候选与向两边绕行的落槽（含被区块 / 别的路线截断），推出挑选次序、最小间距与退让、
## 洗牌后的尝试次序；再对照真实落子时 [method RingMapGenerator._link] 的尝试序列、落点、失败说明与随机数消耗。
## 只看落子阶段：落好之后的额外横走（_walk_extra）与换乘（_try_adjacent_pivots）不计。
class_name Mod536InwardConvergence
extends RefCounted


class Probe extends RingMapGenerator:
	var rings: Array = []
	var phase := ""
	var depth := 0
	var link_log: Array = []
	var walk_state: int = 0

	func _advance_ring(r: int, steps: int, active: Array[int], paths: Array) -> bool:
		var rec := Mod536InwardConvergence.plan(self, r, steps, active, paths)
		rec["state_in"] = _rng.state
		link_log = []
		phase = "land"
		walk_state = _rng.state
		var ok := super._advance_ring(r, steps, active, paths)
		if phase == "land":
			walk_state = _rng.state     # 失败返回：没走到横走
		phase = ""
		rec["ok"] = ok
		rec["note"] = build_note if not ok else ""
		rec["links"] = link_log.duplicate()
		rec["state_land"] = walk_state
		rec["after"] = []
		for i in active:
			rec["after"].append((paths[i] as Array).duplicate())
		rings.append(rec)
		return ok

	func _walk_extra(r: int, active: Array[int], paths: Array, exclusive: bool) -> void:
		if phase == "land":
			walk_state = _rng.state
			phase = "after"
		super._walk_extra(r, active, paths, exclusive)

	func _link(p: int, t: int, protect: bool, may_reroute: bool = true) -> Array[int]:
		depth += 1
		var via := super._link(p, t, protect, may_reroute)
		depth -= 1
		if phase == "land" and depth == 0:
			link_log.append({"p": p, "t": t, "ok": not via.is_empty()})
		return via


## 直达候选（独立写）：向内一环里边长上限之内、槽位偏移不超过 min(route_drift, 边槽上限) + 0.5、不在高危区；按偏移再按 id 排
static func direct(g: RingMapGenerator, from_id: int, to_ring: int) -> Array[int]:
	var out: Array[int] = []
	if to_ring <= 0:
		out.append(RingMapGenerator.CORE_ID)
		return out
	var cfg := g._cfg
	if to_ring > cfg.ring_count():
		return out
	var reach := float(mini(cfg.route_drift, cfg.edge_max_slot_offset)) + 0.5
	var rows: Array = []
	for id in g._graph.node_ids():
		var n := g._graph.get_node(id)
		if int(n.layout.get("ring", -1)) != to_ring:
			continue
		if not RingMapGenerator.edge_within_limit(g._graph, from_id, id, cfg.edge_max_ring_offset, cfg.edge_max_slot_offset):
			continue
		var off := RingMapGenerator.slot_offset(g._graph, from_id, id)
		if off <= reach and n.zone == 0:
			rows.append([off, id])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for row in rows:
		out.append(int(row[1]))
	return out


## 下一个有点的槽（独立写：往 dir 方向最多跨 tangential_span_max 格、不超过一圈）
static func next_slot(g: RingMapGenerator, r: int, slot: int, dir: int) -> int:
	var slots := maxi(1, g._cfg.slots_for_ring(r))
	var map: Dictionary = g._ring_slots[r]
	for k in range(1, mini(slots - 1, g._cfg.tangential_span_max + 1) + 1):
		var s := posmod(slot + dir * k, slots)
		if map.has(s):
			return s
	return -1


## 一条路线这一环的落槽：直达或向 +1 / −1 两边绕行，各边记长度与截断原因
static func approach(g: RingMapGenerator, from_id: int, to_ring: int) -> Dictionary:
	var d := direct(g, from_id, to_ring)
	var res := {"from": from_id, "direct": d, "sides": [], "walk": [] as Array[int], "cands": d, "kind": "直达" if not d.is_empty() else ""}
	if not d.is_empty():
		return res
	var node := g._graph.get_node(from_id)
	var r := int(node.layout["ring"])
	var slots := maxi(1, g._cfg.slots_for_ring(r))
	var map: Dictionary = g._ring_slots[r]
	for dir in [1, -1]:
		var walk: Array[int] = []
		var slot := int(node.layout["order"])
		var side := {"dir": dir, "len": -1, "stop": "", "cands": [] as Array[int], "walk": walk}
		for _k in slots:
			slot = next_slot(g, r, slot, dir)
			if slot < 0:
				side["stop"] = "空白"
				break
			var id := int(map[slot])
			if g._graph.get_node(id).zone != 0:
				side["stop"] = "高危区"
				break
			if g._protected_nodes.has(id):
				side["stop"] = "别的路线"
				break
			walk.append(id)
			var c := direct(g, id, to_ring)
			if not c.is_empty():
				side["len"] = walk.size()
				side["cands"] = c
				break
		(res["sides"] as Array).append(side)
	var best: Dictionary = {}
	for side in res["sides"]:
		if int(side["len"]) > 0 and (best.is_empty() or int(side["len"]) < int(best["len"])):
			best = side
	if not best.is_empty():
		res["walk"] = best["walk"]
		res["cands"] = best["cands"]
		var s0: Dictionary = res["sides"][0]
		var s1: Dictionary = res["sides"][1]
		res["kind"] = "两侧等长绕行" if int(s0["len"]) > 0 and int(s0["len"]) == int(s1["len"]) else "绕行"
	else:
		res["kind"] = "无落槽"
	return res


static func ring_dist(a: int, b: int, slots: int) -> int:
	var f := posmod(a - b, slots)
	return mini(f, slots - f)


static func far(g: RingMapGenerator, ids: Array, taken: Array, need: int, slots: int) -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		var s := int(g._graph.get_node(int(id)).layout["order"])
		var ok := true
		for o in taken:
			if ring_dist(s, int(o), slots) < need:
				ok = false
				break
		if ok:
			out.append(int(id))
	return out


## 落子之前的独立推算（不碰真实随机数）：每条路线的落槽、挑选次序、间距；对照宿主 _approach
static func plan(g: RingMapGenerator, r: int, steps: int, active: Array[int], paths: Array) -> Dictionary:
	var rec := {"r": r, "steps": steps, "active": active.duplicate(), "routes": {}, "order": [], "approach_diffs": []}
	if r == 0:
		rec["exclusive"] = false
		rec["need"] = 0
		return rec
	var slots := maxi(1, g._cfg.slots_for_ring(r))
	var outer_slots := maxi(1, g._cfg.slots_for_ring(g._cfg.ring_count()))
	var exclusive := steps < g._cfg.converge_after_ring
	rec["exclusive"] = exclusive
	rec["need"] = maxi(1, floori(float(g._cfg.entry_min_gap) * float(slots) / float(outer_slots))) if exclusive else 0
	rec["slots"] = slots
	for i in active:
		var from: int = (paths[i] as Array)[-1]
		var mine := approach(g, from, r)
		var real := g._approach(from, r)
		if (real["cands"] as Array) != (mine["cands"] as Array) or (real["walk"] as Array) != (mine["walk"] as Array):
			(rec["approach_diffs"] as Array).append("路线 %d：宿主 %s / 独立 %s" % [i, str(real), str({"walk": mine["walk"], "cands": mine["cands"]})])
		rec["routes"][i] = mine
	var order: Array = active.duplicate()
	order.sort_custom(func(a: int, b: int) -> bool:
		var ca := (rec["routes"][a]["cands"] as Array).size()
		var cb := (rec["routes"][b]["cands"] as Array).size()
		return ca < cb or (ca == cb and a < b))
	rec["order"] = order
	return rec


## 用真实落子的 _link 序列重放这一环：每条路线的池、退让、洗牌后的尝试次序、实际落点；随机数只被洗牌消耗
static func judge(g: RingMapGenerator, rec: Dictionary, paths_before: Dictionary) -> Dictionary:
	var diffs: Array[String] = []
	var rows: Array = []
	if int(rec["r"]) == 0:
		return {"rows": rows, "diffs": diffs, "merged": []}
	var slots := int(rec["slots"])
	var need := int(rec["need"])
	var exclusive := bool(rec["exclusive"])
	var rng := RandomNumberGenerator.new()
	rng.state = int(rec["state_in"])
	var links: Array = rec["links"]
	var li := 0
	var taken: Array = []
	var landed := {}
	var fail := ""
	for i in rec["order"]:
		var a: Dictionary = rec["routes"][i]
		var options: Array = a["cands"]
		var row := {"route": i, "kind": a["kind"], "cands": options.size(), "walk": (a["walk"] as Array).size(), "pool": 0, "fallback": false, "tries": [], "landed": -1, "attempts": 0}
		rows.append(row)
		if options.is_empty():
			fail = "路线走到第 %d 环没有落点：沿着外面那环怎么挪，正对着的都是空白区" % int(rec["r"])
			break
		var pool := far(g, options, taken, need, slots)
		if pool.is_empty() and need > 1:
			pool = far(g, options, taken, 1, slots)
			row["fallback"] = true
		if pool.is_empty():
			if exclusive:
				fail = "路线走到第 %d 环挤不开：合流之前的几环里落点全被别的路线占了" % int(rec["r"])
				row["squeezed"] = true
				break
			pool = []
			pool.assign(options)
			row["merge_pool"] = true
		row["pool"] = pool.size()
		var tries: Array = MapRng.shuffled(pool, rng)
		if not exclusive:
			for o in options:
				if not tries.has(o):
					tries.append(o)
		row["tries"] = tries
		var got := -1
		for t in tries:
			if li >= links.size():
				break
			var lk: Dictionary = links[li]
			if int(lk["t"]) != int(t):
				diffs.append("路线 %d：第 %d 次尝试宿主连 %d，推算 %d" % [i, int(row["attempts"]) + 1, int(lk["t"]), int(t)])
				break
			li += 1
			row["attempts"] = int(row["attempts"]) + 1
			if bool(lk["ok"]):
				got = int(t)
				break
		if got < 0:
			fail = "路线走到第 %d 环，每个落点都会和别的路交叉" % int(rec["r"])
			break
		row["landed"] = got
		landed[i] = got
		taken.append(int(g._graph.get_node(got).layout["order"]))
	if li != links.size():
		diffs.append("宿主多连了 %d 次" % (links.size() - li))
	if fail != String(rec["note"]):
		diffs.append("说明「%s」/「%s」" % [fail, rec["note"]])
	if rng.state != int(rec["state_land"]):
		diffs.append("落子阶段随机数消耗不同")
	if not (rec["approach_diffs"] as Array).is_empty():
		diffs.append_array(rec["approach_diffs"])
	var merged: Array = []
	for i in landed:
		for j in paths_before:
			if j != i and (paths_before[j] as Array).has(landed[i]):
				merged.append([i, j, landed[i], "进别的路线已有点"])
		for j in landed:
			if j > i and landed[j] == landed[i]:
				merged.append([i, j, landed[i], "同环同落点"])
	return {"rows": rows, "diffs": diffs, "merged": merged}


## 跑一整张图：每环落子对照 + 末尾入口到核心可达
static func run(cfg: RingMapConfig, p_seed: int) -> Dictionary:
	var g := Probe.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var graph := g.build(cfg, rng)
	var out := {"seed": p_seed, "built": graph != null, "note": g.build_note, "rings": [], "diffs": [] as Array[String], "first_fail": "", "reach": {}}
	# 每环落子前的路线快照：从下一环记录里的 after 倒推不行（横走改了路线），按记录顺序取上一环的 after
	var prev := {}
	for rec in g.rings:
		var j := judge(g, rec, prev)
		(out["rings"] as Array).append({"rec": rec, "judge": j})
		for dline in j["diffs"]:
			(out["diffs"] as Array).append("第 %d 环：%s" % [int(rec["r"]), dline])
		if not bool(rec["ok"]) and out["first_fail"] == "":
			out["first_fail"] = "第 %d 环：%s" % [int(rec["r"]), rec["note"]]
		prev = {}
		for k in (rec["active"] as Array).size():
			prev[rec["active"][k]] = rec["after"][k]
	if graph != null:
		for e in graph.entry_ids:
			out["reach"][e] = MapNavigator.distance_map(graph, e).has(RingMapGenerator.CORE_ID)
	return out


## 小图对照：在造好的图上（高危区与路线保护都已就位），再把第 [param r] 环随机一段标成高危区，
## 对每个第 r+1 环的点比较独立落槽与宿主 _approach。返回 {n, diffs, kinds, stops}
static func detour_scan(g: RingMapGenerator, extra_zone: int, p_seed: int) -> Dictionary:
	var out := {"n": 0, "diffs": [] as Array[String], "kinds": {}, "stops": {}}
	var local := RandomNumberGenerator.new()
	local.seed = p_seed
	var saved := {}
	for r in range(1, g._cfg.ring_count()):
		var ids: Array = []
		for id in g._graph.node_ids():
			if int(g._graph.get_node(id).layout.get("ring", -1)) == r:
				ids.append(id)
		ids.sort_custom(func(a: int, b: int) -> bool: return int(g._graph.get_node(a).layout["order"]) < int(g._graph.get_node(b).layout["order"]))
		if extra_zone > 0 and not ids.is_empty():
			var start := local.randi_range(0, ids.size() - 1)
			for k in mini(extra_zone, ids.size()):
				var n := g._graph.get_node(int(ids[(start + k) % ids.size()]))
				if n.zone == 0:
					saved[n.id] = 0
					n.zone = 99
		for id in g._graph.node_ids():
			var n := g._graph.get_node(id)
			if int(n.layout.get("ring", -1)) != r + 1:
				continue
			out["n"] += 1
			var mine := approach(g, id, r)
			var real := g._approach(id, r)
			if (real["cands"] as Array) != (mine["cands"] as Array) or (real["walk"] as Array) != (mine["walk"] as Array):
				(out["diffs"] as Array).append("点 %d → 第 %d 环：宿主 %s / 独立 %s" % [id, r, str(real), str({"walk": mine["walk"], "cands": mine["cands"]})])
			out["kinds"][mine["kind"]] = int(out["kinds"].get(mine["kind"], 0)) + 1
			for s in mine["sides"]:
				if String(s["stop"]) != "":
					out["stops"][s["stop"]] = int(out["stops"].get(s["stop"], 0)) + 1
	for id in saved:
		g._graph.get_node(int(id)).zone = 0
	return out
