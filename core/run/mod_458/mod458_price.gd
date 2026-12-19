## MOD-458：固定耐力费用与按属性计价的折扣来源。
## 独立模型（定点）：
## - 固定值且是耐力：基础价 × max(0, 1 + 这件的耗耐乘算) × 灵巧 / 笨拙轴因子
## - 按属性取且这件有该属性（≥ 0）：(属性基础 × max(0, 1 + 乘算)) × 轴因子（轴落在属性终值上）；为 0 就是免费
## - 按属性取但这件没有该属性：回退到写死的基础价，不打折、不吃轴
## - 非耐力：照基础价，不打折、不吃轴、不吃麻痹
## 然后耐力且大于 0 时 × (1 + 麻痹层数 × 每层%)。付款后麻痹层数减半（向下取整）。
## 实际：用这件的规则上下文读 need / can_pay，再真实付一次，记扣掉的量。不碰【竭力】代付。
class_name Mod458Price
extends RefCounted

const K := preload("res://core/run/mod_458/mod458_keys.gd")


## [param c]：{key, amount（定点）, stat（-1 = 无此属性；否则属性基础，定点）, by_stat（bool）, pct（这件耗耐乘算，定点）, axis（层数）, numb（总百分数）}
static func model(c: Dictionary) -> Dictionary:
	var stamina := String(c.get("key", "stamina")) == "stamina"
	var base := int(c["amount"])
	var source := "fixed"
	var pct := maxi(0, StatMath.ONE + int(c.get("pct", 0)))
	var ax := StatAxes.factor(StatAxes.STAMINA_COST, int(c.get("axis", 0))) if int(c.get("axis", 0)) != 0 else StatMath.ONE
	var v := base
	if bool(c.get("by_stat", false)):
		if int(c.get("stat", -1)) >= 0:
			source = "stat"
			base = int(c["stat"])
			v = StatMath.mul(StatMath.mul(base, pct), ax)
		else:
			source = "fallback"
	elif stamina:
		v = StatMath.mul(base, StatMath.mul(pct, ax))
	else:
		source = "plain"
	var before_numb := v
	var numb := float(c.get("numb", 0.0))
	if stamina and v > 0 and numb > 0.0:
		v = StatMath.mul(v, StatMath.ONE + StatMath.from_float(numb / 100.0))
	return {"source": source, "base": base, "discounted": before_numb, "need": v}


## 一件物品第一条规则的上下文
static func context(b: BattleContext, side: int, uid: int) -> RuleContext:
	var owner: CombatantRuntime = b.sides[side]
	for r in owner.rules:
		if (r as RuleRuntime).source_uid == uid:
			return RuleContext.create(b, owner, r)
	return null


## 实际：need、can_pay，再付一次，记实扣和付后麻痹总百分数
static func actual(ctx: RuleContext, cost: ResourceCost) -> Dictionary:
	var res := ctx.owner.resources
	var key := cost.resource_key
	var need := cost.need(ctx)
	var ok := cost.can_pay(ctx)
	var paid := 0
	if ok:
		var before := res.current(key)
		cost.pay(ctx)
		paid = before - res.current(key)
	return {"need": need, "can_pay": ok, "paid": paid, "numb_after": ctx.owner.percent_on(BuffDef.HALVE_STAMINA_PAID)}


static func detail(c: Dictionary, got: Dictionary, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var m := model(c)
	var out := {"model": m, "got": got, "same": int(m["need"]) == int(got["need"])}
	out.merge(k)
	return out
