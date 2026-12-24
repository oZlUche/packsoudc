## 后果（FELL-01）：看过上回倒下的地方了。记下选了哪一项（[FellMark]），接着照这个点原来的来
class_name FellPick
extends EventOutcome

## foe 上回那种敌人 / plain 普通敌人 / clock 行动钟 / card 多一张牌；空 = 只是看过了
@export var pick: StringName = &""


func apply(ctx: EventContext) -> void:
	FellMark.seen(ctx, pick)
	ctx.start_over = true


func describe() -> String:
	return "看过上回倒下的地方"
