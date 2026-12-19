## MOD-542：拿 [Mod542WalkGen] 跑一批种子，按卡里列的情形计数，每种情形留第一个可复跑的种子。
## 不走 generate（全失败时它 push_error），照它的种子派生法自己逐次 build。
class_name Mod542WalkSurvey
extends RefCounted

const GEN := preload("res://core/run/mod_542/mod542_walk_gen.gd")

const KEYS := [
	"maps", "tries", "routes", "budget_steps", "walked_steps", "unspent_steps",
	"no_budget", "head_off_ring", "one_step", "consecutive", "reversed", "full_spent", "partial",
	"stop_no_next", "stop_taken", "stop_zone", "stop_too_close", "stop_dead_end", "contended", "inner_ring",
	"detour", "detour_steps", "borrow", "zero_budget_route", "mismatch", "audit_bad",
]


## 照生成器逐次 build：{gen, graph}（graph 为 null = 这几次都没过）
static func build_like_generate(cfg: RingMapConfig, s: int, attempts: int = MapGenerator.MAX_ATTEMPTS) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var gen = null
	var tries := 0
	for i in attempts:
		gen = GEN.new()
		rng.seed = MapGenerator.derive_seed(s, i)
		var g: MapGraph = gen.build(cfg, rng)
		tries += 1
		if g == null:
			continue
		var v := MapValidation.new()
		gen.validate(g, v)
		if v.ok():
			return {"gen": gen, "graph": g, "tries": tries}
	return {"gen": gen, "graph": null, "tries": tries}


static func run(cfg: RingMapConfig, seed0: int, seeds: int, attempts: int = MapGenerator.MAX_ATTEMPTS) -> Dictionary:
	var counts := {}
	for key in KEYS:
		counts[key] = 0
	var first := {}
	var notes: Array[String] = []
	for s in range(seed0, seed0 + seeds):
		var made := build_like_generate(cfg, s, attempts)
		counts.tries += int(made.tries)
		var gen = made.gen
		var g: MapGraph = made.graph
		if g == null:
			continue
		_hit(counts, first, "maps", s)
		for b in gen.budgets:
			counts.budget_steps += int(b.total)
			if int(b.total) == 0:
				_hit(counts, first, "zero_budget_route", s)
		for row in gen.walks:
			var taken := (row.taken as Array).size()
			counts.walked_steps += taken
			counts.unspent_steps += int(row.unspent)
			if row.skipped == "no_budget":
				counts.no_budget += 1
				continue
			if row.skipped == "head_off_ring":
				_hit(counts, first, "head_off_ring", s)
				continue
			if int(row.ring) == 1:
				_hit(counts, first, "inner_ring", s)
			if taken == 1:
				_hit(counts, first, "one_step", s)
			if taken >= 2:
				_hit(counts, first, "consecutive", s)
			if row.reversed:
				_hit(counts, first, "reversed", s)
			if int(row.unspent) == 0:
				_hit(counts, first, "full_spent", s)
			else:
				_hit(counts, first, "partial", s)
				var why := str(row.stop)
				for r in ["no_next", "taken", "zone", "too_close", "dead_end"]:
					if (row.stop as Dictionary).values().has(r):
						_hit(counts, first, "stop_" + r, s)
				if why.contains("fresh"):
					_hit(counts, first, "contended", s)
		for i in g.routes.size():
			_hit(counts, first, "routes", s)
		for d in gen.detours:
			_hit(counts, first, "detour", s)
			counts.detour_steps += (d.walk as Array).size()
		for b in gen.borrows:
			_hit(counts, first, "borrow", s)
		if not gen.mismatches.is_empty():
			_hit(counts, first, "mismatch", s)
			notes.append("种子 %d：%s" % [s, gen.mismatches[0]])
		var bad: Array[String] = gen.audit(g)
		if not bad.is_empty():
			_hit(counts, first, "audit_bad", s)
			notes.append("种子 %d：%s" % [s, bad[0]])
	return {"counts": counts, "seeds": first, "notes": notes}


static func _hit(counts: Dictionary, first: Dictionary, key: String, s: int) -> void:
	counts[key] = int(counts.get(key, 0)) + 1
	if not first.has(key):
		first[key] = s


## 一个种子的明细：各路线预算、每环实走 / 未花、停下原因、被迫横挪、借道、步数账
static func detail(cfg: RingMapConfig, s: int, attempts: int = MapGenerator.MAX_ATTEMPTS) -> Array[String]:
	var out: Array[String] = []
	var made := build_like_generate(cfg, s, attempts)
	var gen = made.gen
	var g: MapGraph = made.graph
	if g == null:
		out.append("种子 %d：%d 次都没成图" % [s, int(made.tries)])
		return out
	out.append("种子 %d（第 %d 次成图）：%d 环，长度系数 %.2f，跨空上限 %d" % [s, int(made.tries), cfg.ring_count(),
		cfg.route_length_factor, cfg.tangential_span_max])
	for b in gen.budgets:
		var keys: Array = (b.plan as Dictionary).keys()
		keys.sort()
		var parts: PackedStringArray = []
		for k in keys:
			parts.append("%d环×%d" % [int(k), int(b.plan[k])])
		out.append("  路线 %d 预算 %d 步（最低第 %d 环）：%s" % [b.route, b.total, b.lowest, "，".join(parts) if not parts.is_empty() else "无"])
	for row in gen.walks:
		if row.skipped == "no_budget":
			continue
		out.append("  第 %d 环 路线 %d：预算 %d，%s实走 %s，未花 %d%s%s" % [row.ring, row.route, row.budget,
			"" if row.skipped == "" else "（%s）" % row.skipped, row.taken, row.unspent,
			"，先试 %s" % ("+" if int(row.dir) > 0 else "-") if int(row.dir) != 0 else "",
			("，反向走通" if row.reversed else "") + ("，停下：%s" % [row.stop] if not (row.stop as Dictionary).is_empty() else "")])
	for d in gen.detours:
		out.append("  被迫横挪 第 %d 环 从 %d 挪过 %s（向内 %d 个落点）" % [d.ring, d.from, d.walk, d.cands])
	for b in gen.borrows:
		out.append("  借道 %d → %d 经 %s" % [b.from, b.to, b.via])
	for l in gen.ledger(g):
		out.append("  路线 %d 步数账：预算 %d、实走 %d、未花 %d、被迫横挪 %d、借道 %d、出口弧换乘区 %d，路线共 %d 个点" % [l.route,
			l.budget, l.walked, l.unspent, l.detour, l.borrow, l.exit_tail, l.nodes])
	return out


## 本卡用的配置：三套正式规模与五套只在本卡里改的变体（都在 5 环样例上改）
static func configs() -> Array:
	var real: RingMapConfig = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config
	var none := RingMapConfig.sample(5)
	none.route_length_factor = 1.0
	var long := RingMapConfig.sample(5)
	long.route_length_factor = 3.0
	var span0 := RingMapConfig.sample(5)
	span0.tangential_span_max = 0
	span0.route_length_factor = 2.0
	var drift0 := RingMapConfig.sample(5)
	drift0.route_drift = 0
	var crowd := RingMapConfig.sample(5)
	crowd.route_length_factor = 2.5
	crowd.entry_min_gap = 4
	return [
		["小型样例 5 环", RingMapConfig.sample(5), true],
		["自由模式真实配置 6 环", real, true],
		["大型样例 9 环", RingMapConfig.sample(9), true],
		["变体：系数 1.0（无预算）", none, false],
		["变体：系数 3.0", long, false],
		["变体：跨空 0 + 系数 2.0", span0, false],
		["变体：间隔 4 + 系数 2.5", crowd, false],
		["变体：向内漂移 0", drift0, false],
	]
