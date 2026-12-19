## MOD-368：战力估算的受益方与每秒折算。对照 [method PowerContext.for_carrier] / [method PowerContext.stat_value] /
## [method PowerContext.axis_value]：同一组系数下，把主人与对方两个视角的出手频率、受击频率、每下大小摊开，
## 给每条属性修饰、每层轴列出原估值、计量单位、用的是哪一个频率或系数、模式（固定 / 百分比）有没有被用到，
## 以及符号来自上下文本身（如受伤加深、冷却、耗耐为负）还是要靠调用方乘层数或正负号。
## 只测估值，不改 PowerContext、不改系数表，不拿估值推胜率。
class_name Mod368CarrierValue
extends RefCounted

## 计量单位
const U_DPS := "伤害/秒"
const U_HEAL := "折算回复/秒"
const U_STAMINA := "折算耐力/秒"
const U_NONE := "—"

## 一条属性修饰：单位、依据（读的是上下文里的哪个量）、模式有没有被用到、上下文自带的符号（+1 / -1 / 0）
const STAT_INFO := {
	BattleStats.DAMAGE: {"unit": U_DPS, "flat": "hz", "mult": "dps", "sign": 1},
	BattleStats.HASTE: {"unit": U_DPS, "flat": "dps", "mult": "dps", "sign": 1},
	BattleStats.COOLDOWN: {"unit": U_DPS, "flat": "dps+hz", "mult": "dps", "sign": -1},
	BattleStats.BLOCK: {"unit": U_DPS, "flat": "hits_taken", "mult": "", "sign": 1},
	BattleStats.MAX_HP: {"unit": U_HEAL, "flat": "heal_weight/horizon", "mult": "assumed_hp", "sign": 1},
	BattleStats.REGEN_HP: {"unit": U_HEAL, "flat": "heal_weight", "mult": "", "sign": 1},
	BattleStats.REGEN_STAMINA: {"unit": U_STAMINA, "flat": "stamina_weight", "mult": "", "sign": 1},
	BattleStats.CRIT_CHANCE: {"unit": U_DPS, "flat": "dps", "mult": "dps（同固定）", "sign": 1},
	BattleStats.CRIT_DAMAGE: {"unit": U_DPS, "flat": "crit_rate+dps", "mult": "crit_rate+dps（同固定）", "sign": 1},
	BattleStats.STAMINA_COST: {"unit": U_STAMINA, "flat": "hz", "mult": "stamina_regen", "sign": -1},
}


## 一份上下文（主人 = 这件道具这一边时 [param is_owner] 为真）
static func make(weights: PowerWeights, own_dps: float, own_hz: float, is_owner: bool = true, incoming: bool = true) -> PowerContext:
	var c := PowerContext.new()
	c.weights = weights
	c.stats = StatSet.new()
	c.own_dps = own_dps
	c.own_hz = own_hz
	c.is_owner = is_owner
	c.incoming = incoming
	return c


## 一个视角下的频率与每下大小；fallback = 主人不出手时每下大小退回到「对方每下」，floored = 对面频率为 0 时按 0.01 下/秒除
static func view(ctx: PowerContext) -> Dictionary:
	var other_hz := ctx.weights.hit_rate if ctx.is_owner else ctx.own_hz
	return {"dps": ctx.dps(), "hz": ctx.hz(), "other_dps": ctx.other_dps(), "hit_size": ctx.hit_size(), "incoming_hit": ctx.incoming_hit(),
		"hits_taken": ctx.hits_taken(), "other_hz": other_hz, "fallback": ctx.hz() <= 0.0, "floored": other_hz < 0.01 and ctx.other_dps() > 0.0}


## 换边：主人身上 / 对手身上两份，与原上下文逐项比哪些字段带过去了、哪些重置了
static func flip(ctx: PowerContext) -> Dictionary:
	var mine := ctx.for_carrier(true)
	var theirs := ctx.for_carrier(false)
	var kept: Array = []
	var reset: Array = []
	for k in ["weights", "own_dps", "own_hz", "buffs"]:
		if mine.get(k) == ctx.get(k) and theirs.get(k) == ctx.get(k):
			kept.append(k)
	if mine.stacks != ctx.stacks:
		reset.append("stacks→%s" % str(mine.stacks))
	if mine.incoming != ctx.incoming:
		reset.append("incoming→%s" % str(mine.incoming))
	if mine.applied_rate.size() != ctx.applied_rate.size():
		reset.append("applied_rate→{}")
	if mine.stats != ctx.stats:
		reset.append("stats→空")
	return {"owner": view(mine), "other": view(theirs), "owner_is_owner": mine.is_owner, "other_is_owner": theirs.is_owner,
		"depth": theirs.depth, "kept": kept, "reset": reset}


## 一条属性修饰：{stat, mode, amount, value（原估值）, unit, basis, mode_used, sign（上下文自带）}
static func stat_row(ctx: PowerContext, stat: StringName, mode: StatModifier.Mode, amount: float) -> Dictionary:
	var info: Dictionary = STAT_INFO.get(stat, {})
	var mult := mode == StatModifier.Mode.MULT
	var basis := String(info.get("mult" if mult else "flat", "")) if not info.is_empty() else ""
	var used := true
	if stat == BattleStats.CRIT_CHANCE or stat == BattleStats.CRIT_DAMAGE:
		used = false     # 原 stat_value 这两条不看模式
	return {"stat": String(stat), "mode": "MULT" if mult else "ADD", "amount": amount, "value": ctx.stat_value(stat, mode, amount),
		"unit": String(info.get("unit", U_NONE)) if basis != "" else U_NONE, "basis": basis if basis != "" else "（不计）", "mode_used": used,
		"sign": int(info.get("sign", 0)) if basis != "" else 0, "known": not info.is_empty()}


## 一条轴 [param layers] 层：原 axis_value 只给一层正层，层数与正负由调用方乘（同 ShiftAxis / ApplyStatus 的写法）
static func axis_row(ctx: PowerContext, axis: StringName, layers: int = 1) -> Dictionary:
	var one := ctx.axis_value(axis)
	return {"axis": String(axis), "step": StatAxes.step_of(axis), "one": one, "layers": layers, "value": one * float(layers),
		"valued": one != 0.0, "context_sign": signf(one)}


## 反伤（[ReflectDamage] 的估值）：每下 = 对面每下 × 百分比 + 固定；每秒 = 每下 × 主人一秒挨几下
static func reflect_row(ctx: PowerContext, percent: int, flat: float) -> Dictionary:
	var fx := ReflectDamage.new()
	fx.percent = percent
	fx.flat = flat
	var per_hit := fx.estimated_value(ctx)
	return {"per_hit": per_hit, "hits_taken": ctx.hits_taken(), "per_sec": per_hit * ctx.hits_taken(), "unit": "伤害/下（每秒由扳机频率乘）"}


## 调用方的写法（同 [ShiftAxis] 第 80/82 行，不含它的 stay 系数）：挂自己身上 = +层数 × 主人视角一层，挂对手身上 = −层数 × 对手视角一层
static func caller_axis(ctx: PowerContext, axis: StringName, layers: int, on_self: bool) -> Dictionary:
	var side := ctx.for_carrier(on_self)
	var one := side.axis_value(axis)
	var sign_of_caller := 1.0 if on_self else -1.0
	return {"axis": String(axis), "on_self": on_self, "one": one, "layers": layers, "caller_sign": sign_of_caller,
		"value": sign_of_caller * float(layers) * one}
