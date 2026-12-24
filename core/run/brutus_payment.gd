class_name BrutusPayment
extends RefCounted

## 探索体力实付理由。
const REASON: StringName = &"brutus_burn"


## 正式战斗准入。燃命（[member BrutusBattle.burn]）进入时表示已选燃命；本函数只把本场不允许的情况改为 false。
## 0 代价场排除，负数必死核心允许，至少两颗探索体力才允许，不改变体力。
static func prepare(me: CombatantSpec, vitality: Vitality, loss_cost: int) -> void:
	if me == null or not BrutusBattle.of(me).burn:
		return
	if loss_cost == 0 or vitality == null or vitality.current < 2:
		BrutusBattle.of(me).burn = false


## 凭据只实付一次。保留 [member BrutusBattle.spent_life] 的触发事实，并置 [member BrutusBattle.settled] 防重复。
static func settle(result: BattleResult, vitality: Vitality) -> bool:
	if result == null:
		return false
	var role := BrutusBattle.of(result)
	if not role.spent_life or role.settled:
		return false
	if vitality == null or vitality.current < 2:
		return false
	role.settled = true
	var paid := vitality.spend(1, REASON)
	if paid <= 0:
		role.settled = false
		return false
	return true
