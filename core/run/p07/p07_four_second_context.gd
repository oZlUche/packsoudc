## P07-L1-22 A1：战前四秒的隔离推演上下文。和 [BattleContext] 同一套时间轮、事件、同拍次序和定点单位，只把取随机数换成「不开随机」：
## 判定类（暴击、概率条件、拳法连打这类「掷出来小于门槛才中」）一律取上界 = 只有百分之百的才发生；挑选类取第一项。
## 每次取数记一笔（用途、时刻、范围、门槛），估算据此列出省略了什么。不碰正式的随机流（自带一个从不使用的随机数生成器）。
class_name P07FourSecondContext
extends BattleContext

## 「掷出来不超过 / 小于门槛才中」的用途：取上界 = 不中（门槛到顶的照样中）
const THRESHOLD: Array[String] = ["crit", "chance", "skill_fist_flow"]

## 每次取数：{purpose, t, lo, hi, need, value}
var rolls: Array = []


## 同 [method BattleContext.create]：双方接上下文、建事件索引、开局把所有自发型规则排进时间轮（次序与原版一致）
static func make(a: CombatantRuntime, b: CombatantRuntime) -> P07FourSecondContext:
	var ctx := P07FourSecondContext.new()
	ctx.sides = [a, b]
	ctx.rng = RandomNumberGenerator.new()
	for rt in ctx.sides:
		(rt as CombatantRuntime).bind_context(ctx)
	ctx.refresh_event_index()
	for rt in ctx.sides:
		var owner := rt as CombatantRuntime
		for rule_rt in owner.rules:
			ctx.schedule_rule(owner, rule_rt as RuleRuntime)
	return ctx


func roll(purpose: String, lo: int, hi: int, need: int = -1) -> int:
	var v := hi if need >= 0 or THRESHOLD.has(purpose) else lo
	rolls.append({"purpose": purpose, "t": now, "lo": lo, "hi": hi, "need": need, "value": v})
	return v
