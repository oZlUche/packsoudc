## MOD-624：从补缺前一刻出发，问某一环缺的类型能不能补齐。
## 序列：一步改一个点、每步都问 _can_become（开关决定放宽哪条），深搜到这一环的配额全部落在 [下限, 上限]；
## 终态：不管先后，只看最后那一份类型 —— 改的点各自能改（固定、必须型、撤离、高危、吸收）、改完不撞禁止相邻、
## 经过的路线 min_share 守得住、整环配额满足。两种都带预算，用完记「预算耗尽」。
## 四种做法：原样 / 只放宽占比 / 只放宽必须型 / 两样都放宽。分类按这四种的结果组合给出。
class_name Mod624Witness
extends RefCounted

const VARIANTS := ["原样", "只放宽占比", "只放宽必须型", "都放宽"]
const FOUND := "有"
const NONE := "无"
const OUT := "预算耗尽"


static func set_variant(typ: Mod624Typer, v: String) -> void:
	typ.relax_share = v == "只放宽占比" or v == "都放宽"
	typ.relax_mandatory = v == "只放宽必须型" or v == "都放宽"


## 把第 r 环恢复成补缺前的类型（计数跟着回去）
static func restore(typ: Mod624Typer, _r: int, types: Dictionary) -> void:
	for id in types:
		if typ.graph().get_node(int(id)).type != types[id]:
			typ.put(int(id), types[id])


static func quota_types(typ: Mod624Typer, r: int) -> Array:
	var spec := typ.config().spec_for_ring(r)
	if spec == null:
		return []
	var ks: Array = spec.quota.keys().map(func(k): return String(k))
	ks.sort()
	return ks


static func quota_met(typ: Mod624Typer, r: int) -> bool:
	for t in quota_types(typ, r):
		var lim := typ.quota_of(r, t)
		var n := typ.count_in(r, t)
		if n < lim.x or n > lim.y:
			return false
	return true


static func deficits(typ: Mod624Typer, r: int) -> Array:
	var out: Array = []
	for t in quota_types(typ, r):
		if typ.count_in(r, t) < typ.quota_of(r, t).x:
			out.append(t)
	return out


## 序列搜索：{status, seq: [[id, type]...], nodes}
static func sequence(typ: Mod624Typer, r: int, budget: int = 20000) -> Dictionary:
	var box := {"nodes": 0, "seen": {}, "out": false}
	var seq: Array = []
	var ok := _dfs(typ, r, budget, box, seq)
	return {"status": FOUND if ok else (OUT if box["out"] else NONE), "seq": seq.duplicate(true), "nodes": box["nodes"]}


static func _dfs(typ: Mod624Typer, r: int, budget: int, box: Dictionary, seq: Array) -> bool:
	if quota_met(typ, r):
		return true
	box["nodes"] = int(box["nodes"]) + 1
	if int(box["nodes"]) > budget:
		box["out"] = true
		return false
	var key := _state_key(typ, r)
	if (box["seen"] as Dictionary).has(key):
		return false
	box["seen"][key] = true
	for t in deficits(typ, r):
		for id in typ.ring_ids(r):
			if typ.graph().get_node(id).type == StringName(t) or not typ.can(id, StringName(t)):
				continue
			var old: StringName = typ.graph().get_node(id).type
			typ.put(id, StringName(t))
			seq.append([id, t])
			if _dfs(typ, r, budget, box, seq):
				typ.put(id, old)     # 搜到了也回退：调用方拿到的是序列，图保持原样
				return true
			seq.pop_back()
			typ.put(id, old)
			if bool(box["out"]):
				return false
	return false


static func _state_key(typ: Mod624Typer, r: int) -> String:
	var parts: PackedStringArray = []
	for id in typ.ring_ids(r):
		parts.append("%d:%s" % [id, typ.graph().get_node(id).type])
	return ",".join(parts)


## 终态搜索：每个缺的类型要补多少个，从「自己能改」的点里挑组合，挑完一起检查。{status, pick: {id: type}, nodes}
static func terminal(typ: Mod624Typer, r: int, budget: int = 20000) -> Dictionary:
	var need := {}
	for t in deficits(typ, r):
		need[t] = typ.quota_of(r, t).x - typ.count_in(r, t)
	var orig := {}
	for id in typ.ring_ids(r):
		orig[id] = String(typ.graph().get_node(id).type)
	var cand := {}
	for t in need:
		var c: Array = []
		for id in typ.ring_ids(r):
			if orig[id] != t and typ.static_ok(id, orig[id], StringName(t)):
				c.append(id)
		cand[t] = c
	var box := {"nodes": 0, "out": false}
	var pick := {}
	var ok := _choose(typ, r, need.keys(), 0, need, cand, orig, pick, budget, box)
	return {"status": FOUND if ok else (OUT if box["out"] else NONE), "pick": pick.duplicate(), "nodes": box["nodes"]}


static func _choose(typ: Mod624Typer, r: int, types: Array, ti: int, need: Dictionary, cand: Dictionary,
		orig: Dictionary, pick: Dictionary, budget: int, box: Dictionary) -> bool:
	if ti >= types.size():
		return _final_ok(typ, r, pick, orig)
	var t: String = types[ti]
	return _comb(typ, r, types, ti, need, cand, orig, pick, budget, box, cand[t] as Array, 0, int(need[t]))


static func _comb(typ: Mod624Typer, r: int, types: Array, ti: int, need: Dictionary, cand: Dictionary,
		orig: Dictionary, pick: Dictionary, budget: int, box: Dictionary, pool: Array, from: int, left: int) -> bool:
	if left == 0:
		return _choose(typ, r, types, ti + 1, need, cand, orig, pick, budget, box)
	for i in range(from, pool.size()):
		if bool(box["out"]):
			return false
		var id := int(pool[i])
		if pick.has(id):
			continue
		box["nodes"] = int(box["nodes"]) + 1
		if int(box["nodes"]) > budget:
			box["out"] = true
			return false
		pick[id] = types[ti]
		if _comb(typ, r, types, ti, need, cand, orig, pick, budget, box, pool, i + 1, left - 1):
			return true
		pick.erase(id)
	return false


## 一起改上去、查完再改回来
static func _final_ok(typ: Mod624Typer, r: int, pick: Dictionary, orig: Dictionary) -> bool:
	for id in pick:
		typ.put(int(id), StringName(pick[id]))
	var ok := quota_met(typ, r) and typ.adjacency_ok(pick.keys()) and typ.shares_ok(pick.keys())
	for id in pick:
		typ.put(int(id), StringName(orig[id]))
	return ok


## 四种做法各跑一遍序列与终态（每次从同一份补缺前类型出发），给出分类
static func judge(typ: Mod624Typer, r: int, types: Dictionary, budget: int = 20000) -> Dictionary:
	var rows := {}
	for v in VARIANTS:
		set_variant(typ, v)
		restore(typ, r, types)
		var s := sequence(typ, r, budget)
		var f := terminal(typ, r, budget)
		rows[v] = {"seq": s["status"], "seq_steps": s["seq"], "end": f["status"], "end_pick": f["pick"]}
	set_variant(typ, "原样")
	restore(typ, r, types)
	return {"rows": rows, "kind": kind_of(rows), "blockers": blockers(typ, r)}


## 分类（只看序列；终态另列）：
## 原样有 = 只换顺序就成功；原样无而单放宽一样就有 = 单独受限（占比 / 必须型 / 两样各自都行）；
## 都放宽才有 = 叠加受限；都放宽也没有 = 别的条款挡住；任何一格预算耗尽且没找到 = 未知
static func kind_of(rows: Dictionary) -> String:
	var s := func(v: String) -> String: return String(rows[v]["seq"])
	if s.call("原样") == FOUND:
		return "原样有合法序列"
	var a: bool = s.call("只放宽占比") == FOUND
	var b: bool = s.call("只放宽必须型") == FOUND
	if a and b:
		return "单独受限（放宽任一样都行）"
	if a:
		return "单独受限（路线最低占比）"
	if b:
		return "单独受限（必须型保护）"
	if s.call("都放宽") == FOUND:
		return "叠加受限"
	for v in VARIANTS:
		if s.call(v) == OUT:
			return "未知（预算耗尽）"
	return "放宽两样也无解"


## 此刻缺的每一型：本环每个点改不成它的第一条原因，计个数
static func blockers(typ: Mod624Typer, r: int) -> Dictionary:
	var out := {}
	for t in deficits(typ, r):
		var tally := {}
		for id in typ.ring_ids(r):
			if typ.graph().get_node(id).type == StringName(t):
				continue
			var w := typ.why_not(id, StringName(t))
			if w == "":
				w = "能改"
			tally[w] = int(tally.get(w, 0)) + 1
		out[t] = tally
	return out
