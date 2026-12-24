## TECH-TREE-01【大单】：每家商店头一件货的买价乘一个倍数，之后原价（[member ShopSession.first_mult]）
class_name ShopFirstDiscount
extends RunEffect

@export var factor: float = 0.8


func modify(ctx: RunContext) -> void:
	ctx.shop_first_mult = minf(ctx.shop_first_mult, clampf(factor, 0.0, 1.0))


func describe() -> String:
	return UiText.t("bonus.shop_first") % factor
