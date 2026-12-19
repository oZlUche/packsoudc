## MOD-533：路线校准（_calibrate_routes）每轮的试换、胜出节点与停止条件。
## 实图：真实生成器（RingMapConfig.sample(N)）原样生成，拓扑齐了、类型分配开始前存下整张图与随机数状态（Mod533Gen），
## 用记录版类型分配（Mod533Typer）以同一随机数状态重跑 assign，核最终类型与路线分 = 真实生成；再跑类型校验与整图校验。
## 构造图：按小表手搭（每点给环、类型、危险、区），写路线与风格、配置、锁定点与配额，宿主实例按 assign 开头摆好，只跑 _calibrate_routes。
## 独立账只用校准开始时的类型表、锁定点、边表、路线与配置：每轮从全图重算各路线风险、收益与独占构成、档位偏差、性价比离散与 mix 偏差，
## 自己判能不能改（锁定、配额、必须型、min_share、禁止相邻、必须型只进 mix 列了它的路线），逐个候选逐个类型试换后复原，
## 取严格优于当前最好的第一个；列每轮的基准分、试换清单、胜出节点与停止原因，与宿主每轮的增量打分和实际改型对照。
class_name Mod533Bench
extends RefCounted

const EPS := 1e-6
const TOL := 1e-9

var cfg: Dictionary
var spec: Dictionary = {}
var real := false
var graph: MapGraph = null
var built: MapGraph = null
var typer: Mod533Typer = null
var conf: RingMapConfig = null
var gen: Mod533Gen = null


static func small(p: Dictionary, raw: Variant = {}) -> Mod533Bench:
	var b := Mod533Bench.new()
	b.cfg = Mod533Keys.resolve(raw)
	b.spec = p.duplicate(true)
	for k in ["edges", "fixed", "no_adjacent"]:
		if not b.spec.has(k):
			b.spec[k] = []
	if not b.spec.has("quota"):
		b.spec.quota = {}
	if not b.spec.has("ev_tol"):
		b.spec.ev_tol = 0.25
	return b


static func real_map(p_seed: int, p_rings: int = 5, raw: Variant = {}) -> Mod533Bench:
	var b := Mod533Bench.new()
	b.cfg = Mod533Keys.resolve(raw)
	b.real = true
	b.spec = {"seed": p_seed, "rings": p_rings}
	return b


#region 宿主
func host() -> Dictionary:
	return _host_real() if real else _host_small()


static func base_conf() -> RingMapConfig:
	var c := RingMapConfig.new()
	c.type_risk = {"battle": 1.0, "elite": 2.2, "event": 0.3, "random": 0.8, "search": 0.4}
	c.type_reward = {"battle": 1.0, "elite": 3.0, "event": 0.6, "random": 0.8, "search": 0.6}
	return c


func _host_small() -> Dictionary:
	graph = MapGraph.new()
	for row in spec.nodes:
		var n := MapNode.new()
		n.id = int(row[0])
		n.layout = {"ring": int(row[1])}
		n.type = StringName(row[2])
		n.danger = int(row[3]) if row.size() > 3 else 0
		n.zone = int(row[4]) if row.size() > 4 else 0
		graph.add_node(n)
	for e in spec.edges:
		graph.connect_nodes(int(e[0]), int(e[1]))
	for r in spec.routes:
		graph.routes.append({"node_ids": (r.ids as Array).duplicate(), "style": String(r.style)})
	conf = base_conf()
	for i in 3:
		var rs := RingSpec.new()
		var ring := 3 - i
		if spec.quota.has(ring):
			rs.quota = (spec.quota[ring] as Dictionary).duplicate(true)
		conf.rings.append(rs)
	conf.no_adjacent = (spec.no_adjacent as Array).duplicate(true)
	conf.ev_tolerance = float(spec.ev_tol)
	for k in spec.get("risk", {}):
		conf.type_risk[k] = float(spec.risk[k])
	for k in spec.get("reward", {}):
		conf.type_reward[k] = float(spec.reward[k])
	var styles: Array[RouteStyle] = []
	for sid in spec.styles:
		var s := RouteStyle.new()
		var d: Dictionary = spec.styles[sid]
		s.id = StringName(sid)
		s.mix = (d.get("mix", {}) as Dictionary).duplicate()
		s.min_share = (d.get("min_share", {}) as Dictionary).duplicate()
		s.risk_band = Vector2(d.risk[0], d.risk[1])
		s.reward_band = Vector2(d.reward[0], d.reward[1])
		styles.append(s)
	conf.routes = styles
	typer = Mod533Typer.new()
	typer._g = graph
	typer._cfg = conf
	typer._rng = RandomNumberGenerator.new()
	typer._fixed = {}
	typer._assigned = {}
	typer._haven = RingTypeAssigner._sorted_keys(conf.coverage)
	typer._mandatory = []
	for t in conf.mandatory_types:
		typer._mandatory.append(String(t))
	typer._index_routes()
	typer._by_ring = {}
	typer._counts = {}
	for id in graph.node_ids():
		var r := typer._ring(id)
		if not typer._by_ring.has(r):
			typer._by_ring[r] = [] as Array[int]
			typer._counts[r] = {}
		(typer._by_ring[r] as Array[int]).append(id)
		typer._bump(r, String(graph.get_node(id).type), 1)
	for id in spec.fixed:
		typer._fixed[int(id)] = true
	typer._calibrate_routes()
	typer._write_route_scores()
	# 构造图没有出生点、撤离点与喘气处：类型规矩只留配额与禁止相邻
	var rules := RingTypeAssigner.rules_from_config(conf)
	for k in ["extract_band", "spawn_typed_entries", "coverage"]:
		rules.erase(k)
	graph.layout_meta["type_rules"] = rules
	var v := MapValidation.new()
	RingTypeAssigner.validate(graph, v)
	return {"final": typer.after_types, "fails": v.tally()}


func _host_real() -> Dictionary:
	gen = Mod533Gen.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(int(spec.seed), 0)
	conf = RingMapConfig.sample(int(spec.rings))
	built = gen.build(conf, rng)
	if built == null:
		return {"built": false, "note": gen.build_note}
	graph = MapGraph.from_dict(gen.pre)
	typer = Mod533Typer.new()
	var r2 := RandomNumberGenerator.new()
	r2.state = gen.pre_state
	typer.assign(graph, conf, r2)
	var final := {}
	var real_types := {}
	for id in graph.node_ids():
		final[id] = String(graph.get_node(id).type)
		real_types[id] = String(built.get_node(id).type)
	var scores_same := true
	for i in graph.routes.size():
		for k in ["risk_x100", "reward_x100"]:
			if int(graph.routes[i].get(k, 0)) != int(built.routes[i].get(k, 0)):
				scores_same = false
	var v := MapValidation.new()
	RingTypeAssigner.validate(graph, v)
	var v2 := MapValidation.new()
	gen.validate(built, v2)
	return {"built": true, "final": final, "same": final == real_types and scores_same, "fails": v.tally(), "gen_fails": v2.tally()}


## 宿主每轮：第一次求分是基准，其余是试换；有改型就结束这一轮
func host_rounds() -> Dictionary:
	var rounds: Array = []
	var start := 0
	for p in typer.puts:
		rounds.append({"base": typer.evals[start].v, "trials": typer.evals.slice(start + 1, int(p.at)).map(func(e): return e.v),
			"sums": typer.evals[start].sums, "comps": typer.evals[start].comps, "pick": [int(p.id), String(p.new)], "old": String(p.old)})
		start = int(p.at)
	var stop := ""
	if not typer.cal_ran:
		stop = "not_run"
	elif graph.routes.size() < 2:
		stop = "few_routes"
	elif start < typer.evals.size():
		var tail: Array = typer.evals.slice(start)
		rounds.append({"base": tail[0].v, "trials": tail.slice(1).map(func(e): return e.v), "sums": tail[0].sums, "comps": tail[0].comps, "pick": null})
		stop = "clean" if float(tail[0].v) <= EPS else "no_gain"
	else:
		stop = "max_rounds"
	return {"rounds": rounds, "stop": stop}
#endregion


#region 独立账
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	if typer == null or not typer.cal_ran:
		return {"none": true}
	var types: Dictionary = typer.before_types.duplicate()
	var fixed := {}
	for id in typer.before_fixed:
		fixed[int(id)] = true
	var ctx := _context(fixed)
	if graph.routes.size() < 2:
		return {"rounds": [], "stop": "few_routes", "final": types, "residual": null}
	var rounds: Array = []
	var stop := "max_rounds"
	for _r in RingTypeAssigner.MAX_CALIBRATION_ROUNDS:
		var base := _violation(ctx, types)
		var row := {"base": base.v, "sums": base.sums, "comps": base.comps, "trials": [], "pairs": [], "pick": null, "below": 0}
		if base.v <= EPS:
			rounds.append(row)
			stop = "clean"
			break
		var best := float(base.v)
		var near: Array = []
		for id in ctx.candidates:
			var old := String(types[id])
			if not (ctx.swappable as Array).has(old):
				continue
			var style: RouteStyle = ctx.style_of[id]
			for t in ctx.targets:
				if t == old or not _eligible(ctx, types, id, t):
					continue
				if (ctx.mandatory as Array).has(t) and (style == null or not style.mix.has(t)):
					continue
				types[id] = t
				var v := float(_violation(ctx, types).v)
				types[id] = old
				(row.trials as Array).append(v)
				if v < float(base.v) and v >= float(base.v) - EPS:
					row.below += 1
				(row.pairs as Array).append([id, t])
				if v < best - EPS:
					best = v
					row.pick = [id, t]
				elif absf(v - best) <= EPS and row.pick != null:
					near.append([id, t, v])
		row.ties = near
		rounds.append(row)
		if row.pick == null:
			stop = "no_gain"
			break
		types[row.pick[0]] = row.pick[1]
	var residual := float(_violation(ctx, types).v)
	return {"rounds": rounds, "stop": stop, "final": types, "residual": residual}


func _context(fixed: Dictionary) -> Dictionary:
	var routes_of := {}
	for i in graph.routes.size():
		for id in graph.routes[i]["node_ids"]:
			(routes_of.get_or_add(int(id), []) as Array).append(i)
	var haven: Array = conf.coverage.keys().map(func(x): return String(x))
	var mandatory: Array = conf.mandatory_types.map(func(x): return String(x))
	var keys: Array = conf.type_risk.keys().map(func(x): return String(x))
	keys.sort()
	var targets: Array = []
	var swappable: Array = []
	for t in keys:
		if haven.has(t) or ["core", "spawn", "extract", "junction"].has(t):
			continue
		targets.append(t)
		if not mandatory.has(t):
			swappable.append(t)
	var ids: Array = graph.node_ids()
	ids.sort()
	var candidates: Array = []
	var style_of := {}
	for id in ids:
		if fixed.has(id) or not routes_of.has(id) or (routes_of[id] as Array).size() != 1:
			continue
		if graph.get_node(id).zone == 0 and swappable.has(String(typer.before_types[id])):
			candidates.append(id)
			style_of[id] = _style(int(routes_of[id][0]))
	var adj := {}
	for id in ids:
		adj[id] = []
	for e in graph.edges:
		if not (e as MapEdge).is_portal():
			(adj[e.from_id] as Array).append(e.to_id)
			(adj[e.to_id] as Array).append(e.from_id)
	return {"fixed": fixed, "routes_of": routes_of, "haven": haven, "mandatory": mandatory, "targets": targets, "swappable": swappable,
		"candidates": candidates, "style_of": style_of, "adj": adj, "ids": ids}


func _style(ri: int) -> RouteStyle:
	var sid := StringName(String(graph.routes[ri].get("style", "")))
	for s in conf.routes:
		if s != null and s.id == sid:
			return s
	return null


func _score(id: int, t: String) -> Array:
	var n := graph.get_node(id)
	var risk := float(conf.type_risk.get(t, 0.0))
	var reward := float(conf.type_reward.get(t, 0.0))
	if t == "search":
		risk *= conf.reference_searches
		reward *= conf.reference_searches
	var d := clampi(n.danger, 0, 99)
	if not conf.danger_risk_multiplier.is_empty():
		risk *= conf.danger_risk_multiplier[mini(d, conf.danger_risk_multiplier.size() - 1)]
	if not conf.danger_reward_multiplier.is_empty():
		reward *= conf.danger_reward_multiplier[mini(d, conf.danger_reward_multiplier.size() - 1)]
	return [risk, reward]


## 从全图重算：各路线风险 / 收益和、独占构成，档位偏差 + mix 偏差 × 0.08 + 性价比离散超出容差
func _violation(ctx: Dictionary, types: Dictionary) -> Dictionary:
	var sums: Array = []
	var comps: Array = []
	for i in graph.routes.size():
		var risk := 0.0
		var reward := 0.0
		var comp := {}
		for id in graph.routes[i]["node_ids"]:
			var s := _score(int(id), String(types[int(id)]))
			risk += s[0]
			reward += s[1]
			if (ctx.routes_of[int(id)] as Array).size() == 1 and graph.get_node(int(id)).zone == 0 and not ctx.fixed.has(int(id)):
				comp[String(types[int(id)])] = int(comp.get(String(types[int(id)]), 0)) + 1
		sums.append({"risk": risk, "reward": reward})
		comps.append(comp)
	var n := sums.size()
	var mr := 0.0
	var mw := 0.0
	for s in sums:
		mr += s.risk
		mw += s.reward
	mr = maxf(mr / maxi(1, n), 1e-6)
	mw = maxf(mw / maxi(1, n), 1e-6)
	var ratios: Array = sums.map(func(s): return s.reward / maxf(s.risk, 1e-6))
	var total := 0.0
	for i in n:
		var st := _style(i)
		if st == null:
			continue
		total += _out(sums[i].risk / mr, st.risk_band) + _out(sums[i].reward / mw, st.reward_band)
		total += 0.08 * _mixdev(comps[i], st)
	var mean_ratio := 0.0
	for r in ratios:
		mean_ratio += r
	mean_ratio = maxf(mean_ratio / maxi(1, n), 1e-6)
	var spread: float = (ratios.max() - ratios.min()) / mean_ratio if n > 0 else 0.0
	total += maxf(0.0, spread - conf.ev_tolerance)
	return {"v": total, "sums": sums, "comps": comps, "spread": spread}


static func _out(x: float, band: Vector2) -> float:
	return maxf(0.0, band.x - x) + maxf(0.0, x - band.y)


static func _mixdev(comp: Dictionary, st: RouteStyle) -> float:
	if st.mix.is_empty():
		return 0.0
	var n := 0
	for k in comp:
		n += int(comp[k])
	if n <= 0:
		return 0.0
	var tot := 0.0
	for k in st.mix:
		tot += float(st.mix[k])
	var dev := 0.0
	for k in st.mix:
		dev += absf(float(st.mix[k]) / tot - float(comp.get(String(k), 0)) / float(n))
	for k in comp:
		if not st.mix.has(k) and not st.mix.has(StringName(k)):
			dev += float(comp[k]) / float(n)
	return dev


## 能不能把 id 从现在的类型改成 t（独立判）：锁定、旧类型是必须型、配额、高危区喘气处、min_share、禁止相邻
func _eligible(ctx: Dictionary, types: Dictionary, id: int, t: String) -> bool:
	if ctx.fixed.has(id):
		return false
	var old := String(types[id])
	if (ctx.mandatory as Array).has(old):
		return false
	var n := graph.get_node(id)
	var ring := int(n.layout.get("ring", 0))
	var q_new := _quota(ring, t)
	var q_old := _quota(ring, old)
	if _count(types, ring, t) >= q_new.y or _count(types, ring, old) <= q_old.x:
		return false
	if n.danger > conf.no_haven_in_danger_above and (ctx.haven as Array).has(t):
		return false
	var st: RouteStyle = ctx.style_of.get(id)
	if st != null and (st.min_share.has(old) or st.min_share.has(StringName(old))):
		var share := float(st.min_share.get(old, st.min_share.get(StringName(old), 0.0)))
		var ri: int = ctx.routes_of[id][0]
		var have := 0
		var pool := 0
		for o in graph.routes[ri]["node_ids"]:
			var oid := int(o)
			if (ctx.routes_of[oid] as Array).size() != 1 or ctx.fixed.has(oid):
				continue
			var ty := String(types[oid])
			if (ctx.haven as Array).has(ty) or ty == "extract":
				continue
			pool += 1
			if ty == old:
				have += 1
		if float(have - 1) < share * float(pool) - 1e-6:
			return false
	for o in ctx.adj[id]:
		var other := String(types[o])
		for pr in conf.no_adjacent:
			if (String(pr[0]) == t and String(pr[1]) == other) or (String(pr[0]) == other and String(pr[1]) == t):
				return false
	return true


func _quota(ring: int, t: String) -> Vector2i:
	var rs := conf.spec_for_ring(ring)
	if rs == null:
		return Vector2i(0, 1 << 20)
	var lim: Variant = rs.quota.get(t, rs.quota.get(StringName(t), null))
	if lim == null:
		return Vector2i(0, 1 << 20)
	return Vector2i(int(lim[0]), int(lim[1]))


func _count(types: Dictionary, ring: int, t: String) -> int:
	var c := 0
	for id in types:
		if String(types[id]) == t and int(graph.get_node(id).layout.get("ring", 0)) == ring:
			c += 1
	return c
#endregion


## 宿主与独立账逐轮对照：轮数、停止原因、每轮基准分与基准时的路线分 / 构成（核试换都复原了）、试换分值逐个、胜出节点；返回首个差异
func compare(o: Dictionary, hr: Dictionary) -> Dictionary:
	var diffs: Array = []
	if o.stop != hr.stop:
		diffs.append(["stop", o.stop, hr.stop])
	if o.rounds.size() != hr.rounds.size():
		diffs.append(["rounds", o.rounds.size(), hr.rounds.size()])
	var maxdrift := 0.0
	for i in mini(o.rounds.size(), hr.rounds.size()):
		var a: Dictionary = o.rounds[i]
		var h: Dictionary = hr.rounds[i]
		maxdrift = maxf(maxdrift, absf(float(a.base) - float(h.base)))
		if absf(float(a.base) - float(h.base)) > 1e-7:
			diffs.append(["base", i, a.base, h.base])
		for ri in a.sums.size():
			if absf(float(a.sums[ri].risk) - float(h.sums[ri].risk)) > 1e-7 or absf(float(a.sums[ri].reward) - float(h.sums[ri].reward)) > 1e-7:
				diffs.append(["sums", i, ri])
			if not _comp_eq(a.comps[ri], h.comps[ri]):
				diffs.append(["comps", i, ri, a.comps[ri], h.comps[ri]])
		if (a.trials as Array).size() != (h.trials as Array).size():
			diffs.append(["trial_count", i, a.trials.size(), h.trials.size()])
		else:
			for j in a.trials.size():
				maxdrift = maxf(maxdrift, absf(float(a.trials[j]) - float(h.trials[j])))
				if absf(float(a.trials[j]) - float(h.trials[j])) > 1e-7:
					diffs.append(["trial", i, j, a.pairs[j], a.trials[j], h.trials[j]])
					break
		if a.pick != h.pick:
			diffs.append(["pick", i, a.pick, h.pick])
	return {"same": diffs.is_empty(), "first": diffs[0] if not diffs.is_empty() else null, "drift": maxdrift}


static func _comp_eq(a: Dictionary, b: Dictionary) -> bool:
	var ka := {}
	for k in a:
		if int(a[k]) != 0:
			ka[String(k)] = int(a[k])
	var kb := {}
	for k in b:
		if int(b[k]) != 0:
			kb[String(k)] = int(b[k])
	return ka == kb


## 构造图（与测试同形）。三环；路线 0 风格 combat（mix 战5 精1 事1，风险 / 收益档 1.2～1.9）走 1-2-3-4-5，多是事件点；
## 路线 1 风格 calm（mix 事1 搜1，档 0.3～0.9）走 6-7-8-9-10，多是战斗点；11 是两条路线共用的战斗点。
static func preset(name: String) -> Dictionary:
	var p := {"nodes": [[1, 3, "event"], [2, 3, "event"], [3, 2, "event"], [4, 2, "event"], [5, 1, "battle"],
			[6, 3, "battle"], [7, 3, "battle"], [8, 2, "battle"], [9, 2, "battle"], [10, 1, "event"], [11, 1, "battle"]],
		"edges": [[1, 2], [2, 3], [3, 4], [4, 5], [5, 11], [6, 7], [7, 8], [8, 9], [9, 10], [10, 11]],
		"routes": [{"ids": [1, 2, 3, 4, 5, 11], "style": "combat"}, {"ids": [6, 7, 8, 9, 10, 11], "style": "calm"}],
		"styles": {"combat": {"mix": {"battle": 5, "elite": 1, "event": 1}, "risk": [1.2, 1.9], "reward": [1.2, 1.9]},
			"calm": {"mix": {"event": 1, "search": 1}, "risk": [0.3, 0.9], "reward": [0.3, 0.9]}}}
	match name:
		"base":
			pass
		"locked":
			p.fixed = [1, 2, 6]
		"zone":
			p.nodes[2] = [3, 2, "event", 2, 1]
			p.nodes[7] = [8, 2, "battle", 2, 1]
		"shared":
			p.routes[1].ids = [6, 7, 3, 4, 10, 11]
		"no_elite":
			p.styles.combat.mix = {"battle": 5, "event": 1}
		"quota":
			p.quota = {3: {"battle": [0, 2]}, 2: {"battle": [2, 9]}}
		"adjacent":
			p.no_adjacent = [["battle", "battle"], ["elite", "battle"]]
		"min_share":
			p.styles.calm.min_share = {"battle": 0.8}
		"tie":
			p.nodes = [[1, 3, "event"], [2, 3, "event"], [5, 1, "battle"], [6, 3, "battle"], [7, 3, "battle"], [10, 1, "event"], [11, 1, "battle"]]
			p.edges = [[1, 2], [2, 5], [5, 11], [6, 7], [7, 10], [10, 11]]
			p.routes = [{"ids": [1, 2, 5, 11], "style": "combat"}, {"ids": [6, 7, 10, 11], "style": "calm"}]
		"tiny":
			# 只剩「事件 → 随机」可换：随机的风险比事件多 1e-9，改善不到 1e-6
			p.risk = {"random": 0.3 + 1e-9}
			p.reward = {"random": 0.6}
			p.styles.combat = {"risk": [0.0, 99.0], "reward": [0.0, 99.0]}
			p.styles.calm = {"risk": [0.0, 99.0], "reward": [0.0, 99.0]}
			p.ev_tol = 0.0
			p.nodes[4] = [5, 1, "event"]
			p.nodes[9] = [10, 1, "battle"]
			p.fixed = [6, 7, 8, 9, 10]
			var q := {"battle": [0, 2], "search": [0, 0]}
			p.quota = {3: q, 2: q.duplicate(), 1: q.duplicate()}
		"rounds":
			var ids: Array = []
			for i in 60:
				p.nodes.append([100 + i, 3, "event"])
				ids.append(100 + i)
			# 路线 0 有 60 个事件点、风险档够不着（1.9～1.95），每换一个战斗点都更近一点：一路换到轮数上限
			p.routes[0].ids = ids + [11]
			p.styles.combat = {"mix": {"battle": 1}, "risk": [1.9, 1.95], "reward": [0.0, 99.0]}
			p.styles.calm = {"risk": [0.0, 99.0], "reward": [0.0, 99.0]}
			p.fixed = [6, 7, 8, 9, 10]
		"one_route":
			p.routes = [p.routes[0]]
		"danger":
			p.nodes[3] = [4, 2, "event", 2]
			p.nodes[8] = [9, 2, "battle", 2]
		_:
			return {}
	return p
