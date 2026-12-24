## GARDENER-04【菌灵】的一发孢子：属性里的伤害 × [member share]，再加袋里道具给的附加效果。
## 第几发由 [SporeCadence] 记着；`delayed` = 第二发是第一发打中后的爆开（不算攻击，也不再引出别的）
class_name SporeShot
extends DealDamage

const LANDED := &"spore_landed"
const CRIT := &"spore_crit"

## 这一发占一轮伤害的几成
@export var share: float = 1.0
@export var delayed: bool = false
## 伏击抢先的那一发：打完把同一只菌袋已经排好的那一发推到下一轮
@export var ambush: bool = false
## 对有护甲的敌人多打百分之几
@export var shell: int = 0
## 停住敌人武器的概率
@export var stall: int = 0
## 越过护甲的百分比
@export var pierce: int = 0
## 再补一发半伤的概率
@export var follow: int = 0
## 附加火焰伤害，占实际伤害的百分比
@export var kindle: int = 0

const STALL_SEC := 0.5


func apply(ctx: RuleContext) -> void:
	var foe := ctx.opponent()
	if foe == null or foe.dead:
		return
	var st := ctx.state()
	var i := int(st.get(SporeCadence.FIRED, 0))
	var base := ctx.item_stat(BattleStats.DAMAGE, 0)
	if delayed and i > 0:
		if bool(st.get(LANDED, false)):
			_hit(ctx, foe, base, share, bool(st.get(CRIT, false)), DamagePacket.Route.EFFECT)
		return
	var crit := DealDamage.roll_crit(ctx)
	var landed := _hit(ctx, foe, base, share, crit, DamagePacket.Route.ATTACK)
	st[LANDED] = landed
	st[CRIT] = crit
	if i == 0:
		if landed and stall > 0 and not foe.dead and ctx.roll("spore_stall", 1, 100, stall) <= stall:
			var hold := StaggerWeapons.new()
			hold.seconds = STALL_SEC
			hold.apply(ctx)
		if follow > 0 and not foe.dead and ctx.roll("spore_follow", 1, 100, follow) <= follow:
			_hit(ctx, foe, base, 0.5, false, DamagePacket.Route.ATTACK)
	if ambush:
		var rt := SporeAmbushCadence.shooter(ctx)
		var next := RuleContext.create(ctx.battle, ctx.owner, rt)
		ctx.battle.schedule.delay_item(ctx.owner.side, ctx.source_uid(), (rt.rule.cadence as SporeCadence)._duration(next))


## 打一发；返回有没有打中（没被取消）
func _hit(ctx: RuleContext, foe: CombatantRuntime, base: int, part: float, crit: bool, way: int) -> bool:
	var raw := roundi(base * part)
	if crit and not ctx.owner.crit_plain:
		raw = StatMath.mul(raw, maxi(0, ctx.item_stat(BattleStats.CRIT_DAMAGE, BattleStats.default_base(BattleStats.CRIT_DAMAGE))))
	if shell > 0 and foe.resources.current(BattleStats.RES_ARMOR) > 0:
		raw += StatMath.mul(raw, StatMath.from_percent(shell))
	if raw <= 0:
		return false
	var through := StatMath.mul(raw, StatMath.from_percent(pierce))
	var main := _packet(ctx, foe, raw - through, crit, way)
	DamageResolver.resolve(ctx.battle, main)
	var dealt := main.absorbed - main.applied
	if through > 0 and not foe.dead:
		var sharp := _packet(ctx, foe, through, crit, way)
		sharp.penetration = true
		sharp.pierce_block = true     # 格挡已经在前面那一份上扣过一次
		DamageResolver.resolve(ctx.battle, sharp)
		dealt += sharp.absorbed - sharp.applied
	if kindle > 0 and dealt > 0 and not foe.dead:
		DamageResolver.deal(ctx.battle, foe, StatMath.mul(dealt, StatMath.from_percent(kindle)), DamageTypes.FIRE, ctx.owner.side, ctx.source_uid())
	return not main.cancelled


func _packet(ctx: RuleContext, foe: CombatantRuntime, raw: int, crit: bool, way: int) -> DamagePacket:
	var p := DamagePacket.create(damage_type, raw, foe, ctx.owner.side, ctx.source_uid(), way)
	p.crit = crit
	p.fire_seq = ctx.fire_seq
	return p


func estimated_damage(stats: StatSet) -> float:
	return super(stats) * share if not ambush else 0.0


func describe() -> String:
	return UiText.t("fx.spore_ambush") % roundi(share * 100.0) if ambush else UiText.t("fx.spore")
