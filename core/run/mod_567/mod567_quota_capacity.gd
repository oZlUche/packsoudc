## MOD-567：环配额的**只读容量检查**。输入是冻结下来的一环（每个点的类型与不可改的条件、这一环的配额），
## 逐类算还缺几个、最多可用几处；多类抢同一处时用不重复分配（最大流）给出可行样例，或给出不足的类型与它们能用的全部点。
## 只对冻结的约束下结论：禁邻、路线保底占比在分配过程中会变，只列为未决约束，不进结论；也不代替覆盖与验图。
## 可单关：on = false 时什么都不算。纯函数，不碰图与随机流。
##
## 一环的冻结格式：
## {ring, quota: {类型: [下限, 上限]}, haven: [喘气类型], mandatory: [必须型], haven_danger: 高于它不放喘气处,
##  nodes: [{id, type, fixed, danger, absorbed, unresolved: [未决约束…]}]}
class_name Mod567QuotaCapacity
extends RefCounted

const BIG := 1 << 20


## 这个点**静态上**能不能改成 t（照分配器的规矩，去掉会随分配变化的那几条：禁邻、路线占比、配额余量另算）
static func eligible(ring: Dictionary, node: Dictionary, t: String) -> String:
	if bool(node.fixed):
		return "fixed"
	if String(node.type) == t:
		return "same"
	if (ring.mandatory as Array).has(String(node.type)):
		return "mandatory_kept"
	if t == "extract" and ((ring.mandatory as Array).has(String(node.type)) or (ring.haven as Array).has(String(node.type))):
		return "extract_over_mandatory"
	if t == "extract" and int(node.get("zone", 0)) != 0:
		return "extract_in_zone"
	if int(node.danger) > int(ring.haven_danger) and (ring.haven as Array).has(t):
		return "haven_in_danger"
	if bool(node.absorbed) and (ring.mandatory as Array).has(t):
		return "absorbed"
	return ""


static func _lim(ring: Dictionary, t: String) -> Vector2i:
	var q: Dictionary = ring.quota
	if not q.has(t):
		return Vector2i(0, BIG)
	return Vector2i(int(q[t][0]), int(q[t][1]))


## 主检查。返回 {off} 或
## {configured, rows: {类型: {min, max, have, need, over, removable, fixed_over, candidates, alone}}, feasible,
##  upper_ok, sample: {id: 类型}, short: {types, nodes, need, room}, unresolved: [...]}
static func check(ring: Dictionary, on := true) -> Dictionary:
	if not on:
		return {"off": true}
	var q: Dictionary = ring.get("quota", {})
	if q.is_empty():
		return {"off": false, "configured": false, "feasible": true, "upper_ok": true, "rows": {}, "sample": {}, "short": {}, "unresolved": []}
	var nodes: Array = ring.nodes
	var have := {}
	for n in nodes:
		have[String(n.type)] = int(have.get(String(n.type), 0)) + 1
	var types: Array = q.keys().map(func(k): return String(k))
	types.sort()
	var rows := {}
	var upper_ok := true
	for t in types:
		var lim := _lim(ring, t)
		var h := int(have.get(t, 0))
		var fixed_t := 0
		for n in nodes:
			if String(n.type) == t and bool(n.fixed):
				fixed_t += 1
		var over := maxi(0, h - lim.y)
		var removable := h - fixed_t
		# 超了上限：只能改非固定的那几个；固定的就超了，谁也改不动
		var fixed_over := maxi(0, fixed_t - lim.y)
		if fixed_over > 0:
			upper_ok = false
		var cand: Array = []
		for n in nodes:
			if eligible(ring, n, t) == "":
				cand.append(int(n.id))
		rows[t] = {"min": lim.x, "max": lim.y, "have": h, "need": maxi(0, lim.x - mini(h, lim.y)), "over": over,
			"removable": removable, "fixed_over": fixed_over, "candidates": cand, "alone": 0}
	# 每类单独能补几个（别的类不抢）
	for t in types:
		var only := {}
		only[t] = int(rows[t].need)
		rows[t].alone = int(_flow(ring, rows, only).flow)
	var want := {}
	var total := 0
	for t in types:
		if int(rows[t].need) > 0:
			want[t] = int(rows[t].need)
			total += int(rows[t].need)
	var res := _flow(ring, rows, want)
	var unresolved: Array = []
	for n in nodes:
		for u in (n.get("unresolved", []) as Array):
			unresolved.append("%d:%s" % [int(n.id), String(u)])
	return {"off": false, "configured": true, "rows": rows, "feasible": int(res.flow) == total and upper_ok,
		"lower_ok": int(res.flow) == total, "upper_ok": upper_ok, "sample": res.sample, "short": res.short if int(res.flow) < total else {},
		"unresolved": unresolved, "need_total": total, "filled": int(res.flow)}


## 不重复分配：源 → 类型（容量 = 还缺几个）→ 点（能改成它）→ 点自己（容量 1：一个点只能当一个类型）→
## 点原来的类型（容量 = 原类型还能让出几个：有下限的是 有的 - 下限，没下限的不限）→ 汇。
static func _flow(ring: Dictionary, rows: Dictionary, want: Dictionary) -> Dictionary:
	var cap := {}
	var adj := {}
	var add := func(a: String, b: String, c: int) -> void:
		cap[a + ">" + b] = int(cap.get(a + ">" + b, 0)) + c
		if not cap.has(b + ">" + a):
			cap[b + ">" + a] = 0
		if not adj.has(a):
			adj[a] = []
		if not adj.has(b):
			adj[b] = []
		if not (adj[a] as Array).has(b):
			(adj[a] as Array).append(b)
		if not (adj[b] as Array).has(a):
			(adj[b] as Array).append(a)
	var groups := {}
	for t in want:
		add.call("S", "T:" + String(t), int(want[t]))
		for n in ring.nodes:
			if (rows[t].candidates as Array).has(int(n.id)):
				add.call("T:" + String(t), "N:%d" % int(n.id), 1)
	for n in ring.nodes:
		var key := "N:%d" % int(n.id)
		if not adj.has(key):
			continue
		var old := String(n.type)
		add.call(key, "O:" + old, 1)
		groups[old] = true
	for old in groups:
		var spare := BIG
		if rows.has(old):
			# 原类型有配额：让出去之后不能低于下限；本身就缺的一个都让不出
			spare = maxi(0, int(rows[old].have) - int(rows[old].min))
		add.call("O:" + String(old), "Z", spare)
	var flow := 0
	while true:
		var prev := {"S": ""}
		var queue: Array = ["S"]
		var head := 0
		while head < queue.size() and not prev.has("Z"):
			var at: String = queue[head]
			head += 1
			for nb in (adj.get(at, []) as Array):
				if not prev.has(nb) and int(cap[at + ">" + nb]) > 0:
					prev[nb] = at
					queue.append(nb)
		if not prev.has("Z"):
			break
		var v := "Z"
		var push := BIG
		while v != "S":
			push = mini(push, int(cap[String(prev[v]) + ">" + v]))
			v = prev[v]
		v = "Z"
		while v != "S":
			var u: String = prev[v]
			cap[u + ">" + v] = int(cap[u + ">" + v]) - push
			cap[v + ">" + u] = int(cap[v + ">" + u]) + push
			v = u
		flow += push
	# 可行样例：类型 → 点 的边上有流
	var sample := {}
	for t in want:
		for n in ring.nodes:
			var k := "T:%s>N:%d" % [String(t), int(n.id)]
			if cap.has(k) and int(cap["N:%d>T:%s" % [int(n.id), String(t)]]) > 0 and int(cap[k]) == 0:
				sample[int(n.id)] = String(t)
	# 不足：残量图里从源还走得到的类型，和它们能用的全部点（这些点不够分）
	var seen := {"S": true}
	var queue2: Array = ["S"]
	var h2 := 0
	while h2 < queue2.size():
		var at2: String = queue2[h2]
		h2 += 1
		for nb in (adj.get(at2, []) as Array):
			if not seen.has(nb) and int(cap[at2 + ">" + nb]) > 0:
				seen[nb] = true
				queue2.append(nb)
	var short_types: Array = []
	var short_nodes: Array = []
	var short_need := 0
	for k in seen:
		var s := String(k)
		if s.begins_with("T:"):
			short_types.append(s.substr(2))
			short_need += int(want[s.substr(2)])
			for id in (rows[s.substr(2)].candidates as Array):
				if not short_nodes.has(int(id)):
					short_nodes.append(int(id))
	short_types.sort()
	short_nodes.sort()
	# room = 这几类实际补上了几个（= 它们能用的点里真正分得出来的）
	var room := 0
	for k in seen:
		if String(k).begins_with("T:"):
			var t2 := String(k).substr(2)
			room += int(want[t2]) - int(cap["S>T:" + t2])
	return {"flow": flow, "sample": sample, "short": {"types": short_types, "nodes": short_nodes, "need": short_need, "room": room}}


## 全部列举对照：每个点要么留着，要么改成某个还缺的类型（静态能改的才行），点不重复用，原类型不低于下限。
## 返回最多能补几个（与 need 总数比就知道够不够）。点多了会爆，只给小图用。
static func brute(ring: Dictionary) -> int:
	var res := check(ring)
	if not bool(res.configured):
		return 0
	var rows: Dictionary = res.rows
	var needy: Array = []
	for t in rows:
		if int(rows[t].need) > 0:
			needy.append(String(t))
	needy.sort()
	var nodes: Array = ring.nodes
	var best := [0]
	var pick: Array = []
	pick.resize(nodes.size())
	_brute_at(ring, rows, needy, nodes, 0, pick, best)
	return int(best[0])


static func _brute_at(ring: Dictionary, rows: Dictionary, needy: Array, nodes: Array, i: int, pick: Array, best: Array) -> void:
	if i == nodes.size():
		var got := {}
		var lost := {}
		for k in nodes.size():
			if pick[k] != null:
				got[pick[k]] = int(got.get(pick[k], 0)) + 1
				var old := String(nodes[k].type)
				lost[old] = int(lost.get(old, 0)) + 1
		for old in lost:
			if rows.has(old) and int(rows[old].have) - int(lost[old]) < int(rows[old].min):
				return
		var filled := 0
		for t in got:
			filled += mini(int(got[t]), int(rows[t].need))
		best[0] = maxi(int(best[0]), filled)
		return
	pick[i] = null
	_brute_at(ring, rows, needy, nodes, i + 1, pick, best)
	for t in needy:
		if (rows[t].candidates as Array).has(int(nodes[i].id)):
			pick[i] = t
			_brute_at(ring, rows, needy, nodes, i + 1, pick, best)
	pick[i] = null
