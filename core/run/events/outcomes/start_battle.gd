## 后果：开一场战斗。这个点自己有敌人就打它，没有就由敌人池现造一个
class_name StartBattle
extends EventOutcome

## MAP07-F：打赢后，战利品里另加一件搜索物，至少这个稀有度（-1 = 不加）；打输没有
@export var prize_rarity: int = -1


func apply(ctx: EventContext) -> void:
	ctx.start_battle = true
	ctx.battle_prize = maxi(ctx.battle_prize, prize_rarity)


func describe() -> String:
	return "开战" + ("，打赢另给一件（稀有度 ≥ %d）" % prize_rarity if prize_rarity >= 0 else "")
