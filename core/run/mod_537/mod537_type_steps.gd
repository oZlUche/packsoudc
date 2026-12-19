## MOD-537：环图类型分配里配额、覆盖补位、禁邻改型三步的相互影响。
##
## 继承 [RingTypeAssigner]，不改任何决定，只在步骤前后记账：
## - 每一步结束拍一张「点 → 类型」快照（[member snaps]），本卡自己按环重数类型、对配额，自己逐边查禁邻；
## - 每次改型（[method _put_type]）记一行：哪一步、哪个点、旧类型 → 新类型；改完当场查这个点的每条边有没有成了禁邻、
##   两个类型在这一环的个数有没有出配额（[member puts]）；
## - 每次找替换类型（[method _replacement_type]）记一行：哪一步、哪个点、排除了什么、拿到什么；拿不到时本卡自己数一遍
##   每个候选为什么不行（[member alts]）；
## - 禁邻那一步之前的违规边按边序列出，步后逐条判：改了哪一端、被共点的前一条边顺手解了、两端都固定、两端都找不到替换（[member adj_rows]）。
## 钩子里不抽随机。
class_name Mod537TypeSteps
extends RingTypeAssigner

const STAGES := ["weights", "quota", "coverage", "adjacency", "extracts", "materials", "calibrate"]

## 当前在哪一步
var stage := "pre"
## [{stage, types: {id -> String}}]，第一张是 pre（前置的高危区、路线尽头、商店、喘气处、路线配比都做完之后）
var snaps: Array = []
## [{stage, id, ring, old, new, fix, adj_new: [对面 id], over: [类型]}]
var puts: Array = []
## [{stage, id, exclude, got, why: {类型 -> 原因}}]
var alts: Array = []
## 禁邻步的逐边结论：[{order, a, b, ta, tb, outcome, changed, shared}]
var adj_rows: Array = []
## 配额那一步里「改成原类型」（点本来就是这个类型，什么都没变）的连续次数
var noop_run := 0
## 只在子进程里设：连续空改到 [const STALL_AT] 次时，把卡住的现场以一行 [const MARK] 打出来（循环本身照转，由父进程限时收）
var stall_print := false
const STALL_AT := 2000
const MARK := "MOD537:"


## 本卡自己的禁邻判断（不调 MapNodeTypes）
static func forbidden(pairs: Array, a: String, b: String) -> bool:
	for p in pairs:
		var x := str(p[0])
		var y := str(p[1])
		if (x == a and y == b) or (x == b and y == a):
			return true
	return false


func types_now() -> Dictionary:
	var out := {}
	for id in _g.node_ids():
		out[id] = String(_g.get_node(id).type)
	return out


func _snap(name: String) -> void:
	snaps.append({"stage": name, "types": types_now()})


## 本卡自己数第 r 环某类型个数（不读 _counts）
func own_count(r: int, t: String) -> int:
	var n := 0
	for id in _g.node_ids():
		if int(_g.get_node(id).layout.get("ring", 0)) == r and String(_g.get_node(id).type) == t:
			n += 1
	return n


## 本卡自己读第 r 环的配额 [min, max]，没配返回空
func own_quota(r: int, t: String) -> Array:
	var spec := _cfg.spec_for_ring(r)
	if spec == null or not spec.quota.has(t):
		return []
	return [int(spec.quota[t][0]), int(spec.quota[t][1])]


func _assign_by_weights() -> void:
	_snap("pre")
	stage = "weights"
	super._assign_by_weights()
	_snap(stage)


func _enforce_quota() -> void:
	stage = "quota"
	super._enforce_quota()
	_snap(stage)


func _enforce_coverage() -> void:
	stage = "coverage"
	super._enforce_coverage()
	_snap(stage)


func _enforce_adjacency() -> void:
	stage = "adjacency"
	var before := types_now()
	var bad: Array = []
	for n in _g.edges.size():
		var e := _g.edges[n]
		if forbidden(_cfg.no_adjacent, before[e.from_id], before[e.to_id]):
			bad.append([n, e.from_id, e.to_id])
	var from := puts.size()
	super._enforce_adjacency()
	var changed := {}
	for p in puts.slice(from):
		changed[p.id] = true
	var seen := {}
	for row in bad:
		var a := int(row[1])
		var b := int(row[2])
		var out := {"order": row[0], "a": a, "b": b, "ta": before[a], "tb": before[b], "changed": [], "shared": false}
		for id in [a, b]:
			if changed.has(id):
				out.changed.append(id)
			if seen.has(id):
				out.shared = true
			seen[id] = true
		var now := forbidden(_cfg.no_adjacent, String(_g.get_node(a).type), String(_g.get_node(b).type))
		if not now:
			out.outcome = "changed" if not out.changed.is_empty() else "solved_elsewhere"
		elif _fixed.has(a) and _fixed.has(b):
			out.outcome = "both_fixed"
		else:
			out.outcome = "no_replacement"
		# 改的是哪个：边上那个点在本步被改，但改它的是前面共点的另一条边（本边轮到时已经不违规）
		if not now and not out.changed.is_empty() and out.shared:
			out.outcome = "changed_shared"
		adj_rows.append(out)
	_snap(stage)


func _place_extracts() -> void:
	stage = "extracts"
	super._place_extracts()
	_snap(stage)


func _assign_material_kinds() -> void:
	stage = "materials"
	super._assign_material_kinds()
	_snap(stage)


func _calibrate_routes() -> void:
	stage = "calibrate"
	super._calibrate_routes()
	_snap(stage)
	stage = "done"


func _put_type(id: int, type: StringName, fix: bool) -> void:
	var old := String(_g.get_node(id).type)
	super._put_type(id, type, fix)
	if stage == "pre":
		return
	if old == String(type):
		noop_run += 1
		if noop_run == STALL_AT and stall_print:
			print(MARK + JSON.stringify(stall_scene(id, old)).to_utf8_buffer().hex_encode())
		return
	noop_run = 0
	var r := int(_g.get_node(id).layout.get("ring", 0))
	var row := {"stage": stage, "id": id, "ring": r, "old": old, "new": String(type), "fix": fix, "adj_new": [], "over": []}
	for other in _g.neighbors(id):
		if forbidden(_cfg.no_adjacent, String(type), String(_g.get_node(other).type)):
			row.adj_new.append(other)
	# 只记这次改型「造成」的出界：新类型超了上限、旧类型掉到下限以下
	var qn := own_quota(r, String(type))
	if not qn.is_empty() and own_count(r, String(type)) > int(qn[1]):
		row.over.append("%s %d（%d～%d）" % [String(type), own_count(r, String(type)), qn[0], qn[1]])
	var qo := own_quota(r, old)
	if not qo.is_empty() and own_count(r, old) < int(qo[0]):
		row.over.append("%s %d（%d～%d）" % [old, own_count(r, old), qo[0], qo[1]])
	puts.append(row)


func _replacement_type(id: int, exclude: Array) -> StringName:
	var got := super._replacement_type(id, exclude)
	var row := {"stage": stage, "id": id, "exclude": exclude.duplicate(), "got": String(got), "why": {}}
	if got == &"":
		row.why = why_not(id, exclude)
	alts.append(row)
	return got


## 拿不到替换时，本卡自己逐个候选说为什么不行：fixed / mandatory / quota_new / quota_old / danger / share / adjacent / excluded
func why_not(id: int, exclude: Array) -> Dictionary:
	var out := {}
	var n := _g.get_node(id)
	var r := int(n.layout.get("ring", 0))
	var old := String(n.type)
	var keys := _weights_for(id).keys()
	if keys.is_empty():
		out["(无候选)"] = "no_weight"
		return out
	for k in keys:
		var t := str(k)
		var reasons: Array[String] = []
		if exclude.has(t):
			reasons.append("excluded")
		if _mandatory.has(t):
			reasons.append("mandatory")
		if _fixed.has(id):
			reasons.append("fixed")
		var qn := own_quota(r, t)
		if not qn.is_empty() and own_count(r, t) >= int(qn[1]):
			reasons.append("quota_new")
		var qo := own_quota(r, old)
		if not qo.is_empty() and own_count(r, old) <= int(qo[0]):
			reasons.append("quota_old")
		if n.danger > _cfg.no_haven_in_danger_above and _haven.has(t):
			reasons.append("danger")
		if not _share_allows_leaving(id, old):
			reasons.append("share")
		for other in _g.neighbors(id):
			if forbidden(_cfg.no_adjacent, t, String(_g.get_node(other).type)):
				reasons.append("adjacent")
				break
		out[t] = ",".join(reasons) if not reasons.is_empty() else "ok"
	return out


## 每张快照的本卡重数：{stage, quota_bad: [..], adjacent_bad: [[a, b, ta, tb]], at_limit: 个数, changed: 比上一张改了几个}
func recount() -> Array:
	var out: Array = []
	var prev := {}
	for s in snaps:
		var types: Dictionary = s.types
		var by := {}
		for id in types:
			var key := "%d|%s" % [int(_g.get_node(id).layout.get("ring", 0)), types[id]]
			by[key] = int(by.get(key, 0)) + 1
		var quota_bad: Array[String] = []
		var at_limit := 0
		for r in range(1, _cfg.ring_count() + 1):
			var spec := _cfg.spec_for_ring(r)
			if spec == null:
				continue
			for t in spec.quota:
				var c := int(by.get("%d|%s" % [r, t], 0))
				var lo := int(spec.quota[t][0])
				var hi := int(spec.quota[t][1])
				if c < lo or c > hi:
					quota_bad.append("第 %d 环 %s %d（%d～%d）" % [r, t, c, lo, hi])
				elif c == hi or (lo > 0 and c == lo):
					at_limit += 1
		var adj_bad: Array = []
		for e in _g.edges:
			if forbidden(_cfg.no_adjacent, types[e.from_id], types[e.to_id]):
				adj_bad.append([e.from_id, e.to_id, types[e.from_id], types[e.to_id]])
		var changed := 0
		for id in types:
			if not prev.is_empty() and prev[id] != types[id]:
				changed += 1
		out.append({"stage": s.stage, "quota_bad": quota_bad, "adjacent_bad": adj_bad, "at_limit": at_limit, "changed": changed})
		prev = types
	return out


## 最早让某条禁邻边成立的那一次改型（重新违规的源头）：没有返回空
func first_new_violation() -> Dictionary:
	for p in puts:
		if not (p.adj_new as Array).is_empty():
			return p
	return {}


## 卡住的现场：这一环这个类型的个数、配额，以及「能改成它」的候选各是什么类型
func stall_scene(id: int, t: String) -> Dictionary:
	var r := int(_g.get_node(id).layout.get("ring", 0))
	var pool := {}
	for other in _ring_ids(r):
		if _can_become(other, StringName(t)):
			pool[str(other)] = String(_g.get_node(other).type)
	return {"stage": stage, "ring": r, "type": t, "count": own_count(r, t), "quota": own_quota(r, t), "pool": pool,
		"ring_nodes": _ring_ids(r).size(), "noop": noop_run}
