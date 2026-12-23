## MARCUS-02【守住阵线】（马库斯质变 02P8）：每次实际格挡，把挡下量的 60% 储为反攻；储到此刻有效格挡的 200% 立即自动释放，
## 或下一次自己的武器自主出手命中时提前释放（[member DamagePacket.auto_weapon]，接力等额外发动不算）。释放 = 一次等于储备的普通物理攻击（来源编号 0），然后清空。
## 释放不耗耐、不算出手（不发 ITEM_FIRED，所以不算轮击 / 接力），这一下被挡也不会再储（不连锁）。庇护、护甲、闪避不积累。
## 每侧每场独立：[member CombatantRuntime.line_on] 由编译带进来，储备只在战斗内。
extends RefCounted

## 挡下量的这么多百分比储为反攻
const STORE_PCT := 60
## 储到有效格挡的这么多百分比自动释放
const FULL_PCT := 200
## 释放那一下的来源标记（伤害日志 / 回放认它；储备不吃这一下）
const ORIGIN := "marcus_line"


## 受伤后（[method DamageResolver.resolve] 第 6 步）：守方储备、攻方提前释放。每包最多储一次
static func after_damage(ctx: BattleContext, victim: CombatantRuntime, packet: DamagePacket) -> void:
	if ctx == null or packet == null or packet.origin == ORIGIN:
		return
	if victim != null and victim.line_on and packet.block > 0 and packet.aegis <= 0 and victim.is_alive():
		victim.line_store += StatMath.mul(packet.block, StatMath.from_percent(STORE_PCT))
		var full := StatMath.mul(maxi(0, victim.stat(BattleStats.BLOCK)), StatMath.from_percent(FULL_PCT))
		if full > 0 and victim.line_store >= full:
			release(ctx, victim)
			return
	if not packet.auto_weapon or packet.route != DamagePacket.Route.ATTACK or packet.source_side < 0:
		return
	if victim != null and packet.source_side == victim.side:
		return
	var attacker: CombatantRuntime = ctx.sides[packet.source_side] if packet.source_side < ctx.sides.size() else null
	if attacker != null and attacker.line_on and attacker.line_store > 0 and attacker.is_alive() and packet.final > 0:
		release(ctx, attacker)


## 放掉 [param owner] 的全部储备：打对手一下普通物理攻击，然后清空
static func release(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var amount := owner.line_store
	owner.line_store = 0
	var foe := ctx.opponent_of(owner)
	if amount <= 0 or foe == null or foe.dead:
		return
	DamageResolver.deal(ctx, foe, amount, DamageTypes.PHYSICAL, owner.side, 0, DamagePacket.Route.ATTACK, ORIGIN)
