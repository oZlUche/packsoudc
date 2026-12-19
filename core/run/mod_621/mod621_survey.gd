## MOD-621：独立副本上的整次生成（原 MapGenerator.generate 照抄：同一 derive_seed、同一上限；用尽不 push_error）、
## 逐轮对照与交错计时。plain = 原补位照抄，reuse = 复用可达范围；original = 原生成器原入口（只拿来对照成图与计时）。
class_name Mod621Survey
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const ROOTS := [5301, 5380]
const SCALES := ["medium", "large"]


static func config(scale: String) -> RingMapConfig:
	var base: RingMapConfig = (load(CHAPTER) as ChapterDef).map_source.generator_config
	var c: RingMapConfig = base.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


## 整次生成。hooks = {pre, round}（可空）。返回 {dict, attempts_used, tally, rows, typers, rng_states, us, cover_us, stats}
static func run(cfg: RingMapConfig, base_seed: int, reuse: bool, log_rounds: bool, hooks: Dictionary = {},
		attempts: int = MapGenerator.MAX_ATTEMPTS) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var gen := Mod621Gen.new()
	gen.reuse = reuse
	gen.log_rounds = log_rounds
	gen.pre_hook = hooks.get("pre", Callable())
	gen.round_hook = hooks.get("round", Callable())
	var rng := RandomNumberGenerator.new()
	var tally := {}
	var rows: Array = []
	var out := {"dict": "", "attempts_used": 0, "rows": rows}
	for i in maxi(1, attempts):
		out.attempts_used = i + 1
		rng.seed = MapGenerator.derive_seed(base_seed, i)
		gen.build_note = ""
		var before := gen.typers.size()
		var graph := gen.build(cfg, rng)
		var v := MapValidation.new()
		if graph == null:
			v.fail(&"build", gen.build_note if gen.build_note != "" else "生成器没能造出图")
		else:
			gen.validate(graph, v)
		var failures: Array = []
		for f in v.failures:
			failures.append([String(f["rule"]), String(f["message"])])
		rows.append({"i": i, "typer": gen.typers.size() > before, "failures": failures, "rng": rng.state})
		if v.ok():
			out.dict = var_to_str(graph.to_dict())
			break
		var t := v.tally()
		for r in t:
			tally[String(r)] = int(tally.get(String(r), 0)) + int(t[r])
	out.us = Time.get_ticks_usec() - t0
	out.tally = tally
	out.typers = gen.typers
	var st := {"cover_us": 0, "build_us": 0, "sig_us": 0, "hits": 0, "misses": 0, "peak": 0, "invalidations": 0, "checks": 0, "rounds": 0}
	for ty in gen.typers:
		var m: Mod621Typer = ty
		for k in ["cover_us", "build_us", "sig_us", "hits", "misses", "invalidations", "checks"]:
			st[k] = int(st[k]) + int(m.get(k))
		st.peak = maxi(int(st.peak), m.peak)
		st.rounds = int(st.rounds) + m.rounds.size()
	out.stats = st
	return out


static func original(cfg: RingMapConfig, base_seed: int) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var gen := RingMapGenerator.new()
	var g := gen.generate(cfg, base_seed)
	var us := Time.get_ticks_usec() - t0
	var tally := {}
	for r in gen.failure_tally:
		tally[String(r)] = int(gen.failure_tally[r])
	return {"dict": var_to_str(g.to_dict()) if g != null else "", "attempts_used": gen.attempts_used, "tally": tally, "us": us}


## plain 与 reuse 的首个差异（空 = 等价）：尝试次数、每次的失败明细与随机状态、每次补位的逐轮记录（超距点、得分、入选）、
## 最终拒因、补位后随机状态、累计、成图
static func first_diff(a: Dictionary, b: Dictionary) -> String:
	if int(a.attempts_used) != int(b.attempts_used):
		return "尝试次数 %d / %d" % [a.attempts_used, b.attempts_used]
	for i in (a.rows as Array).size():
		var ra: Dictionary = a.rows[i]
		var rb: Dictionary = b.rows[i]
		if ra.failures != rb.failures:
			return "第 %d 次失败明细" % (i + 1)
		if int(ra.rng) != int(rb.rng):
			return "第 %d 次随机状态" % (i + 1)
	if (a.typers as Array).size() != (b.typers as Array).size():
		return "补位次数"
	for i in (a.typers as Array).size():
		var ta: Mod621Typer = a.typers[i]
		var tb: Mod621Typer = b.typers[i]
		if ta.rounds.size() != tb.rounds.size():
			return "第 %d 次补位轮数 %d / %d" % [i + 1, ta.rounds.size(), tb.rounds.size()]
		for r in ta.rounds.size():
			var x: Dictionary = ta.rounds[r]
			var y: Dictionary = tb.rounds[r]
			for k in ["t", "over", "gain", "best", "best_gain"]:
				if x[k] != y[k]:
					return "第 %d 次补位第 %d 轮 %s" % [i + 1, r + 1, k]
		if ta.finals != tb.finals:
			return "第 %d 次补位最终拒因" % (i + 1)
		if ta.rng_state != tb.rng_state:
			return "第 %d 次补位后随机状态" % (i + 1)
	if a.tally != b.tally:
		return "累计"
	if String(a.dict) != String(b.dict):
		return "成图"
	return ""


## 与原入口比：成图、尝试次数、累计
static func diff_original(o: Dictionary, a: Dictionary) -> String:
	var why := PackedStringArray()
	if String(o.dict) != String(a.dict):
		why.append("成图")
	if int(o.attempts_used) != int(a.attempts_used):
		why.append("尝试次数")
	if o.tally != a.tally:
		why.append("累计")
	return ", ".join(why)


## 一次整次生成里最终拒因的计数（t:拒因 -> 次）
static func finals_of(res: Dictionary) -> Dictionary:
	var out := {}
	for ty in res.typers:
		var m: Mod621Typer = ty
		for t in m.finals:
			var key := "%s:%s" % [t, m.finals[t]]
			out[key] = int(out.get(key, 0)) + 1
	return out


## 钩子：开补位前把一部分边改成单向（按 id 取模挑，两种走法一样）
static func one_way_hooks(every: int) -> Dictionary:
	return {"pre": func(g: MapGraph) -> void:
		for i in g.edges.size():
			var e: MapEdge = g.edges[i]
			if i % every == 0 and not e.is_portal():
				e.directed = true}


## 钩子：补位每满 at 轮，删掉第一条「两端都还有别的路」的边，或就地翻转一条边的方向（版本号不变，只能靠签名发现）
static func topology_hooks(at: int, flip: bool) -> Dictionary:
	return {"round": func(g: MapGraph, _t: String, rno: int) -> void:
		if rno % at != 0:
			return
		for e in g.edges:
			if flip:
				if not e.directed:
					e.directed = true
					return
				continue
			if g.edges_of(e.from_id).size() > 2 and g.edges_of(e.to_id).size() > 2:
				g.remove_edge(e)
				return}


static func median(xs: Array) -> float:
	return percentile(xs, 0.5)


static func percentile(xs: Array, p: float) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	var idx := clampi(int(ceil(p * s.size())) - 1, 0, s.size() - 1)
	return float(s[idx])
