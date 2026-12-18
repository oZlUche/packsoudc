## MOD-239 下一击加成的来源与消耗时点：只读查询。
## 原规则（279）：PrimeNextHit.apply → CombatantRuntime.prime(uid, amount)（按件 uid 记，不叠：已有的不小就不动）；
## DealDamage.primed → take_primed(uid)（从属性取伤害的那一下取走；固定值 / 真实伤害那段不取）；每场新的 CombatantRuntime，跨场自然清零。
## - [method peek]：看这件现在攒着多少，不取（预览只能用它，禁止为预览调 take_primed）
## - [method fight]：照原 BattleSim.run_context 打一场；开着查询就挂 [Mod239Tap] 旁听，关了什么都不挂
## - [method at_fire] / [method of_item] / [method summary]：按出手（事件序号）、按件定位与合计
class_name Mod239Primed
extends RefCounted


static func peek(who: CombatantRuntime, uid: int) -> int:
	return int(who.item_primed.get(uid, 0)) if who != null else 0


## 打一场。返回 {result, tap（关查询 = null）}
static func fight(ctx: BattleContext, sec: float, cfg: Mod239Config = null) -> Dictionary:
	var tap: Mod239Tap = null
	if (cfg == null or cfg.why() == "") and ctx.trace == null:
		tap = Mod239Tap.attach(ctx)
	var res := BattleSim.run_context(ctx, sec)
	if tap != null:
		tap.flush()
	return {"result": res, "tap": tap}


## 这一下出手（ITEM_FIRED 的事件序号）对应的行
static func at_fire(tap: Mod239Tap, seq: int) -> Array:
	return tap.rows.filter(func(r: Dictionary) -> bool: return int(r["fire_seq"]) == seq)


static func of_item(tap: Mod239Tap, side: int, uid: int) -> Array:
	return tap.rows.filter(func(r: Dictionary) -> bool: return int(r["side"]) == side and int(r["uid"]) == uid)


## 按 side → uid 合计：{prime, repeat, take, empty, other, bonus（取走的合计，定点）}
static func summary(tap: Mod239Tap) -> Dictionary:
	var out := {0: {}, 1: {}}
	for r in tap.rows:
		var per: Dictionary = out[int(r["side"])]
		if not per.has(int(r["uid"])):
			per[int(r["uid"])] = {"prime": 0, "repeat": 0, "take": 0, "empty": 0, "other": 0, "bonus": 0}
		var s: Dictionary = per[int(r["uid"])]
		s[String(r["kind"])] = int(s.get(String(r["kind"]), 0)) + 1
		if String(r["kind"]) == Mod239Tap.K_TAKE:
			s["bonus"] = int(s["bonus"]) + int(r["before"]) - int(r["after"])
	return out
