## MOD-586：补下限循环的对照与小图遍历。只读：章节资产复制一份再用，不写回。
## 1. 原配置（自由模式中型、大型）与构造「三类各 1」：有界副本与原流程比类型和随机流；
## 2. 构造「五环精英下限 3」种子 1、2：只进有界副本（原流程会原地打转），交没进展的逐次记录、结束原因、后续校验与随机差异；
## 3. 遍历小图：同一套改法下有没有解，对照副本的结局。
class_name Mod586Survey
extends RefCounted

const GEN := preload("res://core/run/mod_586/mod586_capture_gen.gd")
const BOUNDED := preload("res://core/run/mod_586/mod586_bounded.gd")

const REAL_SEEDS := [1, 2, 3, 4]
const TIGHT_SEEDS := [1, 2, 3, 4, 5, 6]
const STALL_SEEDS := [1, 2]
const TINY_SEEDS := 20
const BRUTE_BUDGET := 5000
## 工具单项限时（毫秒）：超了单列为工具超时，不算结论
const TOOL_LIMIT_MS := 20000


## [[名字, 配置, 原流程能不能直接跑]]。章节资产照 MapSource 的做法复制一份再套规模（不改资产）
static func configs() -> Array:
	var base: RingMapConfig = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config
	var out: Array = []
	for sid in [&"medium", &"large"]:
		var p := base.scale_by_id(sid)
		var cfg: RingMapConfig = base.duplicate(true)
		cfg.apply_scale(sid, int(p.rings.x))
		out.append(["原配置 " + String(sid), cfg, true])
	out.append(["构造：三类各 1", tight(), false])
	return out


## 每环 elite、rest、shop 都恰好 1 个：补缺循环真有活干，多数种子能跑完
static func tight() -> RingMapConfig:
	var cfg := RingMapConfig.sample(5)
	for spec in cfg.rings:
		spec.quota = {"elite": [1, 1], "rest": [1, 1], "shop": [1, 1]}
	return cfg


## 五环、每环精英至少 3 个（MOD-537 的卡住配置）
static func stall() -> RingMapConfig:
	var cfg := RingMapConfig.sample(5)
	for spec in cfg.rings:
		spec.quota = {"elite": [3, 3], "rest": [0, 1], "shop": [0, 1]}
	return cfg


## 种子 s 第 0 次尝试在填类型之前的快照；构造配置记完就换成下限 0 的样例，免得生成器自己卡住
static func capture(cfg: RingMapConfig, s: int, swap: bool) -> Dictionary:
	var gen = GEN.new()
	if swap:
		gen.safe_cfg = RingMapConfig.sample(cfg.ring_count())
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(s, 0)
	gen.build(cfg, rng)
	return gen.tries[0] if not gen.tries.is_empty() else {}


static func _rng_at(cap: Dictionary) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cap.seed)
	rng.state = int(cap.state)
	return rng


## 在快照上整套重放一次：typer 为 null 时用原来的 RingTypeAssigner
static func replay(cfg: RingMapConfig, cap: Dictionary, typer: RingTypeAssigner) -> Dictionary:
	var g := MapGraph.from_dict((cap.pre as Dictionary).duplicate(true))
	var rng := _rng_at(cap)
	var tp: RingTypeAssigner = typer if typer != null else RingTypeAssigner.new()
	tp.assign(g, cfg, rng)
	return {"graph": g, "typer": tp, "state": rng.state}


static func types_of(g: MapGraph) -> Array:
	var out: Array = []
	for id in g.node_ids():
		out.append(String(g.get_node(id).type))
	return out


## 原流程能不能放心跑：副本里没有「只有原类型」与「达到有界上限」的循环
static func original_ends(b: Mod586Bounded) -> bool:
	for row in b.loops:
		if row.exit == Mod586Bounded.ONLY_SAME or row.exit == Mod586Bounded.CAPPED:
			return false
	return true


static func validate(cfg: RingMapConfig, g: MapGraph) -> Dictionary:
	var gen := RingMapGenerator.new()
	gen._cfg = cfg
	var v := MapValidation.new()
	gen.validate(g, v)
	var out := {}
	var t := v.tally()
	for k in t:
		out[String(k)] = t[k]
	return out


## 一个快照：副本先跑；原流程能结束才跑原流程并逐项比
static func compare(cfg: RingMapConfig, cap: Dictionary) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var b := BOUNDED.new()
	var rb := replay(cfg, cap, b)
	var res := {"loops": b.loops, "draws": b.draws, "ran_original": false, "same_types": false,
		"same_state": false, "diff": 0}
	if original_ends(b):
		var ro := replay(cfg, cap, null)
		res.ran_original = true
		var ta := types_of(rb.graph)
		var tb := types_of(ro.graph)
		for i in ta.size():
			if ta[i] != tb[i]:
				res.diff = int(res.diff) + 1
		res.same_types = ta == tb
		res.same_state = int(rb.state) == int(ro.state)
	res.ms = Time.get_ticks_msec() - t0
	return res


## 卡住配置的一个种子：只进副本；后续校验；与下限 0 的原流程比随机差异
static func stall_case(s: int) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var cfg := stall()
	var cap := capture(cfg, s, true)
	if cap.is_empty():
		return {"seed": s, "error": "没拿到快照", "ms": Time.get_ticks_msec() - t0}
	var b := BOUNDED.new()
	var rb := replay(cfg, cap, b)
	var plain := RingMapConfig.sample(5)
	var ro := replay(plain, cap, null)
	var ta := types_of(rb.graph)
	var tb := types_of(ro.graph)
	var diff := 0
	for i in ta.size():
		if ta[i] != tb[i]:
			diff += 1
	var noop_trace: Array = []
	for row in b.trace:
		if not bool(row.took):
			noop_trace.append(row)
	return {"seed": s, "loops": b.loops, "trace": b.trace, "noop_trace": noop_trace, "draws": b.draws,
		"rules": validate(cfg, rb.graph), "diff_vs_plain": diff, "state_same_as_plain": int(rb.state) == int(ro.state),
		"original_ends": original_ends(b), "ms": Time.get_ticks_msec() - t0}


#region 遍历小图

static func _node(g: MapGraph, id: int, type: String, danger := 0) -> void:
	var n := MapNode.new()
	n.id = id
	n.type = StringName(type)
	n.danger = danger
	n.layout = {"ring": 1}
	g.add_node(n)


static func _tiny_cfg(quota: Dictionary) -> RingMapConfig:
	var cfg := RingMapConfig.sample(1)
	cfg.rings[0].quota = quota
	return cfg


## [{name, kind, g, cfg}]：kind 是本卡想看的情形
static func tiny_cases() -> Array:
	var out: Array = []
	# 1 只有原类型：两头是精英、中间挨着它们改不成精英
	var g1 := MapGraph.new()
	_node(g1, 1, "elite")
	_node(g1, 2, "battle")
	_node(g1, 3, "elite")
	g1.connect_nodes(1, 2)
	g1.connect_nodes(2, 3)
	out.append({"name": "三点链 精英-战斗-精英，精英至少 3", "kind": "只有原类型", "g": g1, "cfg": _tiny_cfg({"elite": [3, 3]})})
	# 2 动态禁邻：三点链全是战斗，精英至少 2；先挑中间就把两头禁掉
	var g2 := MapGraph.new()
	for i in 3:
		_node(g2, i + 1, "battle")
	g2.connect_nodes(1, 2)
	g2.connect_nodes(2, 3)
	out.append({"name": "三点链全战斗，精英至少 2", "kind": "动态禁邻", "g": g2, "cfg": _tiny_cfg({"elite": [2, 2]})})
	# 3 抢用：两个孤点，一个在高危（不放休息）；精英、休息各至少 1，精英先补
	var g3 := MapGraph.new()
	_node(g3, 1, "battle")
	_node(g3, 2, "battle", 5)
	out.append({"name": "两孤点（一个高危），精英、休息各 1", "kind": "多个类型抢最后一处", "g": g3,
		"cfg": _tiny_cfg({"elite": [1, 1], "rest": [1, 1]})})
	# 4 没进展：五个孤点一个已是精英，精英至少 3
	var g4 := MapGraph.new()
	_node(g4, 1, "elite")
	for i in 4:
		_node(g4, i + 2, "battle")
	out.append({"name": "五孤点（一个精英），精英至少 3", "kind": "尚有可改点但本次没进展", "g": g4, "cfg": _tiny_cfg({"elite": [3, 3]})})
	# 5 判定未决：三十点环、精英至少 16（最多放 15 个互不相邻的），遍历超预算
	var g5 := MapGraph.new()
	for i in 30:
		_node(g5, i + 1, "battle")
	for i in 30:
		g5.connect_nodes(i + 1, (i + 1) % 30 + 1)
	out.append({"name": "三十点环全战斗，精英至少 16", "kind": "判定未决", "g": g5, "cfg": _tiny_cfg({"elite": [16, 16]})})
	return out


## 一个小图、一个种子：副本跑配额一步；能结束再跑原流程比；结局
static func tiny_run(c: Dictionary, s: int) -> Dictionary:
	var g: MapGraph = MapGraph.from_dict((c.g as MapGraph).to_dict())
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var b := BOUNDED.new()
	b.prepare(g, c.cfg, rng)
	b.quota_only()
	var res := {"seed": s, "exit": Mod586Bounded.DONE, "tags": [], "noop": 0, "ran_original": false, "same": false}
	for row in b.loops:
		if row.exit != Mod586Bounded.DONE and res.exit == Mod586Bounded.DONE:
			res.exit = row.exit
		res.noop = int(res.noop) + int(row.noop)
		for tg in row.tags:
			if not (res.tags as Array).has(tg):
				(res.tags as Array).append(tg)
	if original_ends(b):
		var g2: MapGraph = MapGraph.from_dict((c.g as MapGraph).to_dict())
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = s
		var o := BOUNDED.new()
		o.bounded = false
		o.prepare(g2, c.cfg, rng2)
		o.quota_only()
		res.ran_original = true
		res.same = types_of(g) == types_of(g2) and rng.state == rng2.state
	return res


static func brute_of(c: Dictionary, budget: int = BRUTE_BUDGET) -> Dictionary:
	var g: MapGraph = MapGraph.from_dict((c.g as MapGraph).to_dict())
	var b := BOUNDED.new()
	b.prepare(g, c.cfg, RandomNumberGenerator.new())
	var t0 := Time.get_ticks_msec()
	var res := b.brute(budget)
	res.ms = Time.get_ticks_msec() - t0
	return res


## 副本结局对遍历：补够 / 有解却提前退出 / 无解 / 判定未决
static func verdict(run: Dictionary, brute: Dictionary) -> String:
	if run.exit == Mod586Bounded.DONE:
		return "补够"
	if brute.result == "有解":
		return "有解却提前退出"
	if brute.result == "无解":
		return "无解"
	return "判定未决"


static func tiny_survey() -> Array:
	var out: Array = []
	for c in tiny_cases():
		var br := brute_of(c)
		var tally := {}
		var exits := {}
		var tags := {}
		var same := 0
		var ran := 0
		for s in range(1, TINY_SEEDS + 1):
			var r := tiny_run(c, s)
			var v := verdict(r, br)
			tally[v] = int(tally.get(v, 0)) + 1
			exits[r.exit] = int(exits.get(r.exit, 0)) + 1
			for tg in r.tags:
				tags[tg] = int(tags.get(tg, 0)) + 1
			if r.ran_original:
				ran += 1
				if r.same:
					same += 1
		out.append({"name": c.name, "kind": c.kind, "brute": br, "verdicts": tally, "exits": exits, "tags": tags,
			"ran": ran, "same": same})
	return out

#endregion
