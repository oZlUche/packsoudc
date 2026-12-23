## 消耗资源：耐力、法力等。
##
## 面板消耗可写死在本条上，也可取自属性键（[member amount_stat]）——
## 取自属性时会走 4.3 公式结算，「减少耐力消耗 20%」就是一条普通 StatModifier。
class_name ResourceCost
extends Cost

@export var resource_key: StringName = &"stamina"
## 面板消耗；amount_stat 非空时以属性值为准
@export var amount: float = 10.0
## 从属性表取消耗值，例如 stamina_cost
@export var amount_stat: StringName = &""
## P04-4（A7，Codex b9d231d9f）：同一条规则里同种资源几笔合计付不起时，[method RuleEngine.unpaid] 交回的那份「合计」副本：
## 合计要多少（定点）、几笔。拒绝原因按合计写，不按最后一笔。-1 = 单笔
var summed := -1
var parts := 1


func _amount_fp(ctx: RuleContext) -> int:
	var v := StatMath.from_float(amount)
	if amount_stat != &"":
		var from_stats := ctx.item_stat(amount_stat, -1)
		if from_stats >= 0:
			v = from_stats
	elif resource_key == BattleStats.RES_STAMINA:
		v = StatMath.mul(v, ctx.owner.item_cost_factor(ctx.runtime.source_uid))     # 256：写死的耐力消耗也吃打折与灵巧轴
	if ctx.kind == RuleEngine.KIND_CALL and not ctx.outer_drive and resource_key == BattleStats.RES_STAMINA:
		v = roundi(v * (100 - ctx.owner.gear_discount) / 100.0 * pow(0.9, int(ctx.owner.gear_cards.get("energy", 0))))
	if ctx.kind == RuleEngine.KIND_AUTO and resource_key == BattleStats.RES_STAMINA and not ctx.owner.star_discount.is_empty():
		var discount := int(ctx.owner.star_discount.get(ctx.source_uid(), 0))
		v = roundi(v * (100 - discount) / 100.0)
	if ctx.owner.first_cost_pct > 0 and _first_cost(ctx):
		v = roundi(v * (100 - ctx.owner.first_cost_pct) / 100.0)
	return _numbed(ctx, v)


## GARDENER-03【配菜】：第一次耗耐力的武器出手少耗的那份管不管这一下（额外行动本来就不耗耐力）
func _first_cost(ctx: RuleContext) -> bool:
	return resource_key == BattleStats.RES_STAMINA and ctx.runtime.buff == null and ctx.owner.tags_of(ctx.source_uid()).has(&"weapon")


## 175 补充四：麻痹 —— 付耐力时 × (1 + 层数 × 每层%)（[member BuffDef.decay_halve_on] = `stamina_paid` 的状态）；
## 和 105 的灵巧 / 笨拙轴并列连乘（轴已经乘在属性里），不混进轴
func _numbed(ctx: RuleContext, v: int) -> int:
	if resource_key != BattleStats.RES_STAMINA or v <= 0:
		return v
	var pct := ctx.owner.percent_on(BuffDef.HALVE_STAMINA_PAID)
	return StatMath.mul(v, StatMath.ONE + StatMath.from_float(pct / 100.0)) if pct > 0.0 else v


func can_pay(ctx: RuleContext) -> bool:
	var v := _amount_fp(ctx)
	return ctx.owner.resources.can_afford(resource_key, v) or _from_hp(ctx, v)


## P04-4（A7）：这一笔要扣多少（定点，已含打折、麻痹）
func need(ctx: RuleContext) -> int:
	return _amount_fp(ctx)


## P04-4（A7）：同一条规则里同一种资源的几笔加起来 [param total] 付不付得起（耐力照样认【竭力】那条路：差额比身上的生命少）。
## 一笔一笔看都够、合起来不够的不许出手 —— 否则第二笔扣到 0 就停，等于少付（越权消耗）
func can_pay_total(ctx: RuleContext, total: int) -> bool:
	return ctx.owner.resources.can_afford(resource_key, total) or _from_hp(ctx, total)


## 蛮神【竭力】（作者 11-28 选 B）：耐力不够时差多少（定点；不走竭力 = 0）
func _shortfall(ctx: RuleContext, v: int) -> int:
	var me := ctx.owner
	if resource_key != BattleStats.RES_STAMINA or not (me.stamina_from_hp or RuleBreakers.pays_in_blood(ctx)) or v <= 0 or not me.resources.has(resource_key):
		return 0
	return maxi(0, v - maxi(0, me.resources.current(resource_key)))


## 竭力：差额比身上的生命少（不会把自己打死）就能付
func _from_hp(ctx: RuleContext, v: int) -> bool:
	var gap := _shortfall(ctx, v)
	var res := ctx.owner.resources
	if gap > 0 and not ctx.owner.stamina_from_hp:
		return res.has(BattleStats.RES_HP) and RuleBreakers.blood_enough(ctx, gap)     # UNIQUE-01 断弦
	return gap > 0 and res.has(BattleStats.RES_HP) and res.current(BattleStats.RES_HP) > gap


func pay(ctx: RuleContext) -> void:
	var v := _amount_fp(ctx)
	var paid_stamina := 0
	if not ctx.owner.resources.can_afford(resource_key, v) and _from_hp(ctx, v):
		# 剩下的耐力先用光，差额用生命补。失去的生命，不是受到的伤害：不过护甲、格挡、痛觉残留；怒气由 [BruteRage] 听这一条去攒。
		# 作者 11-28 确认台 122 选 B：这一下照样算「付了耐力」（麻痹照常减半），剩 0 耐力、整笔用生命补的也算
		var gap := _shortfall(ctx, v)
		var have := v - gap
		if have > 0:
			paid_stamina = -ctx.owner.resources.change(resource_key, -have, BattleEvent.REASON_COST)
		ctx.owner.resources.change(BattleStats.RES_HP, -gap, BattleEvent.REASON_COST)
		if ctx.owner.stamina_from_hp:
			ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": SkillMomentum.MECHANIC, "key": BruteRage.EXERT_KEY,
				"count": maxi(1, roundi(StatMath.to_float(gap))), "fp": gap, "uid": ctx.runtime.source_uid})
		else:
			RuleBreakers.note_blood(ctx, gap)     # UNIQUE-01 断弦
	else:
		paid_stamina = -ctx.owner.resources.change(resource_key, -v, BattleEvent.REASON_COST)
	if v > 0 and ctx.owner.first_cost_pct > 0 and _first_cost(ctx):
		ctx.owner.first_cost_pct = 0
	if resource_key == BattleStats.RES_STAMINA:
		ctx.owner.halve_on(ctx.battle, BuffDef.HALVE_STAMINA_PAID)     # 用完减半
		if paid_stamina > 0 and ctx.owner.ration_pct > 0 and ctx.owner.tags_of(ctx.source_uid()).has(&"weapon"):
			var gain := StatMath.mul(ctx.owner.resources.maximum(resource_key), StatMath.from_percent(ctx.owner.ration_pct))
			ctx.owner.ration_pct = 0
			ctx.owner.resources.change(resource_key, gain, &"brutus_road_ration")
		if ctx.kind == RuleEngine.KIND_AUTO and paid_stamina > 0 and not ctx.owner.brutus_swing.is_empty():
			var pct := int(ctx.owner.brutus_swing.get(ctx.source_uid(), 0))
			if pct > 0:
				var refund := StatMath.mul(paid_stamina, StatMath.from_percent(pct))
				ctx.owner.resources.change(resource_key, refund, &"brutus_swing")
		if ctx.kind == RuleEngine.KIND_AUTO and paid_stamina > 0 and ctx.owner.unload_fp > 0 and ctx.owner.tags_of(ctx.source_uid()).has(&"weapon"):
			var unload_gain := ctx.owner.unload_fp
			ctx.owner.unload_fp = 0
			var room := maxi(0, ctx.owner.resources.maximum(resource_key) - ctx.owner.resources.current(resource_key))
			if room > 0:
				ctx.owner.resources.change(resource_key, mini(unload_gain, room), &"brutus_road_unload")


func trace_info(ctx: RuleContext) -> Dictionary:
	var out := {"cost": "ResourceCost", "resource": String(resource_key), "need": summed if summed >= 0 else _amount_fp(ctx),
		"have": ctx.owner.resources.current(resource_key) if ctx.owner.resources.has(resource_key) else 0}
	if summed >= 0:
		out["parts"] = parts     # 合计了几笔
	return out


## 合计副本（[member summed]）：同种资源 [param n] 笔加起来要 [param total]
func as_total(total: int, n: int) -> ResourceCost:
	var copy := duplicate() as ResourceCost
	copy.summed = total
	copy.parts = n
	return copy


## 142：「消耗 5 耐力」；按属性取的写属性名（数值随加成变，写死反而错）
func describe() -> String:
	var res := Glossary.resource_name(resource_key)
	if amount_stat != &"":
		return UiText.t("cost.spend_stat") % [res, Glossary.stat_name(amount_stat)]
	return UiText.t("cost.spend") % [TextTemplate.num(amount), res]


## 151：耐力能持续几成（155 补：耐力上限 + 一场的回复，[method PowerWeights.stamina_sustain]）；别的资源不打折
func estimated_factor(ctx: PowerContext, rate: float) -> float:
	return ctx.weights.stamina_sustain(stamina_per_use(ctx.stats) * rate)


## 151 / 155：每次出手耗多少耐力（不是耐力的为 0）。按属性取的看 [param stats]
func stamina_per_use(stats: StatSet) -> float:
	if resource_key != BattleStats.RES_STAMINA:
		return 0.0
	if amount_stat != &"" and stats != null and stats.total_of(amount_stat, -1) >= 0:
		return StatMath.to_float(stats.total_of(amount_stat))
	return amount * StatMath.to_float(stats.percent_factor(BattleStats.STAMINA_COST)) if stats != null else amount
