## MOD-613：环图配额（每环各类型的 [下限, 上限]）补不齐时，分开四种原因，给提示依据，并标出误报边界。
##
## 四种原因（[method classify] / [method verdict]）：
## - 配置本身矛盾：与拓扑无关就能证明，如下限 > 上限、本环各类型下限之和 > 本环槽位数（[method config_check]）。
## - 特定拓扑容量不足：这一张拓扑上，就算按最宽松的规则重新填所有非固定点也凑不齐（[method solve] 回答「无解」）。
##   按环核固定点（核心、出生点、高危区固定的精英与搜索点、路线末端撤离点）、禁邻（no_adjacent）
##   与多类型共用候选（[method ring_basis]）。
## - 选点先后冲突：同一张拓扑放宽后有解（给出见证填法），但原补缺的抽取先后没凑齐。
## - 仅在抽样中耗尽重试：别的派生种子 / 别的尝试能出图，这个种子 32 次都没成。
## 某一次生成的缺口不能直接判整份配置无解：配置无解只认「配置本身矛盾」，其余都只说「已抽样的拓扑」。
##
## 宽松模型（[method problem_of]）：非固定点可以改成任意类型或留空（不计入任何配额），
## 只保留三条硬规则 —— 高危里不放喘气处、被吸收进高危区的路线点不当必须型、禁止相邻的类型对；
## 不管路线 min_share、补缺「不动必须型」、以及后续覆盖 / 撤离。所以：宽松模型无解 = 真无解（对这张拓扑）；
## 宽松模型有解只说明配额本身不卡，原流程没凑齐就记为先后冲突。
##
## 隔离：危险配置（原补缺会原地打转的）只在有界副本里跑 —— [Capture] 抄原生成器的拓扑各步，
## 拓扑齐了以后存图与随机状态，再把交给原类型分配器的配置换成下限全清零的副本（原分配器不会卡），
## 类型由 [Typer] 在副本图上、用同一随机状态重放：只换 _enforce_quota（候选里只剩原类型时停，另有抽取上限）。
## 正式生成器、配置资产、正式随机流都不动。
class_name Mod613QuotaBounds
extends RefCounted

const KEY := "map.quota_bounds"
const STEP_BUDGET := 50000
## 每环每类型至多抽几次（只管副本）
const DRAW_GUARD := 4096
const NEUTRAL := ""

const CONTRADICTION := "配置本身矛盾"
const CAPACITY := "特定拓扑容量不足"
const CAPACITY_CROSS := "特定拓扑容量不足（跨环）"
const ORDER := "选点先后冲突"
const SAMPLING := "仅在抽样中耗尽重试"
const UNKNOWN := "未知"


## 拓扑照原样铺，拓扑齐了存一份；类型分配换成下限清零的配置（不卡），这一份类型不用
class Capture extends RingMapGenerator:
	var safe: RingMapConfig
	var shot: Dictionary = {}

	func _fix_crossings() -> void:
		super()
		shot = {"graph": _graph.to_dict(), "seed": _rng.seed, "state": _rng.state}
		if safe != null:
			_cfg = safe

	func _add_portals() -> void:
		shot["types"] = Mod613QuotaBounds.types_of(_graph)
		super()


## 只换补下限：原循环、原抽取；候选里只剩原类型（再抽也抬不了个数）就停，另有抽取上限
class Typer extends RingTypeAssigner:
	var pre: Dictionary = {}
	var fills: Array[Dictionary] = []
	var stalled := false
	var guarded := false

	## 只跑补缺这一步（小图用）：照 assign 开头那样建好索引，固定点由调用方给
	func quota_only(g: MapGraph, cfg: RingMapConfig, rng: RandomNumberGenerator, fixed: Dictionary) -> void:
		_g = g
		_cfg = cfg
		_rng = rng
		_fixed = fixed.duplicate()
		_assigned = {}
		_haven = _sorted_keys(cfg.coverage)
		_mandatory = []
		for t in cfg.mandatory_types:
			_mandatory.append(String(t))
		_index_routes()
		_by_ring = {}
		_counts = {}
		for id in g.node_ids():
			var r := _ring(id)
			if not _by_ring.has(r):
				_by_ring[r] = [] as Array[int]
				_counts[r] = {}
			(_by_ring[r] as Array[int]).append(id)
			_bump(r, String(g.get_node(id).type), 1)
		_enforce_quota()

	func _enforce_quota() -> void:
		pre = {"types": Mod613QuotaBounds.types_of(_g), "fixed": _fixed.duplicate()}
		for r in range(_cfg.ring_count(), 0, -1):
			var spec := _cfg.spec_for_ring(r)
			if spec == null or spec.quota.is_empty():
				continue
			var ring_ids := _ring_ids(r)
			for t in _sorted_keys(spec.quota):
				var lim := _quota(r, t)
				while _count_in_ring(r, t) > lim.y:
					var victim := _pick_of_type(ring_ids, t)
					if victim < 0:
						break
					var alt := _replacement_type(victim, [t])
					if alt == &"":
						break
					_put_type(victim, alt, false)
			for t in _sorted_keys(spec.quota):
				var lim := _quota(r, t)
				var start := _count_in_ring(r, t)
				var why := ""
				var draws := 0
				while _count_in_ring(r, t) < lim.x:
					var pool: Array[int] = []
					var movable := 0
					for id in ring_ids:
						if _can_become(id, StringName(t)):
							pool.append(id)
							if _g.get_node(id).type != StringName(t):
								movable += 1
					if pool.is_empty():
						why = "候选为空"
						break
					if movable == 0:
						why = "只剩原类型"
						stalled = true
						break
					if draws >= DRAW_GUARD:
						why = "抽取上限"
						guarded = true
						break
					draws += 1
					_put_type(pool[_rng.randi_range(0, pool.size() - 1)], StringName(t), false)
				if lim.x > 0:
					fills.append({"ring": r, "type": t, "need": lim.x, "start": start, "end": _count_in_ring(r, t), "draws": draws, "why": why})


static func types_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = String(g.get_node(id).type)
	return out


#region 开关
## 开关：没写 = 开；false = 关；写了非布尔 = 关并说明。关了不跑任何诊断，生成结果本来就不经过这里
static func why_off(switches: Dictionary) -> String:
	if not switches.has(KEY):
		return ""
	var v: Variant = switches[KEY]
	if not (v is bool):
		return "开关值不是布尔"
	return "" if bool(v) else "关闭"


static func look(switches: Dictionary, cfg: RingMapConfig, seeds: Array, attempts: int = MapGenerator.MAX_ATTEMPTS) -> Dictionary:
	var why := why_off(switches)
	if why != "":
		return {"why": why}
	return {"why": "", "survey": survey(cfg, seeds, attempts)}
#endregion


#region 配置本身（与拓扑无关）
## 每环：下限 > 上限；各类型下限之和 > 槽位数（这一环最多也就这么多点）
static func config_check(cfg: RingMapConfig) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in range(cfg.ring_count(), 0, -1):
		var spec := cfg.spec_for_ring(r)
		if spec == null or spec.quota.is_empty():
			continue
		var total := 0
		var keys: Array = spec.quota.keys()
		keys.sort()
		for t in keys:
			var lim: Array = spec.quota[t]
			total += int(lim[0])
			if int(lim[0]) > int(lim[1]):
				out.append({"ring": r, "type": String(t), "rule": "下限大于上限", "text": "第 %d 环 %s 下限 %d > 上限 %d" % [r, t, int(lim[0]), int(lim[1])]})
		var slots := cfg.slots_for_ring(r)
		if total > slots:
			out.append({"ring": r, "type": "", "rule": "下限之和超过槽位", "text": "第 %d 环各类型下限之和 %d > 槽位 %d" % [r, total, slots]})
	return out
#endregion


#region 宽松模型
## 补缺前那一刻的图 + 固定点 → 宽松模型
static func problem_of(g: MapGraph, cfg: RingMapConfig, fixed: Dictionary) -> Dictionary:
	var routed := {}
	for route in g.routes:
		for id in (route["node_ids"] as Array):
			routed[int(id)] = true
	var nodes := {}
	var adj := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		nodes[id] = {"ring": int(n.layout.get("ring", 0)), "type": String(n.type), "fixed": fixed.has(id), "danger": n.danger,
			"absorbed": routed.has(id) and n.zone != 0}
		adj[id] = g.neighbors(id)
	var quota := {}
	for r in range(cfg.ring_count(), 0, -1):
		var spec := cfg.spec_for_ring(r)
		if spec == null or spec.quota.is_empty():
			continue
		var per := {}
		for t in spec.quota:
			per[String(t)] = [int(spec.quota[t][0]), int(spec.quota[t][1])]
		quota[r] = per
	var mandatory: Array[String] = []
	for t in cfg.mandatory_types:
		mandatory.append(String(t))
	var haven: Array[String] = []
	for t in cfg.coverage:
		haven.append(String(t))
	return {"nodes": nodes, "adj": adj, "quota": quota, "pairs": cfg.no_adjacent.duplicate(true), "haven": haven, "mandatory": mandatory,
		"danger_cap": cfg.no_haven_in_danger_above}


static func _forbidden(p: Dictionary, a: String, b: String) -> bool:
	if a == NEUTRAL or b == NEUTRAL:
		return false
	return MapNodeTypes.pair_forbidden(p["pairs"], StringName(a), StringName(b))


## 非固定点能不能当 t：高危里不放喘气处；被吸收的路线点不当必须型；不和固定邻居凑成禁止的一对
static func allowed(p: Dictionary, id: int, t: String) -> bool:
	var n: Dictionary = p["nodes"][id]
	if bool(n["fixed"]):
		return false
	if t == NEUTRAL:
		return true
	if (p["haven"] as Array).has(t) and int(n["danger"]) > int(p["danger_cap"]):
		return false
	if bool(n["absorbed"]) and (p["mandatory"] as Array).has(t):
		return false
	for o in (p["adj"][id] as Array):
		var on: Dictionary = p["nodes"][int(o)]
		if bool(on["fixed"]) and _forbidden(p, t, String(on["type"])):
			return false
	return true


static func fixed_count(p: Dictionary, r: int, t: String) -> int:
	var c := 0
	for id in p["nodes"]:
		var n: Dictionary = p["nodes"][id]
		if bool(n["fixed"]) and int(n["ring"]) == r and String(n["type"]) == t:
			c += 1
	return c


static func ring_free(p: Dictionary, r: int) -> Array[int]:
	var out: Array[int] = []
	for id in p["nodes"]:
		var n: Dictionary = p["nodes"][id]
		if int(n["ring"]) == r and not bool(n["fixed"]):
			out.append(int(id))
	out.sort()
	return out


## 每环每类型的依据：下限、上限、固定点已有、还差、可当的非固定点；以及两两共用候选不够分的
static func ring_basis(p: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rings: Array = (p["quota"] as Dictionary).keys()
	rings.sort()
	rings.reverse()
	for r in rings:
		var per: Dictionary = p["quota"][r]
		var keys: Array = per.keys()
		keys.sort()
		var cands := {}
		var needs := {}
		var rows: Array[Dictionary] = []
		for t in keys:
			var have := fixed_count(p, int(r), String(t))
			var need := int(per[t][0]) - have
			var c: Array[int] = []
			for id in ring_free(p, int(r)):
				if allowed(p, id, String(t)):
					c.append(id)
			cands[t] = c
			needs[t] = need
			rows.append({"type": String(t), "min": int(per[t][0]), "max": int(per[t][1]), "fixed": have, "need": maxi(0, need), "cand": c.size(),
				"alone": max_alone(p, c, String(t)), "over": have > int(per[t][1])})
		var shared: Array[Dictionary] = []
		for i in keys.size():
			for j in range(i + 1, keys.size()):
				var a: String = keys[i]
				var b: String = keys[j]
				if int(needs[a]) <= 0 or int(needs[b]) <= 0:
					continue
				var both := 0
				var union := {}
				for id in cands[a]:
					union[id] = true
					if (cands[b] as Array).has(id):
						both += 1
				for id in cands[b]:
					union[id] = true
				if both > 0:
					shared.append({"a": a, "b": b, "both": both, "union": union.size(), "need": int(needs[a]) + int(needs[b]),
						"short": union.size() < int(needs[a]) + int(needs[b])})
		out.append({"ring": int(r), "rows": rows, "free": ring_free(p, int(r)).size(), "shared": shared})
	return out


## 只放这一种类型时，候选里最多能同时放几个（同类禁邻 = 最大独立集）；候选超过 20 个不算，记 -1
static func max_alone(p: Dictionary, cands: Array[int], t: String) -> int:
	if not _forbidden(p, t, t):
		return cands.size()
	if cands.size() > 20:
		return -1
	return _mis(p, cands, 0, [], t)


static func _mis(p: Dictionary, cands: Array[int], i: int, taken: Array, t: String) -> int:
	if i >= cands.size():
		return taken.size()
	var best := _mis(p, cands, i + 1, taken, t)
	var id := cands[i]
	for o in taken:
		if (p["adj"][id] as Array).has(int(o)):
			return best
	taken.append(id)
	best = maxi(best, _mis(p, cands, i + 1, taken, t))
	taken.pop_back()
	return best


## 宽松模型能不能同时凑齐所有下限（不超上限）。逐点试填 + 剪枝，至多 [param budget] 步，超了 = 未知。
## 返回 {verdict: ok|none|unknown, steps, witness {id: 类型}, why}
## [param only] 非空：只看这几环（别的环的非固定点全当留空 —— 是联合问题的放宽，这几环无解 = 联合也无解）
static func solve(p: Dictionary, budget: int = STEP_BUDGET, only: Array = []) -> Dictionary:
	var need := {}
	var room := {}
	var why := ""
	for r in p["quota"]:
		if not only.is_empty() and not only.has(int(r)):
			continue
		for t in p["quota"][r]:
			var have := fixed_count(p, int(r), String(t))
			var lim: Array = p["quota"][r][t]
			if have > int(lim[1]):
				why = "第 %d 环固定的 %s 已有 %d，超过上限 %d" % [int(r), t, have, int(lim[1])]
			if int(lim[0]) - have > 0:
				need["%d:%s" % [int(r), t]] = int(lim[0]) - have
			room["%d:%s" % [int(r), t]] = int(lim[1]) - have
	if why != "":
		return {"verdict": "none", "steps": 0, "witness": {}, "why": why}
	if need.is_empty():
		return {"verdict": "ok", "steps": 0, "witness": {}, "why": "固定点已够"}
	var vars: Array[int] = []
	var dom := {}
	var rings: Array = (p["quota"] as Dictionary).keys()
	rings.sort()
	rings.reverse()
	for r in rings:
		if not only.is_empty() and not only.has(int(r)):
			continue
		for id in ring_free(p, int(r)):
			var d: Array[String] = []
			var keys: Array = (p["quota"][r] as Dictionary).keys()
			keys.sort()
			for t in keys:
				if need.has("%d:%s" % [int(r), t]) and allowed(p, id, String(t)):
					d.append(String(t))
			if not d.is_empty():
				vars.append(id)
				d.append(NEUTRAL)
				dom[id] = d
	var st := {"steps": 0, "budget": budget, "out": false}
	var assign := {}
	var got := {}
	var ok := _search(p, vars, 0, dom, need, room, assign, got, st)
	if bool(st["out"]):
		return {"verdict": "unknown", "steps": int(st["steps"]), "witness": {}, "why": "超过步数上限 %d" % budget}
	if ok:
		var w := {}
		for id in assign:
			if String(assign[id]) != NEUTRAL:
				w[id] = assign[id]
		return {"verdict": "ok", "steps": int(st["steps"]), "witness": w, "why": ""}
	return {"verdict": "none", "steps": int(st["steps"]), "witness": {}, "why": "放宽后仍凑不齐"}


static func _search(p: Dictionary, vars: Array[int], i: int, dom: Dictionary, need: Dictionary, room: Dictionary, assign: Dictionary,
		got: Dictionary, st: Dictionary) -> bool:
	st["steps"] = int(st["steps"]) + 1
	if int(st["steps"]) > int(st["budget"]):
		st["out"] = true
		return false
	# 剪枝：每个还差的 (环, 类型)，剩下能当它的点够不够
	for k in need:
		var left := int(need[k]) - int(got.get(k, 0))
		if left <= 0:
			continue
		var can := 0
		for j in range(i, vars.size()):
			var vj := vars[j]
			var key := "%d:%s" % [int(p["nodes"][vj]["ring"]), String(k).get_slice(":", 1)]
			if key == k and (dom[vj] as Array).has(String(k).get_slice(":", 1)) and _fits(p, vj, String(k).get_slice(":", 1), assign):
				can += 1
		if can < left:
			return false
	if i >= vars.size():
		return true
	var id := vars[i]
	var r := int(p["nodes"][id]["ring"])
	for t in (dom[id] as Array):
		var key := "%d:%s" % [r, t]
		if String(t) != NEUTRAL:
			if int(got.get(key, 0)) >= int(need.get(key, 0)) and int(need.get(key, 0)) > 0:
				continue      # 已经够了，再放只会多占
			if int(got.get(key, 0)) + 1 > int(room.get(key, 1 << 20)):
				continue
			if not _fits(p, id, String(t), assign):
				continue
			got[key] = int(got.get(key, 0)) + 1
		assign[id] = t
		if _search(p, vars, i + 1, dom, need, room, assign, got, st):
			return true
		assign.erase(id)
		if String(t) != NEUTRAL:
			got[key] = int(got[key]) - 1
		if bool(st["out"]):
			return false
	return false


static func _fits(p: Dictionary, id: int, t: String, assign: Dictionary) -> bool:
	for o in (p["adj"][id] as Array):
		if assign.has(int(o)) and _forbidden(p, t, String(assign[int(o)])):
			return false
	return true


## 小图全列举：所有非固定点在「留空 + 本环配额里的每种类型」里全排列，逐个验所有规则。返回 {feasible, count, total}
static func brute(p: Dictionary, limit: int = 2000000) -> Dictionary:
	var vars: Array[int] = []
	var dom := {}
	var total := 1
	for r in p["quota"]:
		for id in ring_free(p, int(r)):
			var d: Array[String] = [NEUTRAL]
			var keys: Array = (p["quota"][r] as Dictionary).keys()
			keys.sort()
			for t in keys:
				d.append(String(t))
			vars.append(id)
			dom[id] = d
			total *= d.size()
	if total > limit:
		return {"feasible": false, "count": -1, "total": total}
	var count := 0
	var pick := {}
	for code in total:
		var c := code
		for id in vars:
			var d: Array = dom[id]
			pick[id] = d[c % d.size()]
			@warning_ignore("integer_division")
			c = c / d.size()
		if check(p, pick):
			count += 1
	return {"feasible": count > 0, "count": count, "total": total}


## 一份填法（非固定点 → 类型，没写 = 留空）是否满足宽松模型的全部规则（固定点之间的禁邻不算）
static func check(p: Dictionary, pick: Dictionary) -> bool:
	var counts := {}
	for id in p["nodes"]:
		var n: Dictionary = p["nodes"][id]
		var t := String(n["type"]) if bool(n["fixed"]) else String(pick.get(id, NEUTRAL))
		if not bool(n["fixed"]) and t != NEUTRAL and not allowed(p, int(id), t):
			return false
		var key := "%d:%s" % [int(n["ring"]), t]
		counts[key] = int(counts.get(key, 0)) + 1
		if t == NEUTRAL:
			continue
		for o in (p["adj"][id] as Array):
			var on: Dictionary = p["nodes"][int(o)]
			if bool(n["fixed"]) and bool(on["fixed"]):
				continue      # 两个固定点之间的禁邻是前面步骤的事（校验报相邻），不归配额
			var ot := String(on["type"]) if bool(on["fixed"]) else String(pick.get(int(o), NEUTRAL))
			if _forbidden(p, t, ot):
				return false
	for r in p["quota"]:
		for t in p["quota"][r]:
			var c := int(counts.get("%d:%s" % [int(r), t], 0))
			var lim: Array = p["quota"][r][t]
			if c < int(lim[0]) or c > int(lim[1]):
				return false
	return true
#endregion


#region 一次尝试 / 一个种子 / 一份配置
## 下限全清零的配置副本：交给原类型分配器，保证它不卡
static func safe_copy(cfg: RingMapConfig) -> RingMapConfig:
	var c: RingMapConfig = cfg.duplicate(true)
	for spec in c.rings:
		if spec == null:
			continue
		var q := {}
		for t in spec.quota:
			q[t] = [0, int(spec.quota[t][1])]
		spec.quota = q
	return c


## 第 i 次尝试：派生种子 → 拓扑 → 副本类型分配 → 最终校验（与原生成器一样不看传送点）→ 补缺缺口分类
static func attempt(cfg: RingMapConfig, base_seed: int, i: int, budget: int = STEP_BUDGET) -> Dictionary:
	var cap := Capture.new()
	cap.safe = safe_copy(cfg)
	var rng := RandomNumberGenerator.new()
	var seed_i := MapGenerator.derive_seed(base_seed, i)
	rng.seed = seed_i
	cap.build(cfg, rng)
	var out := {"i": i, "seed": seed_i, "built": not cap.shot.is_empty() and cap.shot.has("graph")}
	if not bool(out["built"]):
		out["note"] = cap.build_note
		out["pass"] = false
		out["tally"] = {"build": 1}
		out["gaps"] = []
		return out
	var g := MapGraph.from_dict(cap.shot["graph"])
	var typer := Typer.new()
	var r2 := RandomNumberGenerator.new()
	r2.seed = int(cap.shot["seed"])
	r2.state = int(cap.shot["state"])
	typer.assign(g, cfg, r2)
	var v := MapValidation.new()
	var checker := RingMapGenerator.new()
	checker._cfg = cfg
	checker.validate(g, v)
	var tally := v.tally()
	out["pass"] = v.ok()
	out["tally"] = tally
	out["stalled"] = typer.stalled
	out["guarded"] = typer.guarded
	out["types"] = types_of(g)
	# 补缺前那一刻的宽松模型
	var pg := MapGraph.from_dict(cap.shot["graph"])
	for id in (typer.pre["types"] as Dictionary):
		pg.get_node(int(id)).type = StringName(typer.pre["types"][id])
	var p := problem_of(pg, cfg, typer.pre["fixed"])
	var t0 := Time.get_ticks_usec()
	var per := {}
	var good: Array = []
	for r in (p["quota"] as Dictionary):
		var rs := solve(p, budget, [int(r)])
		per[int(r)] = rs["verdict"]
		if String(rs["verdict"]) == "ok":
			good.append(int(r))
	# 联合问题（跨环相邻的禁止对）只在单看有解的那几环上解；单看无解的环已经有证明了
	var sol := solve(p, budget, good) if not good.is_empty() else {"verdict": "skip", "steps": 0, "why": "没有单看有解的环", "witness": {}}
	out["ring_solve"] = per
	var vals: Array = per.values()
	out["topo"] = "none" if vals.has("none") or String(sol["verdict"]) == "none" else ("unknown" if vals.has("unknown") or String(sol["verdict"]) == "unknown" else "ok")
	out["solve_usec"] = Time.get_ticks_usec() - t0
	out["solve"] = {"verdict": sol["verdict"], "steps": sol["steps"], "why": sol["why"], "witness_n": (sol["witness"] as Dictionary).size()}
	if String(sol["verdict"]) == "ok" and not (sol["witness"] as Dictionary).is_empty():
		out["witness_ok"] = check(p, sol["witness"])
	out["basis"] = ring_basis(p)
	var gaps: Array[Dictionary] = []
	var contra := config_check(cfg)
	for f: Dictionary in typer.fills:
		var fin := 0
		for id in g.node_ids():
			if int(g.get_node(id).layout.get("ring", 0)) == int(f["ring"]) and String(g.get_node(id).type) == String(f["type"]):
				fin += 1
		if int(f["end"]) >= int(f["need"]) and fin >= int(f["need"]):
			continue
		var gap := f.duplicate()
		gap["final"] = fin
		gap["ring_verdict"] = per.get(int(f["ring"]), "ok")
		gap["kind"] = classify(contra, int(f["ring"]), String(f["type"]), String(gap["ring_verdict"]), String(sol["verdict"]))
		gaps.append(gap)
	out["gaps"] = gaps
	return out


## 一个缺口归哪类：配置矛盾优先（与拓扑无关）；这一环单看无解 = 容量不足；
## 单看有解、联合（含跨环禁邻）无解 = 容量不足（跨环）；联合有解 = 选点先后冲突；其余未知
static func classify(contra: Array[Dictionary], ring: int, type: String, ring_verdict: String, joint: String) -> String:
	for c in contra:
		if int(c["ring"]) == ring and (String(c["type"]) == "" or String(c["type"]) == type):
			return CONTRADICTION
	if ring_verdict == "none":
		return CAPACITY
	if ring_verdict != "ok":
		return UNKNOWN
	match joint:
		"none":
			return CAPACITY_CROSS
		"ok":
			return ORDER
	return UNKNOWN


## 一个种子：像原生成器一样逐次尝试，第一次通过就停（[param all] 真则 32 次都跑完，供抽样统计）
static func run_seed(cfg: RingMapConfig, base_seed: int, attempts: int = MapGenerator.MAX_ATTEMPTS, all: bool = false) -> Dictionary:
	var tries: Array[Dictionary] = []
	var first := -1
	var t0 := Time.get_ticks_msec()
	for i in maxi(1, attempts):
		var a := attempt(cfg, base_seed, i)
		tries.append(a)
		if bool(a["pass"]) and first < 0:
			first = i + 1
			if not all:
				break
	return {"seed": base_seed, "ok": first > 0, "attempts": first if first > 0 else tries.size(), "tries": tries, "ms": Time.get_ticks_msec() - t0}


## 一份配置多个种子 → 结论与依据
static func survey(cfg: RingMapConfig, seeds: Array, attempts: int = MapGenerator.MAX_ATTEMPTS) -> Dictionary:
	var runs: Array[Dictionary] = []
	for s in seeds:
		runs.append(run_seed(cfg, int(s), attempts))
	return {"contra": config_check(cfg), "runs": runs, "verdict": verdict(config_check(cfg), runs)}


## 整份配置的结论。只有「配置本身矛盾」能说整份无解；其余只说抽到的拓扑
static func verdict(contra: Array[Dictionary], runs: Array[Dictionary]) -> Dictionary:
	var kinds := {}
	var topo := {"ok": 0, "none": 0, "unknown": 0}
	var passed := 0
	var exhausted := 0
	var tries := 0
	for run in runs:
		if bool(run["ok"]):
			passed += 1
		else:
			exhausted += 1
		for a: Dictionary in run["tries"]:
			tries += 1
			if a.has("topo"):
				topo[String(a["topo"])] = int(topo.get(String(a["topo"]), 0)) + 1
			for gp: Dictionary in a["gaps"]:
				kinds[gp["kind"]] = int(kinds.get(gp["kind"], 0)) + 1
	var head := ""
	if not contra.is_empty():
		head = CONTRADICTION
	elif passed > 0 and exhausted > 0:
		head = SAMPLING
	elif passed > 0:
		head = "可出图"
	elif int(topo["ok"]) > 0:
		head = "未出图，但有拓扑放宽后可行（%s）" % ORDER
	elif int(topo["unknown"]) > 0:
		head = UNKNOWN
	else:
		head = "抽到的拓扑全部%s（不推出整份配置无解）" % CAPACITY
	return {"head": head, "passed": passed, "exhausted": exhausted, "tries": tries, "topo": topo, "kinds": kinds}
#endregion


#region 配置样例（章节资产复制一份再改）
const CHAPTER := "res://data/chapters/free_mode.tres"


static func real(scale: StringName) -> RingMapConfig:
	var base: RingMapConfig = (load(CHAPTER) as ChapterDef).map_source.generator_config
	var p := base.scale_by_id(scale)
	var cfg: RingMapConfig = base.duplicate(true)
	cfg.apply_scale(scale, int(p.rings.x))
	return cfg


## 五环样例，每环同一份配额
static func uniform(q: Dictionary) -> RingMapConfig:
	var cfg := RingMapConfig.sample(5)
	for spec in cfg.rings:
		spec.quota = q.duplicate(true)
	return cfg
#endregion


#region 原流程对照（只对原流程能结束的配置调用）
## 原生成器照常 generate；副本逐次尝试。比尝试次数、最终各点类型（传送点不改类型）
static func host_compare(cfg: RingMapConfig, base_seed: int) -> Dictionary:
	var gen := RingMapGenerator.new()
	var hg := gen.generate(cfg, base_seed)
	var mine := run_seed(cfg, base_seed)
	var last: Dictionary = mine["tries"][-1]
	var same_types := hg != null and bool(mine["ok"]) and str(types_of(hg)) == str(last.get("types", {}))
	return {"host_attempts": gen.attempts_used, "attempts": mine["attempts"], "attempts_same": gen.attempts_used == int(mine["attempts"]),
		"host_ok": hg != null, "ok": mine["ok"], "types_same": same_types, "host_hash": str(hg.to_dict()).hash() if hg != null else 0}
#endregion
