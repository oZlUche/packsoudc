## MOD-542：路线长度预算与实际横走步数的核查探针。
##
## 继承环图生成器，不改任何决定，在三处钩子前后记账：
## 1. [method _schedule_extra_steps]：本卡自己按「环数 ×（路线长度系数 - 1）四舍五入」算总步数，核对每一步落的环在
##    [最低环, 最外环] 之内、合计相等，并记下每条路线的各环预算；
## 2. [method _walk_extra]：调原方法之前，本卡拿一份同状态的随机流副本，自己按「先随机方向、走不动换反向、两边都不行就停」
##    把每条路线这一环要走的点推一遍（未占用、不在高危区、离别的路线够远、挪过去还能向内走；第 1 环不查向内），
##    再与原方法实际追加的点、随机流用到哪里逐一比；
## 3. [method _approach] 与骨架里的 [method _link]：正对空白区被迫横挪、连线借道多出来的点单列（不算预算）。
## 生成后 [method audit] 把每一步横走的边对到最终图上：边还在、有保护键。
class_name Mod542WalkGen
extends RingMapGenerator

## 每条路线的预算：[{route, lowest, outer, total, plan: {环 -> 步数}, want_total, bad}]
var budgets: Array = []
## 每次横走（每环、每条路线一行）：{ring, route, budget, skipped, dir, taken: [id], unspent, reversed, stop: {方向 -> 原因}, want, bad}
var walks: Array = []
## 被迫横挪：{ring, route?, from, walk: [id]}
var detours: Array = []
## 借道：{from, to, via: [id]}
var borrows: Array = []
## 本卡自己推的与实际不一致
var mismatches: Array[String] = []
var _in_skeleton := false


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	budgets = []
	walks = []
	detours = []
	borrows = []
	mismatches = []
	return super.build(cfg, rng)


func _lay_skeleton() -> bool:
	_in_skeleton = true
	var ok := super._lay_skeleton()
	_in_skeleton = false
	return ok


func _schedule_extra_steps(outer: int, lowest: int = 1) -> Dictionary:
	var out := super._schedule_extra_steps(outer, lowest)
	var want := maxi(0, roundi(float(outer) * (_cfg.route_length_factor - 1.0)))
	var total := 0
	var bad := ""
	for r in out:
		total += int(out[r])
		if int(r) < mini(lowest, outer) or int(r) > outer:
			bad += "第 %d 环不在 [%d, %d]；" % [int(r), mini(lowest, outer), outer]
	if total != want:
		bad += "合计 %d，应为 %d；" % [total, want]
	if bad != "":
		mismatches.append("路线 %d 预算：%s" % [budgets.size(), bad])
	budgets.append({"route": budgets.size(), "lowest": lowest, "outer": outer, "total": total, "plan": out.duplicate(),
		"want_total": want, "bad": bad})
	return out


## 本卡自己的同环下一个有点的槽（tangential_span_max 个空槽之内），没有 -1
func own_next(r: int, slot: int, dir: int) -> int:
	var slots := maxi(1, _cfg.slots_for_ring(r))
	var map: Dictionary = _ring_slots[r]
	for k in range(1, mini(slots - 1, _cfg.tangential_span_max + 1) + 1):
		var s := posmod(slot + dir * k, slots)
		if map.has(s):
			return s
	return -1


static func own_dist(a: int, b: int, slots: int) -> int:
	var f := posmod(a - b, slots)
	return mini(f, slots - f)


func _walk_extra(r: int, active: Array[int], paths: Array, exclusive: bool) -> void:
	if r < 1:
		super._walk_extra(r, active, paths, exclusive)
		return
	var slots := maxi(1, _cfg.slots_for_ring(r))
	var outer_slots := maxi(1, _cfg.slots_for_ring(_cfg.ring_count()))
	var need := maxi(1, floori(float(_cfg.entry_min_gap) * float(slots) / float(outer_slots))) if exclusive else 1
	var map: Dictionary = _ring_slots[r]
	var clone := RandomNumberGenerator.new()
	clone.seed = _rng.seed
	clone.state = _rng.state
	var sim_paths: Array = []
	for p in paths:
		sim_paths.append((p as Array).duplicate())
	var sim_protected := _protected_nodes.duplicate()
	# 这一环里先走的路线刚刚走出来的点 / 槽位：后走的路线被它们挡住 = 先后抢点
	var fresh_ids := {}
	var fresh_slots := {}
	var rows: Array = []
	for i in active:
		var budget := int((_extra_steps[i] as Dictionary).get(r, 0))
		var row := {"ring": r, "route": i, "budget": budget, "skipped": "", "dir": 0, "want": [], "taken": [], "unspent": 0,
			"reversed": false, "stop": {}, "need": need, "bad": "", "before": (paths[i] as Array).size()}
		rows.append(row)
		if budget <= 0:
			row.skipped = "no_budget"
			continue
		var path: Array = sim_paths[i]
		if int(_graph.get_node(int(path[-1])).layout.get("ring", -1)) != r:
			row.skipped = "head_off_ring"
			row.unspent = budget
			continue
		var others: Array[int] = []
		for j in active:
			if j == i:
				continue
			for id in (sim_paths[j] as Array):
				var n := _graph.get_node(int(id))
				if int(n.layout.get("ring", -1)) == r:
					others.append(int(n.layout["order"]))
		var dir := 1 if clone.randf() < 0.5 else -1
		row.dir = dir
		var first_dir := dir
		for k in budget:
			var moved := false
			var why := {}
			for d in [dir, -dir]:
				var slot := own_next(r, int(_graph.get_node(int(path[-1])).layout["order"]), d)
				var reason := ""
				if slot < 0:
					reason = "no_next"
				else:
					var id := int(map[slot])
					if sim_protected.has(id):
						reason = "taken_fresh" if fresh_ids.has(id) else "taken"
					elif _graph.get_node(id).zone != 0:
						reason = "zone"
					else:
						for o in others:
							if own_dist(slot, o, slots) < need:
								reason = "too_close_fresh" if fresh_slots.has(o) else "too_close"
								break
					if reason == "" and r > 1 and _inward_candidates(id, r - 1).is_empty():
						reason = "dead_end"
					if reason == "":
						sim_protected[id] = true
						fresh_ids[id] = true
						fresh_slots[slot] = true
						path.append(id)
						row.want.append(id)
						if d != first_dir:
							row.reversed = true
						dir = d
						moved = true
						break
				why["+" if d > 0 else "-"] = reason
			if not moved:
				row.stop = why
				row.unspent = budget - k
				break
	var state_want := clone.state
	super._walk_extra(r, active, paths, exclusive)
	for row in rows:
		var got: Array = (paths[row.route] as Array).slice(int(row.before))
		row.taken = got
		if str(got) != str(row.want):
			row.bad = "期望 %s 实际 %s" % [row.want, got]
			mismatches.append("第 %d 环路线 %d 横走：%s" % [r, row.route, row.bad])
	if _rng.state != state_want:
		mismatches.append("第 %d 环横走：随机流用量与本卡推算不一致" % r)
	walks.append_array(rows)


func _approach(from_id: int, to_ring: int) -> Dictionary:
	var res := super._approach(from_id, to_ring)
	if _in_skeleton and not (res["walk"] as Array).is_empty():
		detours.append({"ring": int(_graph.get_node(from_id).layout.get("ring", -1)), "from": from_id,
			"walk": (res["walk"] as Array).duplicate(), "cands": (res["cands"] as Array).size()})
	return res


func _link(p: int, t: int, protect: bool, may_reroute: bool = true) -> Array[int]:
	var via := super._link(p, t, protect, may_reroute)
	if _in_skeleton and protect and via.size() > 1:
		borrows.append({"from": p, "to": t, "via": via.duplicate()})
	return via


## 生成后：每一步横走的边最终都在图上、都有保护键；路线上的点按来源分：落点 / 预算横走 / 被迫横挪 / 借道 / 出口弧
func audit(g: MapGraph) -> Array[String]:
	var out: Array[String] = []
	if g == null:
		out.append("没有图")
		return out
	for row in walks:
		var ids: Array = row.taken
		if ids.is_empty():
			continue
		var route: Array = g.routes[int(row.route)]["node_ids"]
		var at := route.find(ids[0])
		if at <= 0:
			out.append("第 %d 环路线 %d 横走的点不在路线上" % [row.ring, row.route])
			continue
		var prev := int(route[at - 1])
		for id in ids:
			if g.edge_between(prev, int(id)) == null:
				out.append("第 %d 环路线 %d 横走边 %d-%d 最终不在图上" % [row.ring, row.route, prev, id])
			if not _protected_edges.has(MapJunctions.edge_key(prev, int(id))):
				out.append("第 %d 环路线 %d 横走边 %d-%d 没有保护键" % [row.ring, row.route, prev, id])
			prev = int(id)
	return out


## 每条路线的步数账：{route, rings: 经过几环, budget, walked, unspent, detour, borrow, exit, nodes}
func ledger(g: MapGraph) -> Array:
	var out: Array = []
	for i in g.routes.size():
		var ids: Array = g.routes[i]["node_ids"]
		var walked := 0
		var unspent := 0
		for row in walks:
			if int(row.route) == i:
				walked += (row.taken as Array).size()
				unspent += int(row.unspent)
		var detour := 0
		var borrow := 0
		var id_set := {}
		for id in ids:
			id_set[int(id)] = true
		for d in detours:
			if id_set.has(int((d.walk as Array)[0])) and id_set.has(int(d.from)):
				detour += (d.walk as Array).size()
		for b in borrows:
			if id_set.has(int(b.from)) and id_set.has(int(b.to)):
				borrow += (b.via as Array).size() - 1
		var budget := int(budgets[i].total) if i < budgets.size() else 0
		var exit := (g.routes[i].get("exit_ids", []) as Array).size()
		out.append({"route": i, "budget": budget, "walked": walked, "unspent": unspent, "detour": detour, "borrow": borrow,
			"nodes": ids.size(), "exit_tail": exit})
	return out
