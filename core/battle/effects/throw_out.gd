## THROW-01：扔出去。扔出去以后那几格在这一场里是空的，直到回来（[Throws]）
class_name ThrowOut
extends CombatEffect

const SELF := "self"
const BESIDE := "beside"
const IDLE := "idle"

## self：把自己扔出去；beside：把紧挨着的一份矿石、石类材料扔出去；idle：把整场没动过的最重一件扔出去
@export_enum("self", "beside", "idle") var what: String = SELF
## 几秒后回来（材料、整件东西这一场不回来，不填）
@export var seconds: float = 0.0
## 回来时再打一下，伤害是原来的百分之几（0 = 不打）
@export var back_percent: int = 0
## 回来时，对手最快就绪的那把武器推迟几秒
@export var back_delay: float = 0.0
## 伤害是扔出去那件的重量 × 几
@export var per_weight: float = 0.0
## 天上已经有这么多把同名的，这一下多打 [member air_percent]%（0 = 没有）
@export var air_count: int = 0
@export var air_percent: int = 0


static func of_rules(rules: Array[AbilityRule]) -> ThrowOut:
	for r in rules:
		if r != null:
			for e in r.effects:
				if e is ThrowOut:
					return e as ThrowOut
	return null


## 一条规则扔出去要飞几秒（估算出手频率用）
static func flight_of(rule: AbilityRule) -> float:
	for e in rule.effects:
		if e is ThrowOut:
			return (e as ThrowOut).seconds
	return 0.0


## 现在有没有东西可扔（[ThrowReady]）
func ready(ctx: RuleContext) -> bool:
	match what:
		BESIDE:
			return ctx.owner.throws != null and ctx.owner.throws.ammo_of(ctx.source_uid()) != 0
		IDLE:
			return ctx.owner.throws != null and ctx.owner.throws.heaviest_idle(ctx.owner, ctx.source_uid()) != 0
	return true


func apply(ctx: RuleContext) -> void:
	var throws := ctx.owner.throws
	if throws == null:
		return
	match what:
		BESIDE:
			var stone := throws.ammo_of(ctx.source_uid())
			if stone != 0:
				throws.throw_away(ctx, stone, Throws.NEVER)
		IDLE:
			var idle := throws.heaviest_idle(ctx.owner, ctx.source_uid())
			if idle == 0:
				return
			var hit := DealDamage.new()
			hit.damage_stat = &""
			hit.amount = float(roundi(int(throws.plan.weights[idle]) * per_weight))
			throws.throw_away(ctx, idle, Throws.NEVER)
			hit.apply(ctx)
		_:
			if throws.is_out(ctx.source_uid()):
				return     # 空心环把这一下结算两次：东西只有一件
			var flight := StatMath.from_float(seconds)
			if back_percent > 0:
				WeaponHabits.send_back(ctx, flight, back_percent)
			throws.throw_away(ctx, ctx.source_uid(), flight, StatMath.from_float(back_delay))


func describe() -> String:
	match what:
		BESIDE:
			return UiText.t("fx.throw_beside") % TextTemplate.num(per_weight)
		IDLE:
			return UiText.t("fx.throw_idle") % TextTemplate.num(per_weight)
	var line := UiText.t("fx.throw_self") % TextTemplate.num(seconds)
	if back_percent > 0:
		line += UiText.t("tip.sep") + UiText.t("fx.throw_back_hit") % back_percent
	if back_delay > 0.0:
		line += UiText.t("tip.sep") + UiText.t("fx.throw_back_delay") % TextTemplate.num(back_delay)
	if air_count > 0:
		line += UiText.t("tip.sep") + UiText.t("fx.throw_air") % [air_count, air_percent]
	return line


## 151：估值 —— 回来那一下按自己伤害的百分之几；扔包按一件十斤的估
func estimated_value(ctx: PowerContext) -> float:
	if what == IDLE:
		return 10.0 * per_weight
	if back_percent <= 0 or ctx.stats == null:
		return 0.0
	return StatMath.to_float(ctx.stats.total_of(BattleStats.DAMAGE, 0)) * back_percent / 100.0
