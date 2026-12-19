## MOD-524：环图路线换道窗口和受保护弧段的核查探针。
##
## 继承环图生成器，只在三处钩子前后记账、不改任何决定：
## 1. 每环落子后的相邻换道（[method _try_adjacent_pivots]）：先按本卡自己的读法算出「这一环该合流 / 该直连 / 该跳过」，
##    再让原方法跑，比对实际多出来的完成键与 pivot_links；
## 2. 去撤离点路线的出口弧（[method _lay_exit_arc]）：只记它顺手标掉了哪些换道（撤离点不计入换道对照）；
## 3. 兜底换乘弧（[method _lay_pivots]）：本卡自己找两条路线在安排环上的槽位、自己走弧，再与实际 pivot_arcs 比对。
## 生成结束后 [method audit] 把记下的直连和弧段逐环对到最终图上：边还在不在、保护键有没有、弧上的点有没有保护。
##
## 只读：不改配置，不写文件；随机数只走生成器自己那一路（钩子里不抽随机）。
class_name Mod524PivotGen
extends RingMapGenerator

## 每环一次相邻换道的记录：{ring, rows: [{pair, k, pivot, offset, a, b, sa, sb, kind, wrap, edge_before, cands}], bad}
var adj_log: Array = []
## 出口弧标掉的换道：{route, ring, keys}
var exit_log: Array = []
## 兜底弧：{pair, k, ring, slot_a, slot_b, kind, wrap, node_ids, existed, bad}
var arc_log: Array = []
## 调过相邻换道的环
var tried_rings: Array[int] = []
## 安排的换乘环（按 k）
var schedule: Array[int] = []
## 本卡自己的期望与实际不一致之处
var mismatches: Array[String] = []


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	adj_log = []
	exit_log = []
	arc_log = []
	tried_rings = []
	schedule = []
	mismatches = []
	var g := super.build(cfg, rng)
	if g != null:
		schedule = _pivot_rings.duplicate()
	return g


## 路线对：两条路线一对，多于两条首尾相接（本卡自己写一份，不调 RingSpec）
static func pairs_of(n: int) -> Array:
	if n == 2:
		return [[0, 1]]
	var out: Array = []
	if n > 2:
		for i in n:
			out.append([i, (i + 1) % n])
	return out


## 第 r 环上 slot 朝 dir 走、在 tangential_span_max 个空槽之内碰到的下一个有点的槽位；没有返回 -1
func own_next(r: int, slot: int, dir: int) -> int:
	var slots := maxi(1, _cfg.slots_for_ring(r))
	var map: Dictionary = _ring_slots[r]
	var reach := mini(slots - 1, _cfg.tangential_span_max + 1)
	var k := 1
	while k <= reach:
		var s := posmod(slot + dir * k, slots)
		if map.has(s):
			return s
		k += 1
	return -1


## 从 sa 一步走到 sb 时是否跨过 0 号槽
static func step_wraps(sa: int, sb: int, dir: int) -> bool:
	return sb < sa if dir > 0 else sb > sa


func _try_adjacent_pivots(r: int, active: Array[int], paths: Array) -> void:
	tried_rings.append(r)
	var done_before := _pivot_done.duplicate()
	var links_before := (_graph.layout_meta["pivot_links"] as Array).size()
	var rows: Array = []
	var want_keys: Array[String] = []
	var want_links: Array = []
	for pair in pairs_of(paths.size()):
		var i := int(pair[0])
		var j := int(pair[1])
		if not active.has(i) or not active.has(j):
			continue
		var cands := 0
		for k in _pivot_rings.size():
			if not done_before.has("%d:%d:%d" % [i, j, k]) and absi(r - _pivot_rings[k]) <= _cfg.pivot_window:
				cands += 1
		for k in _pivot_rings.size():
			var key := "%d:%d:%d" % [i, j, k]
			if done_before.has(key) or absi(r - _pivot_rings[k]) > _cfg.pivot_window:
				continue
			var a: int = (paths[i] as Array)[-1]
			var b: int = (paths[j] as Array)[-1]
			var row := {"pair": [i, j], "k": k, "pivot": _pivot_rings[k], "offset": r - _pivot_rings[k],
				"a": a, "b": b, "cands": cands, "kind": "", "wrap": false, "edge_before": false, "core": a == CORE_ID}
			if a == b:
				row.kind = "merge"
			else:
				var sa := int(_graph.get_node(a).layout["order"])
				var sb := int(_graph.get_node(b).layout["order"])
				row.sa = sa
				row.sb = sb
				var dir := 0
				if own_next(r, sa, 1) == sb:
					dir = 1
				elif own_next(r, sa, -1) == sb:
					dir = -1
				if dir == 0:
					row.kind = "apart"
					rows.append(row)
					continue
				row.kind = "link"
				row.wrap = step_wraps(sa, sb, dir)
				row.edge_before = _graph.edge_between(a, b) != null
				want_links.append([mini(a, b), maxi(a, b), i, j])
			want_keys.append(key)
			rows.append(row)
			break
	super._try_adjacent_pivots(r, active, paths)
	var got_keys: Array[String] = []
	for key in _pivot_done:
		if not done_before.has(key):
			got_keys.append(str(key))
	var got_links := (_graph.layout_meta["pivot_links"] as Array).slice(links_before)
	var bad := ""
	want_keys.sort()
	got_keys.sort()
	if want_keys != got_keys:
		bad += "完成键 期望 %s 实际 %s；" % [want_keys, got_keys]
	if want_links != got_links:
		bad += "直连 期望 %s 实际 %s；" % [want_links, got_links]
	if bad != "":
		mismatches.append("第 %d 环相邻换道：%s" % [r, bad])
	# 同一环上一个点被几对共用
	var uses := {}
	for row in rows:
		if row.kind == "merge" or row.kind == "link":
			for id in [row.a, row.b]:
				uses[id] = int(uses.get(id, 0)) + 1
	for row in rows:
		row.shared = int(uses.get(row.a, 0)) > 1 or int(uses.get(row.b, 0)) > 1
	adj_log.append({"ring": r, "rows": rows, "bad": bad})


func _lay_exit_arc(i: int, r: int, paths: Array) -> void:
	var before := _pivot_done.duplicate()
	super._lay_exit_arc(i, r, paths)
	var keys: Array[String] = []
	for key in _pivot_done:
		if not before.has(key):
			keys.append(str(key))
	keys.sort()
	exit_log.append({"route": i, "ring": r, "keys": keys})


## 路线在第 r 环上的第一个槽位（本卡自己沿 node_ids 找）；不在这一环返回 -1
func own_slot(route: Dictionary, r: int) -> int:
	for id in (route["node_ids"] as Array):
		var n := _graph.get_node(int(id))
		if n != null and int(n.layout.get("ring", -1)) == r:
			return int(n.layout["order"])
	return -1


## 沿第 r 环从 sa 朝 dir 走到 sb 经过的点；断了（空白区、高危区）返回空
func own_walk(r: int, sa: int, sb: int, dir: int) -> Array[int]:
	var map: Dictionary = _ring_slots[r]
	var out: Array[int] = [int(map[sa])]
	var slot := sa
	for _n in map.size() + 1:
		if slot == sb:
			return out
		slot = own_next(r, slot, dir)
		if slot < 0 or _graph.get_node(int(map[slot])).zone != 0:
			return [] as Array[int]
		out.append(int(map[slot]))
	return out if slot == sb else [] as Array[int]


func _lay_pivots() -> void:
	var before := (_graph.layout_meta["pivot_arcs"] as Array).size()
	var plans: Array = []
	var routes := _graph.routes
	for pair in pairs_of(routes.size()):
		for k in _pivot_rings.size():
			if _pivot_done.has("%d:%d:%d" % [pair[0], pair[1], k]):
				continue
			var r := _pivot_rings[k]
			var sa := own_slot(routes[int(pair[0])], r)
			var sb := own_slot(routes[int(pair[1])], r)
			var plan := {"pair": pair, "k": k, "ring": r, "slot_a": sa, "slot_b": sb, "kind": "", "wrap": false,
				"node_ids": [] as Array[int], "existed": false, "bad": ""}
			if sa < 0 or sb < 0:
				plan.kind = "no_slot"
			elif sa == sb:
				plan.kind = "same_cell"
			else:
				var slots := maxi(1, _cfg.slots_for_ring(r))
				var fwd := posmod(sb - sa, slots)
				var dir := 1 if fwd <= slots - fwd else -1
				var path := own_walk(r, sa, sb, dir)
				plan.kind = "arc"
				if path.is_empty():
					dir = -dir
					path = own_walk(r, sa, sb, dir)
					plan.kind = "long_arc"
				if path.is_empty():
					plan.kind = "fell_through"
				else:
					plan.node_ids = path
					plan.wrap = (dir > 0 and sb < sa) or (dir < 0 and sb > sa)
					var all_there := true
					for n in range(1, path.size()):
						if _graph.edge_between(path[n - 1], path[n]) == null:
							all_there = false
					plan.existed = all_there
			plans.append(plan)
	super._lay_pivots()
	var got := (_graph.layout_meta["pivot_arcs"] as Array).slice(before)
	var at := 0
	for plan in plans:
		if plan.node_ids.is_empty():
			continue
		var want := {"routes": [int(plan.pair[0]), int(plan.pair[1])], "node_ids": plan.node_ids}
		if at >= got.size() or str(got[at]) != str(want):
			plan.bad = "期望 %s 实际 %s" % [want, got[at] if at < got.size() else "无"]
			mismatches.append("第 %d 环兜底弧 %s：%s" % [plan.ring, plan.pair, plan.bad])
		at += 1
	if at != got.size():
		mismatches.append("兜底弧条数 期望 %d 实际 %d" % [at, got.size()])
	arc_log.append_array(plans)


## 生成完成后逐环对最终图：直连边与弧段边还在、保护键在、弧上的点受保护；元数据与记账一致。
## 返回发现的问题（空 = 全对上）
func audit(g: MapGraph) -> Array[String]:
	var out: Array[String] = []
	if g == null:
		out.append("没有图")
		return out
	var links: Array = []
	for step in adj_log:
		for row in step.rows:
			if row.kind != "link":
				continue
			links.append([mini(row.a, row.b), maxi(row.a, row.b), row.pair[0], row.pair[1]])
			if g.edge_between(row.a, row.b) == null:
				out.append("第 %d 环直连 %d-%d 最终不在图上" % [step.ring, row.a, row.b])
			if not _protected_edges.has(MapJunctions.edge_key(row.a, row.b)):
				out.append("第 %d 环直连 %d-%d 没有保护键" % [step.ring, row.a, row.b])
	if str(links) != str(g.layout_meta.get("pivot_links", [])):
		out.append("pivot_links 与记账不一致")
	var arcs := 0
	for plan in arc_log:
		var ids: Array = plan.node_ids
		if ids.is_empty():
			continue
		arcs += 1
		for n in ids.size():
			if not _protected_nodes.has(int(ids[n])):
				out.append("第 %d 环兜底弧上的点 %d 没有保护" % [plan.ring, ids[n]])
			if n > 0:
				if g.edge_between(int(ids[n - 1]), int(ids[n])) == null:
					out.append("第 %d 环兜底弧 %d-%d 最终不在图上" % [plan.ring, ids[n - 1], ids[n]])
				if not _protected_edges.has(MapJunctions.edge_key(int(ids[n - 1]), int(ids[n]))):
					out.append("第 %d 环兜底弧 %d-%d 没有保护键" % [plan.ring, ids[n - 1], ids[n]])
	var all_arcs := (g.layout_meta.get("pivot_arcs", []) as Array).size()
	if all_arcs < arcs:
		out.append("pivot_arcs 少于兜底弧记账")
	return out


## 每个（路线对，第 k 次换乘）最终怎么落的：merge / link / exit / arc / long_arc / fell_through / no_slot / same_cell / none
func outcomes() -> Dictionary:
	var out := {}
	for step in adj_log:
		for row in step.rows:
			if row.kind == "merge" or row.kind == "link":
				out["%d:%d:%d" % [row.pair[0], row.pair[1], row.k]] = row.kind
	for e in exit_log:
		for key in e.keys:
			var parts := str(key).split(":")
			var a := int(parts[0])
			var b := int(parts[1])
			out.get_or_add("%d:%d:%s" % [mini(a, b), maxi(a, b), parts[2]], "exit")
	for plan in arc_log:
		out["%d:%d:%d" % [plan.pair[0], plan.pair[1], plan.k]] = plan.kind
	return out


## 安排环 ± 窗口里，有哪些环从没调过相邻换道（核心 0 环与最外环在骨架里不调）
func untried_window_rings() -> Array[int]:
	var out: Array[int] = []
	for p in schedule:
		for r in range(p - _cfg.pivot_window, p + _cfg.pivot_window + 1):
			if r >= 0 and r <= _cfg.ring_count() and not tried_rings.has(r) and not out.has(r):
				out.append(r)
	out.sort()
	return out
