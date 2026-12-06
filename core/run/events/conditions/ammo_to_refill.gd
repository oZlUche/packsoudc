## 条件（453 A）：包里（棋盘上）有没满的箭捆 —— 没有就把休息点的【削箭】藏起来（配 hide_when_locked）
class_name AmmoToRefill
extends EventCondition


func check(ctx: EventContext) -> bool:
	if ctx == null or ctx.board == null:
		return false
	return ctx.board.items().any(func(i) -> bool: return Fletching.short_of(i as ItemInstance) > 0)


func describe() -> String:
	return UiText.t("cond.no_ammo_to_refill")
