## 后果（EVENT-ROLE-01 跟人偶猜拳）：[member chance] 的机会赢 [member amount] 金，没赢就什么也没有。随机数是这个点的，读档重来还是同一个结果
class_name WinMoney
extends EventOutcome

@export var amount: int = 10
@export_range(0.0, 1.0) var chance: float = 0.5


func apply(ctx: EventContext) -> void:
	if ctx.wallet != null and ctx.rng != null and ctx.rng.randf() < chance:
		ctx.money += ctx.wallet.earn(amount, &"event")


func describe() -> String:
	return "%d%% 赢 %d 金" % [roundi(chance * 100.0), amount]
