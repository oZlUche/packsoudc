## MOD-353：处决武器的生命门槛与实际追加出手 —— 沿 [method ExecutionPhase.player]、[method ExecutionPhase.run]、[method ExecutionPhase._fight]，
## 同一对手、种子、时限再打一遍（挂 [BattleTrace]，它不碰战斗状态），逐次记下：
## 普通出手前对手的生命、普通一击的伤害、处决那条判定时对手的生命（当前 / 上限 / 比例）、按门槛算该不该过、实际过没过、追加伤害、谁打死的。
## 不死木桩（[method PowerBench._dummy]）和实战分开跑。只读：不调武器、不改 ExecutionPhase。
class_name Mod353ExecutionCheck
extends RefCounted

const MAIN := "main"
const EXTRA := "extra"
const OTHER := "other"
## 处决那条的去向
const FIRED := "fired"
const SKIPPED := "skipped"
const NONE := "none"     # 普通出手后没轮到判定（比如这一下已经结束了战斗）


## 和 tools/execution_phase.gd 同一份上下文：敌人池、敌人库、道具库、标准节点规则的时限与加时
static func context(items: ItemDatabase, pool_id: String = "standard_ruins") -> Dictionary:
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var rules := ContentPaths.load_asset("node_rules", "standard") as NodeRules
	return {"pool": ContentPaths.load_asset("enemy_pools", pool_id) as EnemyPool, "enemies": enemies, "items": items,
		"time_limit": rules.battle_time_limit, "overtime": rules.overtime}


## 和 [method ExecutionPhase.run] 同样造一场的对手：{content, state, s}；造不出返回空
static func case_of(ctx: Dictionary, p_seed: int, tier: int, i: int, target: StringName) -> Dictionary:
	var s := BalanceExperiment.case_seed(p_seed, tier, i, target)
	var r0 := RandomNumberGenerator.new()
	r0.seed = s
	var enemies: EnemyDatabase = ctx["enemies"]
	var content: Dictionary = EnemyPlacer.build_content(enemies.enemy(target), ctx["pool"], ctx["items"], tier, r0).get("content", {})
	if content.is_empty():
		return {}
	return {"content": content, "state": r0.state, "s": s}


## 实战一场：和 [method ExecutionPhase._fight] 同样造敌人、同样开场砍血
static func fight(me: CombatantSpec, content: Dictionary, ctx: Dictionary, phase: float, state: int, s: int, limit: float,
		overtime: OvertimeRules) -> Dictionary:
	var foe := EnemyKit.spec_of(content, ctx["enemies"], ctx["pool"], ctx["items"])
	if foe == null:
		return {}
	return run_spec(me, foe, phase, state, s, limit, overtime)


## 对一份现成的对手（木桩或测试里手造的）打一场
static func run_spec(me: CombatantSpec, foe: CombatantSpec, phase: float, state: int, s: int, limit: float,
		overtime: OvertimeRules) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	rng.state = state
	var bctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), rng)
	bctx.overtime = OvertimeRules.or_default(overtime)
	if phase < 1.0:
		var res: ResourcePool = bctx.sides[1].resources
		var cut := res.current(BattleStats.RES_HP) - int(res.maximum(BattleStats.RES_HP) * phase)
		res.change(BattleStats.RES_HP, -cut, BattleEvent.REASON_DAMAGE)
	var foe_res: ResourcePool = bctx.sides[1].resources
	var hp := [foe_res.current(BattleStats.RES_HP), foe_res.maximum(BattleStats.RES_HP)]
	var start := hp.duplicate()
	var keys := _orders(bctx.sides[0] as CombatantRuntime)
	bctx.trace = BattleTrace.new()
	var result := BattleSim.run_context(bctx, limit)
	var rows := _rows(bctx.trace, keys, hp)
	var out := {"win": 1.0 if BattleMetrics.outcome_of(result, limit) == BattleMetrics.WIN else 0.0,
		"outcome": BattleMetrics.outcome_of(result, limit), "duration": result.duration_sec(), "start_hp": start,
		"max_percent": keys["max_percent"], "rows": rows, "counts": counts(rows)}
	return out


## 有处决 / 去掉处决各打一场（同一份对手、种子、随机状态），并和 ExecutionPhase._fight 原样跑的结果对上胜负与时长
static func pair(items: ItemDatabase, content: Dictionary, ctx: Dictionary, phase: float, state: int, s: int, limit: float,
		overtime: OvertimeRules) -> Dictionary:
	var out := {}
	for on in [true, false]:
		var me := ExecutionPhase.player(items, on)
		var mine := fight(me, content, ctx, phase, state, s, limit, overtime)
		var theirs := ExecutionPhase._fight(ExecutionPhase.player(items, on), content, ctx, phase, state, s, limit, overtime)
		mine["agrees"] = not mine.is_empty() and not theirs.is_empty() and float(theirs["win"]) == float(mine["win"]) \
			and absf(float(theirs["duration"]) - float(mine["duration"])) < 0.0005
		out["on" if on else "off"] = mine
	return out


## 去向计数：普通出手、处决过 / 没过 / 没判、门槛预测和实际不符的次数、谁打死的、打死后照样判过的次数
static func counts(rows: Array) -> Dictionary:
	var c := {"main": rows.size(), FIRED: 0, SKIPPED: 0, NONE: 0, "mismatch": 0, "kill_main": 0, "kill_extra": 0, "fired_dead": 0}
	for r in rows:
		c[String(r["chain"])] = int(c[String(r["chain"])]) + 1
		if r["chain"] == FIRED and not (r["judge_hp"] as Array).is_empty() and int(r["judge_hp"][0]) <= 0:
			c["fired_dead"] = int(c["fired_dead"]) + 1     # 普通一击已经打死，处决那条照样判过（对手生命 0 ≤ 门槛），追加打在尸体上
		if r["chain"] != NONE and bool(r["gate"]) != (r["chain"] == FIRED):
			c["mismatch"] = int(c["mismatch"]) + 1
		if r["killed_by"] == MAIN:
			c["kill_main"] = int(c["kill_main"]) + 1
		elif r["killed_by"] == EXTRA:
			c["kill_extra"] = int(c["kill_extra"]) + 1
	return c


## 门槛：对手当前 × 100 ≤ 上限 × 百分比（和 [method ResourceCondition.can_pay] 一样用整数交叉相乘）
static func gate(cur: int, mx: int, max_percent: int) -> bool:
	return cur * 100 <= mx * max_percent


## 我方规则的次序键：普通出手那条（自发）和处决那条（出手后再判）；处决那条的门槛百分比
static func _orders(me: CombatantRuntime) -> Dictionary:
	var out := {"main": -1, "chain": -1, "max_percent": -1}
	for rt in me.rules:
		var r := (rt as RuleRuntime).rule
		if r == null:
			continue
		if r.trigger is OnItemFired:
			out["chain"] = (rt as RuleRuntime).order
			for c in r.costs:
				if c is ResourceCondition and not (c as ResourceCondition).on_self:
					out["max_percent"] = (c as ResourceCondition).max_percent
		elif r.trigger.is_self_driven() and int(out["main"]) < 0:
			out["main"] = (rt as RuleRuntime).order
	return out


## 顺着内部日志走一遍：对手生命跟着 resource_changed 走；我方普通出手开一行，同一时刻之后的伤害（伤害管线 hp_lost）记到普通，
## 处决判定那一刻记生命、之后同一时刻的伤害记到追加；其他规则一出手就不再归到这一行（灼烧跳伤这类不算）
static func _rows(trace: BattleTrace, keys: Dictionary, hp: Array) -> Array:
	var rows: Array = []
	var cur: Dictionary = {}
	var bucket := OTHER
	for e in trace.entries:
		var kind := String(e["kind"])
		var side := int(e["side"])
		var same := not cur.is_empty() and int(e["t"]) == int(cur["at"])
		if kind == BattleTrace.EVENT:
			var d: Dictionary = e["data"]
			var p: Dictionary = d.get("payload", {})
			if String(d.get("name", "")) == String(BattleEvent.RESOURCE_CHANGED) and side == 1 and String(p.get("key", "")) == "hp":
				hp[0] = int(p.get("current", hp[0]))
				hp[1] = int(p.get("max", hp[1]))
			continue
		if kind == BattleTrace.DAMAGE:
			var dd: Dictionary = e["data"]
			if side == 1 and int(dd.get("source_side", -1)) == 0 and same and bucket != OTHER:
				var key := "main_damage" if bucket == MAIN else "extra_damage"
				cur[key] = int(cur[key]) + int(dd.get("hp_lost", 0))
				if int(dd.get("hp_after", 1)) <= 0 and cur["killed_by"] == NONE:
					cur["killed_by"] = bucket
			continue
		if kind != BattleTrace.RULE_FIRE and kind != BattleTrace.RULE_SKIP:
			continue
		var data: Dictionary = e["data"]
		if not data.has("order"):
			continue     # 连锁截断（loop）/ 调用记录不带次序键，不算别的规则出手
		var order := int(data["order"])
		if side == 0 and order == int(keys["main"]) and kind == BattleTrace.RULE_FIRE:
			cur = {"at": int(e["t"]), "t": StatMath.to_float(int(e["t"])), "hp_before": [hp[0], hp[1]], "main_damage": 0, "judge_hp": [],
				"judge_ratio": null, "gate": false, "chain": NONE, "extra_damage": 0, "killed_by": NONE}
			rows.append(cur)
			bucket = MAIN
		elif side == 0 and order == int(keys["chain"]) and same and cur["chain"] == NONE:
			cur["judge_hp"] = [hp[0], hp[1]]
			cur["judge_ratio"] = float(hp[0]) / float(hp[1]) if int(hp[1]) > 0 else 0.0
			cur["gate"] = gate(int(hp[0]), int(hp[1]), int(keys["max_percent"]))
			cur["chain"] = FIRED if kind == BattleTrace.RULE_FIRE else SKIPPED
			bucket = EXTRA if kind == BattleTrace.RULE_FIRE else OTHER
		else:
			bucket = OTHER
	return rows
