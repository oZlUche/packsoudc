## MOD-537：拿 [Mod537CaptureGen] 生成，再用 [Mod537TypeSteps] 把每次尝试的类型分配重放一遍，按卡里的情形计数。
class_name Mod537TypeSurvey
extends RefCounted

const GEN := preload("res://core/run/mod_537/mod537_capture_gen.gd")
const STEPS := preload("res://core/run/mod_537/mod537_type_steps.gd")

const KEYS := [
	"maps", "tries", "rejected", "replay_same", "replay_verdict_diff",
	"quota_over_weights", "quota_fix", "quota_left", "at_limit",
	"coverage_puts", "adj_before", "adj_changed", "adj_changed_shared", "adj_both_fixed", "adj_no_replacement", "adj_left",
	"adj_new_put", "adj_new_after", "quota_bad_put", "no_alt", "no_alt_share", "no_alt_quota",
	"order_diff", "reject_quota", "reject_adjacent", "reject_coverage", "reject_other",
]


## 重放一次：pre 是占位图的 to_dict()，seed/state 是随机流位置。返回 {graph, steps, fails}
static func replay(cfg: RingMapConfig, gen: RingMapGenerator, pre: Dictionary, rseed: int, rstate: int, reverse_edges := false, stall_print := false) -> Dictionary:
	var d := pre.duplicate(true)
	if reverse_edges:
		(d["edges"] as Array).reverse()
	var g := MapGraph.from_dict(d)
	var rng := RandomNumberGenerator.new()
	rng.seed = rseed
	rng.state = rstate
	var steps = STEPS.new()
	steps.stall_print = stall_print
	steps.assign(g, cfg, rng)
	var v := MapValidation.new()
	gen.validate(g, v)
	return {"graph": g, "steps": steps, "fails": v.tally()}


## 类型分配校验（RingTypeAssigner.validate）管的那几条
const TYPE_RULES := ["quota", "coverage", "haven", "spawn", "adjacent", "zone_content", "extract_spacing", "extract_band", "node_count"]


static func type_rules(tally: Dictionary) -> Array:
	var out: Array = []
	for k in tally:
		if TYPE_RULES.has(str(k)):
			out.append(str(k))
	out.sort()
	return out


static func types_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = String(g.get_node(id).type)
	return out


## 照生成器的重试法自己逐次 build（不走 generate：全失败时它会 push_error）。
## 返回 {gen, graph（成图或 null）, ok: [每次捕到的尝试是否过了校验]}
static func build_like_generate(cfg: RingMapConfig, s: int, attempts: int) -> Dictionary:
	var gen = GEN.new()
	var ok: Array = []
	var real_fails: Array = []
	var graph: MapGraph = null
	var rng := RandomNumberGenerator.new()
	for i in attempts:
		rng.seed = MapGenerator.derive_seed(s, i)
		gen.build_note = ""
		var had: int = gen.tries.size()
		var built: MapGraph = gen.build(cfg, rng)
		var v := MapValidation.new()
		if built == null:
			v.fail(&"build", "没造出图")
		else:
			gen.validate(built, v)
		if gen.tries.size() > had:
			ok.append(v.ok())
			real_fails.append(v.tally())
		if v.ok():
			graph = built
			break
	return {"gen": gen, "graph": graph, "ok": ok, "fails": real_fails}


## 一套配置跑 seeds 个种子，每个种子至多 attempts 次尝试。返回 {counts, seeds, notes}
static func run(cfg: RingMapConfig, seed0: int, seeds: int, attempts: int = MapGenerator.MAX_ATTEMPTS) -> Dictionary:
	var counts := {}
	for key in KEYS:
		counts[key] = 0
	var first := {}
	var notes: Array[String] = []
	for s in range(seed0, seed0 + seeds):
		var made := build_like_generate(cfg, s, attempts)
		var gen = made.gen
		var g: MapGraph = made.graph
		if g != null:
			_hit(counts, first, "maps", s)
		for n in gen.tries.size():
			var t: Dictionary = gen.tries[n]
			var res := replay(cfg, gen, t.pre, t.seed, t.state)
			_hit(counts, first, "tries", s)
			var fails: Dictionary = res.fails
			var real: Dictionary = made.fails[n]
			# 类型规则两边应当一样；生成器自己的计数（如 zone_missing）只在实际那次里有，重放看不到
			if type_rules(fails) != type_rules(real):
				_hit(counts, first, "replay_verdict_diff", s)
				notes.append("种子 %d 第 %d 次：重放判 %s，实际判 %s" % [s, n + 1, fails, real])
			if not real.is_empty():
				_hit(counts, first, "rejected", s)
				for rule in real:
					var key := "reject_" + str(rule)
					if not counts.has(key):
						key = "reject_other"
						_hit(counts, first, "reject_other:" + str(rule), s)
					_hit(counts, first, key, s)
			if g != null and n == gen.tries.size() - 1:
				if types_of(res.graph) == types_of(g):
					_hit(counts, first, "replay_same", s)
				else:
					notes.append("种子 %d：重放类型与实际不同" % s)
			_tally_steps(counts, first, res.steps, s)
			# 边顺序调换：同一占位图、同一随机流，只把边倒过来
			var rev := replay(cfg, gen, t.pre, t.seed, t.state, true)
			if types_of(rev.graph) != types_of(res.graph) or rev.fails.keys() != fails.keys():
				_hit(counts, first, "order_diff", s)
	return {"counts": counts, "seeds": first, "notes": notes}


static func _tally_steps(counts: Dictionary, first: Dictionary, steps, s: int) -> void:
	var rc: Array = steps.recount()
	for row in rc:
		if row.stage == "weights" and not (row.quota_bad as Array).is_empty():
			_hit(counts, first, "quota_over_weights", s)
		if row.stage == "quota":
			if not (row.quota_bad as Array).is_empty():
				_hit(counts, first, "quota_left", s)
			if int(row.at_limit) > 0:
				_hit(counts, first, "at_limit", s)
		if row.stage == "adjacency" and not (row.adjacent_bad as Array).is_empty():
			_hit(counts, first, "adj_left", s)
	for p in steps.puts:
		if p.stage == "quota":
			_hit(counts, first, "quota_fix", s)
		if p.stage == "coverage":
			_hit(counts, first, "coverage_puts", s)
		# 按权重初抽本来就不看邻居与配额（后面几步才收拾），从配额那一步起才算「改型造成」
		if p.stage == "weights":
			continue
		if not (p.adj_new as Array).is_empty():
			_hit(counts, first, "adj_new_put", s)
			if STEPS.STAGES.find(p.stage) > STEPS.STAGES.find("adjacency"):
				_hit(counts, first, "adj_new_after", s)
		if not (p.over as Array).is_empty():
			_hit(counts, first, "quota_bad_put", s)
	for row in steps.adj_rows:
		_hit(counts, first, "adj_before", s)
		_hit(counts, first, "adj_" + str(row.outcome), s)
	for al in steps.alts:
		if al.got != "":
			continue
		_hit(counts, first, "no_alt", s)
		var why := str(al.why)
		if why.contains("share"):
			_hit(counts, first, "no_alt_share", s)
		if why.contains("quota"):
			_hit(counts, first, "no_alt_quota", s)


static func _hit(counts: Dictionary, first: Dictionary, key: String, s: int) -> void:
	counts[key] = int(counts.get(key, 0)) + 1
	if not first.has(key):
		first[key] = s


## 一个种子最后那次尝试的逐步明细（可复跑）
static func detail(cfg: RingMapConfig, s: int, reverse_edges := false, attempts: int = MapGenerator.MAX_ATTEMPTS) -> Array[String]:
	var out: Array[String] = []
	var made := build_like_generate(cfg, s, attempts)
	var gen = made.gen
	if gen.tries.is_empty():
		out.append("种子 %d 没走到填类型" % s)
		return out
	var t: Dictionary = gen.tries[-1]
	var res := replay(cfg, gen, t.pre, t.seed, t.state, reverse_edges)
	var steps = res.steps
	out.append("种子 %d（最后一次尝试，第 %d 次%s）：校验 %s" % [s, gen.tries.size(), "，边倒序" if reverse_edges else "",
		"通过" if res.fails.is_empty() else str(res.fails)])
	for row in steps.recount():
		out.append("  %s：改 %d 个，配额出界 %s，禁邻边 %s，恰在上下限 %d" % [row.stage, row.changed,
			row.quota_bad if not (row.quota_bad as Array).is_empty() else "无", row.adjacent_bad if not (row.adjacent_bad as Array).is_empty() else "无", row.at_limit])
	for row in steps.adj_rows:
		out.append("  禁邻步 第 %d 条边 %d（%s）-%d（%s）：%s 改了 %s%s" % [row.order, row.a, row.ta, row.b, row.tb, row.outcome,
			row.changed, "，与前一条违规边共点" if row.shared else ""])
	for p in steps.puts:
		if p.stage == "quota" or p.stage == "adjacency" or (p.stage != "weights" and (not (p.adj_new as Array).is_empty() or not (p.over as Array).is_empty())):
			out.append("  改型 %s 点 %d（第 %d 环）%s → %s%s%s" % [p.stage, p.id, p.ring, p.old, p.new,
				"，新禁邻 %s" % [p.adj_new] if not (p.adj_new as Array).is_empty() else "",
				"，配额出界 %s" % [p.over] if not (p.over as Array).is_empty() else ""])
	for al in steps.alts:
		if al.got == "":
			out.append("  找替换 %s 点 %d 排除 %s：没有，%s" % [al.stage, al.id, al.exclude, al.why])
	return out


## 本卡用的配置：三套正式规模（小型样例、自由模式真实配置只读、大型样例）与四套只在本卡里改的构造变体（都在 5 环样例上改）
static func configs() -> Array:
	var real: RingMapConfig = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config
	# 三种必须型抢余位：每环 elite、rest、shop 都恰好 1 个（上下限相同）
	var tight := RingMapConfig.sample(5)
	for spec in tight.rings:
		spec.quota = {"elite": [1, 1], "rest": [1, 1], "shop": [1, 1]}
	# 下限凑不齐：每环 elite 至少 3 个（配额那一步会原地打转，只在子进程里限时跑）
	var stall := RingMapConfig.sample(5)
	for spec in stall.rings:
		spec.quota = {"elite": [3, 3], "rest": [0, 1], "shop": [0, 1]}
	# 固定端点：出生点（固定）不许挨着 battle —— 只能改另一端
	var fixed := RingMapConfig.sample(5)
	fixed.no_adjacent = fixed.no_adjacent + [["spawn", "battle"]]
	# 无替换：普通类型两两（含自己）都不许相邻
	var none := RingMapConfig.sample(5)
	var plain := ["battle", "event", "random", "search", "chest"]
	var pairs: Array = none.no_adjacent.duplicate()
	for a in plain:
		for b in plain:
			pairs.append([a, b])
	none.no_adjacent = pairs
	# 路线保底：偏搜索路线的搜索点必须占满，且搜索点不许挨着搜索点
	var share := RingMapConfig.sample(5)
	share.style_by_id(&"search").min_share = {"search": 1.0}
	share.no_adjacent = share.no_adjacent + [["search", "search"]]
	return [
		["小型样例 5 环", RingMapConfig.sample(5), true],
		["自由模式真实配置 6 环", real, true],
		["大型样例 9 环", RingMapConfig.sample(9), true],
		["构造：两类抢余位", tight, false],
		["构造：固定端点", fixed, false],
		["构造：无替换", none, false],
		["构造：路线保底", share, false],
		["构造：下限凑不齐（子进程）", stall, false],
	]


## 重放结果的摘要（子进程打给父进程）
static func brief(res: Dictionary) -> Dictionary:
	var steps = res.steps
	var rc: Array = steps.recount()
	var quota_left: Array = []
	var adj_left: Array = []
	for row in rc:
		if row.stage == "quota":
			quota_left = row.quota_bad
		if row.stage == "adjacency":
			adj_left = row.adjacent_bad
	var outcomes := {}
	for row in steps.adj_rows:
		outcomes[row.outcome] = int(outcomes.get(row.outcome, 0)) + 1
	var no_alt: Array = []
	for al in steps.alts:
		if al.got == "":
			no_alt.append({"stage": al.stage, "id": al.id, "why": al.why})
	return {"fails": type_rules(res.fails), "quota_left": quota_left, "adj_left": adj_left.size(), "adj_outcomes": outcomes,
		"no_alt": no_alt.slice(0, 3), "no_alt_count": no_alt.size()}


## 起子进程跑第 idx 套配置、种子 s（限时 secs 秒）。返回 {code, timed_out, done: 重放摘要或空, stall: 卡住现场或空}
static func child(idx: int, s: int, secs: int = 20) -> Dictionary:
	var out: Array = []
	var code := OS.execute("timeout", [str(secs), OS.get_executable_path(), "--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://tools/mod_537_probe.gd", "--", str(idx), str(s)], out, true)
	var res := {"code": code, "timed_out": code == 124, "done": {}, "stall": {}}
	for chunk in out:
		for line in String(chunk).split("\n"):
			if not line.begins_with(STEPS.MARK):
				continue
			var j := JSON.new()
			if j.parse(line.substr(STEPS.MARK.length()).hex_decode().get_string_from_utf8()) != OK or not j.data is Dictionary:
				continue
			if (j.data as Dictionary).has("noop"):
				res.stall = j.data
			else:
				res.done = j.data
	return res
