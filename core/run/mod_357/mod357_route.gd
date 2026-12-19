## MOD-357：撤离策略与见识阶梯的实局对照。
##
## 原 InsightBench.play 只回一行终局数字。这里照原循环一步不差地复走（调同一批 _should_leave / _nearest_exit / _nearest_unvisited /
## _path / _settle），多记下「第一次决定撤离」那一刻：第几步、做过几次操作、当时的估分与档位、体力、为什么要走；
## 以及循环怎么停的（局结束 / 没有能撤的点 / 步数用满 / 防卡死）。不带钩子时复走的那一行必须和原 play 逐字相同。
## 钩子（setup、max_steps）只在本卡的副本局里用来造场景，不碰原台子、不改评分或科技。
class_name Mod357Route
extends RefCounted

const IB := preload("res://core/run/calibration/insight_bench.gd")


## 复走一局。[param opts]：{max_steps: int（缺省原 MAX_STEPS）, setup: Callable(RunState)（出生结算后调一次）, trace: bool（逐步留痕）}
static func trace(ctx: Dictionary, cfg: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var max_steps := int(opts.get("max_steps", IB.MAX_STEPS))
	var ch := ContentPaths.load_asset("chapters", String(cfg.get("chapter", "free_mode"))) as ChapterDef
	var who := ContentPaths.load_asset("characters", String(cfg.get("character", "andreus"))) as CharacterDef
	var preset := ContentPaths.load_asset("loadouts", String(cfg.get("preset", "preset_offense"))) as LoadoutDef
	var diff := ContentPaths.load_asset("difficulties", String(cfg.get("difficulty", "normal"))) as DifficultyDef
	var kit: Array[StringName] = []
	if preset != null:
		kit.assign(preset.items)
	var techs: Array[StringName] = []
	techs.assign(cfg.get("techs", []))
	var s := RunState.start(ch, int(cfg.get("seed", 1)), ctx["items"], ctx["enemies"], ctx["sets"], kit, ctx["buffs"], techs, who, [],
		diff, ctx["hunters"], StringName(String(cfg.get("scale", ""))))
	var row := {"seed": int(cfg.get("seed", 1)), "strategy": String(cfg.get("strategy", "explore")), "difficulty": String(cfg.get("difficulty", "normal")),
		"techs": "full" if not techs.is_empty() else "none"}
	if s == null:
		row["outcome"] = "start_failed"
		return {"row": row, "first_leave": null, "end_by": "start_failed", "trail": [], "ladder": []}
	s.event_defs = ctx["events"]
	if s.travel.current_id < 0 and not s.map.entry_ids.is_empty():
		s.pick_spawn(s.map.entry_ids[0])
	var stat := {"actions": 0, "bounty": 0, "refresh": 0}
	IB._settle(s, stat)
	var hook: Variant = opts.get("setup", null)
	if hook is Callable:
		(hook as Callable).call(s)
	var strategy := String(row["strategy"])
	var rules := ScoreRules.load_rules()
	var keep := bool(opts.get("trace", false))
	var trail: Array = []
	var first: Variant = null
	var steps := 0
	var leaving := strategy == "rush"
	if leaving:
		first = _mark(s, rules, "rush", steps, stat)
	var guard := 0
	var end_by := ""
	while not s.is_over() and steps < max_steps and guard < max_steps * 4:
		guard += 1
		if not leaving and IB._should_leave(s, strategy, rules):
			leaving = true
			first = _mark(s, rules, _why(s, strategy, rules), steps, stat)
		var target := IB._nearest_exit(s) if leaving else IB._nearest_unvisited(s)
		if target < 0:
			if leaving:
				end_by = "no_exit"
				break
			leaving = true
			first = _mark(s, rules, "no_target", steps, stat)
			continue
		if target == s.travel.current_id:
			if not leaving:
				IB._skip[s.get_instance_id()] = IB._skip.get(s.get_instance_id(), []) + [target]
				continue
			if s.try_extract():
				end_by = "extract"
				break
			IB._closed_exits[s.get_instance_id()] = IB._closed_exits.get(s.get_instance_id(), []) + [target]
			continue
		var path := IB._path(s, s.travel.current_id, target)
		if path.is_empty() or not s.step_to(path[0]):
			IB._skip[s.get_instance_id()] = IB._skip.get(s.get_instance_id(), []) + [target]
			continue
		steps += 1
		IB._settle(s, stat)
		if keep:
			trail.append({"step": steps, "node": path[0], "leaving": leaving, "vit": (s.vitality.current as Variant) if s.vitality != null else null,
				"est": RunResult.estimate(s).compute_score(IB._distinct_ids(s), rules)})
	if end_by == "":
		if s.is_over():
			end_by = "over"
		elif steps >= max_steps:
			end_by = "step_cap"
		else:
			end_by = "guard"
	var r := RunResult.settle(s) if s.is_over() else RunResult.estimate(s, false)
	var lit := IB._distinct_ids(s) if r.is_extracted() else 0
	var total := r.compute_score(lit, rules)
	var veteran := r.compute_score(0, rules)
	row.merge({"outcome": String(r.outcome) if s.is_over() else "stuck", "steps": steps, "actions": int(stat["actions"]), "score": total,
		"score_veteran": veteran, "lit": lit, "insight": rules.insight_for(total), "insight_veteran": rules.insight_for(veteran),
		"battles": r.battles_won, "elites": r.elite_won, "bosses": r.boss_won, "searches": r.searches,
		"bounty": IB._bounty_count(s), "refresh_used": int(stat["refresh"])})
	var stuck_parts := {}
	if not s.is_over():
		stuck_parts = {"estimate_outcome": String(r.outcome), "extract_bonus_in": r.is_extracted(), "lit": lit}
	IB._closed_exits.erase(s.get_instance_id())
	IB._skip.erase(s.get_instance_id())
	s.dispose()
	return {"row": row, "first_leave": first, "end_by": end_by, "trail": trail, "ladder": rules.insight_ladder.duplicate(), "stuck": stuck_parts}


static func _why(s: RunState, strategy: String, rules: ScoreRules) -> String:
	if strategy == "tier1" and RunResult.estimate(s).compute_score(IB._distinct_ids(s), rules) >= rules.insight_ladder[0]:
		return "tier"
	return "low" if IB._low(s) else "rule"


static func _mark(s: RunState, rules: ScoreRules, why: String, steps: int, stat: Dictionary) -> Dictionary:
	var est := RunResult.estimate(s).compute_score(IB._distinct_ids(s), rules)
	return {"why": why, "step": steps, "actions": int(stat["actions"]), "est": est, "tier": rules.insight_for(est),
		"vit": (s.vitality.current as Variant) if s.vitality != null else null, "vit_max": (s.vitality.maximum as Variant) if s.vitality != null else null}


## 同种子配对：每个种子四种策略各走一遍，原 play 与复走各一行
static func pair(ctx: Dictionary, seeds: Array, base: Dictionary = {}) -> Array:
	var out: Array = []
	for sd in seeds:
		for st in IB.STRATEGIES:
			var cfg := base.duplicate(true)
			cfg.merge({"seed": int(sd), "strategy": st}, true)
			var orig := IB.play(ctx, cfg)
			var mine := trace(ctx, cfg)
			out.append({"seed": int(sd), "strategy": st, "orig": orig, "mine": mine, "same": JSON.stringify(orig) == JSON.stringify(mine["row"])})
	return out


## 独立汇总：原 summarize 的公式再算一遍，并另列按「开局成功」「真撤离」分母的口径
static func tally(rows: Array) -> Array:
	var groups := {}
	for row in rows:
		var key := "%s|%s|%s" % [row["strategy"], row["difficulty"], row["techs"]]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(row)
	var keys := groups.keys()
	keys.sort()
	var out: Array = []
	for key in keys:
		var g: Array = groups[key]
		var started := g.filter(func(r: Dictionary) -> bool: return String(r.get("outcome", "")) != "start_failed")
		var ext := g.filter(func(r: Dictionary) -> bool: return String(r.get("outcome", "")) == "extracted")
		var stuck := g.filter(func(r: Dictionary) -> bool: return String(r.get("outcome", "")) == "stuck")
		var sum := func(rs: Array, f: String) -> float:
			var x := 0.0
			for r in rs:
				x += float(r.get(f, 0))
			return x
		var n := g.size()
		var acts: float = sum.call(g, "actions") + sum.call(g, "steps")
		out.append({"key": key, "n": n, "started": started.size(), "failed": n - started.size(), "extracted": ext.size(), "stuck": stuck.size(),
			"extract_rate": float(ext.size()) / float(n), "extract_rate_started": (float(ext.size()) / float(started.size()) as Variant) if not started.is_empty() else null,
			"score": sum.call(g, "score") / float(n), "score_started": (sum.call(started, "score") / float(started.size()) as Variant) if not started.is_empty() else null,
			"steps": sum.call(g, "steps") / float(n), "insight": sum.call(g, "insight") / float(n),
			"insight_per_100_actions": 100.0 * sum.call(g, "insight") / maxf(1.0, acts),
			"insight_stuck": sum.call(stuck, "insight"), "steps_plus_actions": acts, "actions_only": sum.call(g, "actions")})
	return out


## 原 summarize 与独立汇总逐组对照（原公式口径）
static func compare_summary(rows: Array) -> Dictionary:
	var orig := IB.summarize(rows)
	var mine := tally(rows)
	var diffs: Array = []
	if orig.size() != mine.size():
		diffs.append("groups")
	else:
		for i in orig.size():
			var o: Dictionary = orig[i]
			var m: Dictionary = mine[i]
			if "%s|%s|%s" % [o["strategy"], o["difficulty"], o["techs"]] != String(m["key"]) or int(o["n"]) != int(m["n"]):
				diffs.append("%d.key" % i)
				continue
			for f in ["extract_rate", "score", "steps", "insight", "insight_per_100_actions"]:
				if absf(float(o[f]) - float(m[f])) > 0.000001:
					diffs.append("%s.%s" % [m["key"], f])
	return {"orig": orig, "mine": mine, "diffs": diffs}


## 全套。开关关 / 写坏：只回原 play 那一行
static func look(ctx: Dictionary, cfg: Dictionary, opts: Dictionary = {}, sw: Variant = {}) -> Dictionary:
	var why := Mod357Config.from(sw).why()
	if why != "":
		return {"why": why, "orig": IB.play(ctx, cfg)}
	var t := trace(ctx, cfg, opts)
	return {"why": "", "trace": t, "claim": "机器人同样笨：只比档位门槛与策略差，不当真实玩家分数", "reference_only": true}
