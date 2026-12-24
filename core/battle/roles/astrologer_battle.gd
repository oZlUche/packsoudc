## 占星师在战斗里的专属部分（ASTRO-MORE-01）。加伤害的两条是 [DamageAmp]，不在这里
class_name AstrologerBattle
extends RoleBattle

## 【借星】借到水：第一次有效治疗多回百分之几（开战前填好）
var first_heal := 0
## 场上：上面那次用掉了；【合相】同线的药已经多回过一次的（uid → true）
var healed := false
var rung: Dictionary = {}


static func of(spec: CombatantSpec) -> AstrologerBattle:
	var role := spec.role as AstrologerBattle
	if role == null:
		role = AstrologerBattle.new()
		spec.role = role
	return role


func fresh() -> RoleBattle:
	var r := AstrologerBattle.new()
	r.first_heal = first_heal
	return r


func healing(me: CombatantRuntime, amount: int) -> int:
	if first_heal <= 0 or healed or amount <= 0 or not hurt_now(me):
		return amount
	healed = true
	return amount + StatMath.mul(amount, StatMath.from_percent(first_heal))


## 没满血，回了才算有效
static func hurt_now(me: CombatantRuntime) -> bool:
	return me.resources.current(BattleStats.RES_HP) < me.resources.maximum(BattleStats.RES_HP)
