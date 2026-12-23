## 条件（ROLE-MERCHANT-01）：行商打发猎手付得起 —— [member coin] = 钱包够 [constant MerchantRoute.HUNTER_FEE]，
## 否则背包里有能交出去的普通货物（[method MerchantRoute.goods_of]）
class_name MerchantCanBribe
extends EventCondition

@export var coin: bool = true


func check(ctx: EventContext) -> bool:
	if ctx == null:
		return false
	if coin:
		return ctx.wallet != null and ctx.wallet.can_afford(MerchantRoute.HUNTER_FEE)
	return ctx.board is GridInventory and MerchantRoute.goods_of(ctx.board as GridInventory) != null


func describe() -> String:
	return MerchantRoute.tx(MerchantRoute.X_FUNDS if coin else MerchantRoute.X_NO_GOODS)
