class_name BrutusPayment
extends RefCounted

## 探索体力实付理由。
const REASON: StringName = &"brutus_burn"


## 正式战斗准入。me.brutus_burn 进入时表示已选燃命；本函数只把本场不允许的情况改为 false。
## 0 代价场排除，负数必死核心允许，至少两颗探索体力才允许，不改变体力。
static func prepare(me: CombatantSpec, vitality: Vitality, loss_cost: int) -> void:
	if me == null or not me.brutus_burn:
		return
	if loss_cost == 0 or vitality == null or vitality.current < 2:
		me.brutus_burn = false


## 凭据只实付一次。保留 result.brutus_paid 的触发事实，并置 result.brutus_settled 防重复。
static func settle(result: BattleResult, vitality: Vitality) -> bool:
	if result == null or not result.brutus_paid or result.brutus_settled:
		return false
	if vitality == null or vitality.current < 2:
		return false
	result.brutus_settled = true
	var paid := vitality.spend(1, REASON)
	if paid <= 0:
		result.brutus_settled = false
		return false
	return true
