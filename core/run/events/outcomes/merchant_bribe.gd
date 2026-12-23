## 后果（ROLE-MERCHANT-01）：行商打发猎手。只立旗（照逃跑那条路走），[HunterSystem.flee] 认出这个记号就交给
## [method MerchantRoute.bribe]：[member coin] = 付钱，否则交一件普通货物；成了算逃掉，没成照打
class_name MerchantBribe
extends EventOutcome

const COIN := &"merchant_coin"
const GOODS := &"merchant_goods"

@export var coin: bool = true


func apply(ctx: EventContext) -> void:
	ctx.hunter_flee = true
	ctx.flee_skill = COIN if coin else GOODS


func describe() -> String:
	return MerchantRoute.tx("bribe_coin") % MerchantRoute.HUNTER_FEE if coin else MerchantRoute.tx("bribe_goods")
