## MOD-547：路线改型之后的实际保底份额。实图以同一拓扑与随机数状态重跑记录版类型分配（结果须与真实出图相同），
## 再按记下的改型逐次独立重建 _share_allows_leaving 的分母与保底数：分母 = 路线独占、未钉死、不是喘气处与撤离点的点；
## 共用点、钉死点、喘气处、撤离点与同一路线里重复出现的编号分开列。以初配（路线独占点分配）结束为起点，
## 追每条有保底类型的路线首次掉到保底以下、恢复与终图未达，原因分数量减少、分母变大、该步不查保底；宿主问过的改型对照它的答复。
## 只读：不改图、类型、随机数与校验；改型次数不当违规数。
class_name Mod547Share
extends RefCounted

const STAGES: Array[String] = ["spawn", "zone", "ends", "exit_shops", "havens", "mix", "weights", "quota", "coverage",
	"adjacency", "extracts", "materials", "calibrate"]
const EPS := 1e-6


## 真实出图 + 记录版重跑。build 失败返回 {built: false}
static func real(p_seed: int, rings: int) -> Dictionary:
	var gen := Mod547Gen.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(p_seed, 0)
	var conf := RingMapConfig.sample(rings)
	var built := gen.build(conf, rng)
	if built == null:
		return {"built": false, "typed": not gen.pre.is_empty(), "note": gen.build_note}
	var g := MapGraph.from_dict(gen.pre)
	var typer := Mod547Typer.new()
	var r2 := RandomNumberGenerator.new()
	r2.state = gen.pre_state
	typer.assign(g, conf, r2)
	var v := MapValidation.new()
	gen.validate(built, v)
	return {"built": true, "pass": v.ok(), "fails": v.tally(), "same": _types(g) == _types(built),
		"graph": g, "conf": conf, "start": typer.start_types, "events": typer.events}


static func _types(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = String(g.get_node(id).type)
	return out


## 一条路线此刻的分母与各保底类型的达标情况（纯函数，测试直接喂数据）
static func state_of(ids: Array, occ: Dictionary, types: Dictionary, fixed: Dictionary, havens: Array, min_share: Dictionary) -> Dictionary:
	var seen := {}
	var dup := {}
	for id in ids:
		if seen.has(int(id)):
			dup[int(id)] = true
		seen[int(id)] = true
	var excl := {"dup": 0, "shared": 0, "fixed": 0, "haven": 0, "extract": 0}
	var pool := 0
	var have := {}
	for id in seen:
		var ty := String(types.get(id, ""))
		if dup.has(id):
			excl.dup += 1
		elif int(occ.get(id, 0)) != 1:
			excl.shared += 1
		elif fixed.has(id):
			excl.fixed += 1
		elif havens.has(ty):
			excl.haven += 1
		elif ty == "extract":
			excl.extract += 1
		else:
			pool += 1
			have[ty] = int(have.get(ty, 0)) + 1
	var rows := {}
	for k in min_share:
		var need := float(min_share[k]) * float(pool)
		var h := int(have.get(k, 0))
		rows[String(k)] = {"have": h, "need": snappedf(need, 0.0001), "floor": ceili(need - EPS), "below": float(h) < need - EPS,
			"exact": absf(need - roundf(need)) < EPS}
	return {"pool": pool, "excl": excl, "share": rows}


## 宿主那条判定的独立版：把 id 从 old 换走之后保底还守得住吗（按换走之前的状态）
static func allows_leaving(st: Dictionary, min_share: Dictionary, old: String) -> bool:
	if not min_share.has(old):
		return true
	return float(int((st.share[old] as Dictionary).have) - 1) >= float(min_share[old]) * float(st.pool) - EPS


static func trace(m: Dictionary, raw: Variant = {}) -> Dictionary:
	var cfg := Mod547Keys.resolve(raw)
	if not cfg.on:
		return {"own": "off", "why": cfg.why}
	var g: MapGraph = m.graph
	var conf: RingMapConfig = m.conf
	var havens: Array = []
	for t in conf.coverage:
		havens.append(String(t))
	var occ := {}
	var routes: Array = []
	for i in g.routes.size():
		var ids: Array = []
		for id in g.routes[i]["node_ids"]:
			ids.append(int(id))
			occ[int(id)] = int(occ.get(int(id), 0)) + 1
		var style := conf.style_by_id(StringName(g.routes[i].get("style", "")))
		routes.append({"ids": ids, "style": String(g.routes[i].get("style", "")), "min": style.min_share.duplicate() if style != null else {}})
	var types: Dictionary = (m.start as Dictionary).duplicate()
	var fixed := {}
	for id in g.goal_ids:
		fixed[id] = true
	var events: Array = m.events
	var mix_i := STAGES.find("mix")
	var base_at := events.size()
	for j in events.size():
		if STAGES.find(String(events[j].stage)) > mix_i:
			base_at = j
			break
	for j in base_at:
		types[events[j].id] = events[j].new
		if events[j].fix:
			fixed[events[j].id] = true
	var out_routes: Array = []
	var cur := {}
	for i in routes.size():
		if (routes[i].min as Dictionary).is_empty():
			continue
		var st := state_of(routes[i].ids, occ, types, fixed, havens, routes[i].min)
		cur[i] = st
		var below0: Array = []
		for k in st.share:
			if st.share[k].below:
				below0.append(k)
		out_routes.append({"route": i, "style": routes[i].style, "min": routes[i].min, "base": st, "base_below": below0,
			"mix_pool": _mix_pool(g, routes[i].ids, occ, events, base_at),
			"drops": [], "recovers": [], "touched": 0, "final": {}})
	var mismatch: Array = []
	var asked_n := 0
	var leave := {}
	for j in range(base_at, events.size()):
		var e: Dictionary = events[j]
		var hit: Array = []
		for row in out_routes:
			if (routes[row.route].ids as Array).has(int(e.id)):
				hit.append(row)
		if hit.size() == 1 and int(occ.get(int(e.id), 0)) == 1 and (routes[hit[0].route].min as Dictionary).has(String(e.old)) and String(e.old) != String(e.new):
			var lv: Array = leave.get_or_add(String(e.stage), [0, 0])
			lv[0 if e.asked else 1] += 1
		if e.asked:
			asked_n += 1
			var own_ok := true
			if int(occ.get(int(e.id), 0)) == 1 and hit.size() == 1:
				own_ok = allows_leaving(cur[hit[0].route], routes[hit[0].route].min, String(e.old))
			if own_ok != bool(e.host_ok):
				mismatch.append({"event": j, "stage": e.stage, "id": e.id, "old": e.old, "own": own_ok, "host": e.host_ok})
		types[e.id] = e.new
		if e.fix:
			fixed[e.id] = true
		for row in hit:
			var i: int = row.route
			var before: Dictionary = cur[i]
			var after := state_of(routes[i].ids, occ, types, fixed, havens, routes[i].min)
			cur[i] = after
			row.touched += 1
			for k in after.share:
				var b0: bool = before.share[k].below
				var b1: bool = after.share[k].below
				if b0 == b1:
					continue
				var info := {"event": j, "stage": e.stage, "id": e.id, "old": e.old, "new": e.new, "fix": e.fix, "type": k,
					"have": [before.share[k].have, after.share[k].have], "pool": [before.pool, after.pool]}
				if b1:
					var cause: Array = []
					if int(after.share[k].have) < int(before.share[k].have):
						cause.append("fixed_out" if e.fix and String(e.old) == k and String(e.new) == k else "count")
					if int(after.pool) > int(before.pool):
						cause.append("pool_grew")
					elif int(after.pool) < int(before.pool) and int(after.share[k].have) == int(before.share[k].have):
						cause.append("pool_shrank")
					cause.append("checked" if e.asked else "unchecked")
					info.cause = cause
					(row.drops as Array).append(info)
				else:
					(row.recovers as Array).append(info)
	var sum := {"tracked": out_routes.size(), "no_floor": routes.size() - out_routes.size(), "base_below": 0, "first_drop": 0,
		"recovered": 0, "final_below": 0, "events": events.size() - base_at, "asked": asked_n, "mismatch": mismatch.size(), "empty_pool": 0, "dup": 0}
	for row in out_routes:
		var fin: Dictionary = cur[row.route]
		row.final = fin
		var fb: Array = []
		for k in fin.share:
			if fin.share[k].below:
				fb.append(k)
		row.final_below = fb
		sum.base_below += int(not (row.base_below as Array).is_empty())
		sum.first_drop += int(not (row.drops as Array).is_empty())
		sum.recovered += int(not (row.recovers as Array).is_empty())
		sum.final_below += int(not fb.is_empty())
		sum.empty_pool += int(int(fin.pool) == 0)
		sum.dup += int(int(fin.excl.dup) > 0)
	return {"own": "on", "base_at": base_at, "routes": out_routes, "mismatch": mismatch, "sum": sum, "leave": leave}


## 初配那一步用的分母（独占、开头未钉死、不在高危区）—— 与保底判定的分母分开列
static func _mix_pool(g: MapGraph, ids: Array, occ: Dictionary, events: Array, base_at: int) -> int:
	var fixed := {}
	for id in g.goal_ids:
		fixed[id] = true
	for j in base_at:
		if events[j].fix and String(events[j].stage) != "mix":
			fixed[events[j].id] = true
	var n := 0
	var seen := {}
	for id in ids:
		if seen.has(id):
			continue
		seen[id] = true
		if int(occ.get(id, 0)) == 1 and not fixed.has(id) and g.get_node(id).zone == 0:
			n += 1
	return n
