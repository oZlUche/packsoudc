## MOD-578：自由模式 medium / large 原配置，种子 5301～5380，照生成器的重试法逐次 build（不经 generate），
## 每一次走到填类型的尝试都在同一张占位图、同一个随机流位置上重放 assign：原版、只计阶段、计阶段加记账三种，
## 先核最终图与随机流一样（预热），再计时两轮。按种子的结局分组：首次成功、有覆盖重试、其他拒因。
## 只读：不改配置与分配器，不加缓存，不跑已知会卡住的构造配置，不写文件。
class_name Mod578Survey
extends RefCounted

const GEN := preload("res://core/run/mod_578/mod578_capture_gen.gd")
const TIMER := preload("res://core/run/mod_578/mod578_stage_timer.gd")
const COUNTER := preload("res://core/run/mod_578/mod578_work_counter.gd")

const SEED0 := 5301
const SEED1 := 5380
const GROUPS := ["first", "coverage", "other", "none"]


## [[名字, 配置]]：章节资产照 MapSource 的做法复制一份再套规模（不改资产）
static func configs() -> Array:
	var base: RingMapConfig = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config
	var out: Array = []
	for sid in [&"medium", &"large"]:
		var p := base.scale_by_id(sid)
		var cfg: RingMapConfig = base.duplicate(true)
		cfg.apply_scale(sid, int(p.rings.x))
		out.append([String(sid), cfg])
	return out


## 一个种子：逐次 build，记每次尝试的结局与填类型前的快照
static func build_seed(cfg: RingMapConfig, s: int) -> Dictionary:
	var gen = GEN.new()
	var rng := RandomNumberGenerator.new()
	var attempts: Array = []
	var ok_at := -1
	for i in MapGenerator.MAX_ATTEMPTS:
		rng.seed = MapGenerator.derive_seed(s, i)
		var had: int = gen.tries.size()
		var g: MapGraph = gen.build(cfg, rng)
		var cap: Dictionary = gen.tries[-1] if gen.tries.size() > had else {}
		var a := {"attempt": i, "cap": cap, "built": g != null, "rules": {}}
		if g != null:
			var v := MapValidation.new()
			gen.validate(g, v)
			a.rules = v.tally()
			a.types = types_of(g) if not cap.is_empty() else []
			if v.ok():
				attempts.append(a)
				ok_at = i
				break
		attempts.append(a)
	var group := "none"
	if ok_at == 0:
		group = "first"
	elif ok_at > 0:
		group = "other"
		for a in attempts:
			if (a.rules as Dictionary).has(&"coverage") or (a.rules as Dictionary).has("coverage"):
				group = "coverage"
	return {"seed": s, "attempts": attempts, "ok_at": ok_at, "group": group}


static func types_of(g: MapGraph) -> Array:
	var out: Array = []
	for id in g.node_ids():
		out.append(String(g.get_node(id).type))
	return out


## 在快照上重放一次 assign；返回 {graph, typer, usec, state}
static func replay(cfg: RingMapConfig, cap: Dictionary, typer: RingTypeAssigner) -> Dictionary:
	var g := MapGraph.from_dict((cap.pre as Dictionary).duplicate(true))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cap.seed)
	rng.state = int(cap.state)
	var t0 := Time.get_ticks_usec()
	typer.assign(g, cfg, rng)
	return {"graph": g, "typer": typer, "usec": Time.get_ticks_usec() - t0, "state": rng.state}


## 两份重放结果的第一个不同：类型按节点号比，再比随机流状态，再比整张图；都一样返回空
static func first_diff(a: Dictionary, b: Dictionary) -> String:
	var ga: MapGraph = a.graph
	var gb: MapGraph = b.graph
	for id in ga.node_ids():
		if gb.get_node(id) == null or ga.get_node(id).type != gb.get_node(id).type:
			return "节点 %d 类型" % id
	if int(a.state) != int(b.state):
		return "随机流状态"
	if ga.to_dict() != gb.to_dict():
		return "整张图"
	return ""


## 跑一档配置的全部种子：分组、预热核对、两轮计时、记账汇总
static func run(cfg: RingMapConfig, seed0: int = SEED0, seed1: int = SEED1, rounds := 2) -> Dictionary:
	var seeds: Array = []
	for s in range(seed0, seed1 + 1):
		seeds.append(build_seed(cfg, s))
	var out := {"seeds": seeds.size(), "groups": {}, "tries": 0, "diffs": [], "orig_match": 0, "rules": {},
		"work": {}, "by_stage": {}, "puts": {}, "stages_warm": {}, "rounds": []}
	for gname in GROUPS:
		out.groups[gname] = {"seeds": 0, "tries": 0, "plain_usec": 0}
	# 预热 + 核对：原版 / 只计阶段 / 计阶段加记账三份结果一样，且和生成时那次一样
	var caps: Array = []
	for sd in seeds:
		var grp: Dictionary = out.groups[sd.group]
		grp.seeds += 1
		for a in sd.attempts:
			for k in (a.rules as Dictionary):
				out.rules[String(k)] = int(out.rules.get(String(k), 0)) + int(a.rules[k])
			if (a.cap as Dictionary).is_empty():
				continue
			caps.append([sd.group, a.cap])
			grp.tries += 1
			out.tries += 1
			var p := replay(cfg, a.cap, RingTypeAssigner.new())
			var t := replay(cfg, a.cap, TIMER.new())
			var c := replay(cfg, a.cap, COUNTER.new())
			if (a.get("types", []) as Array) == types_of(p.graph):
				out.orig_match += 1
			for pair in [["只计阶段", t], ["计阶段加记账", c]]:
				var d := first_diff(p, pair[1])
				if d != "":
					out.diffs.append("种子 %d 尝试 %d %s：%s" % [int(sd.seed), int(a.attempt), pair[0], d])
			_merge_work(out, c.typer)
	for _r in rounds:
		var row := {"plain": 0, "timer": 0, "counter": 0, "stages": {}, "stages_counter": {}}
		for e in caps:
			var p := replay(cfg, e[1], RingTypeAssigner.new())
			var t := replay(cfg, e[1], TIMER.new())
			var c := replay(cfg, e[1], COUNTER.new())
			row.plain += int(p.usec)
			row.timer += int(t.usec)
			row.counter += int(c.usec)
			(out.groups[e[0]] as Dictionary).plain_usec += int(p.usec)
			for st in t.typer.stage_usec:
				row.stages[st] = int(row.stages.get(st, 0)) + int(t.typer.stage_usec[st])
			for st in c.typer.stage_usec:
				row.stages_counter[st] = int(row.stages_counter.get(st, 0)) + int(c.typer.stage_usec[st])
		out.rounds.append(row)
	return out


static func _merge_work(out: Dictionary, c) -> void:
	for h in c.work:
		var dst: Dictionary = (out.work as Dictionary).get_or_add(h, {})
		for k in c.work[h]:
			dst[k] = int(dst.get(k, 0)) + int(c.work[h][k])
	for st in c.by_stage:
		var per: Dictionary = (out.by_stage as Dictionary).get_or_add(st, {})
		for h in c.by_stage[st]:
			var dst: Dictionary = per.get_or_add(h, {})
			for k in c.by_stage[st][h]:
				dst[k] = int(dst.get(k, 0)) + int(c.by_stage[st][h][k])
	for st in c.puts:
		out.puts[st] = int(out.puts.get(st, 0)) + int(c.puts[st])
	for st in c.stage_usec:
		out.stages_warm[st] = int(out.stages_warm.get(st, 0)) + int(c.stage_usec[st])
