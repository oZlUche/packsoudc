## 后果（NIGHT-EVENT-01）：夜里、天候里的事件才有的那几件，[member what] 是哪一件，做法在 [SkyEvents]
class_name SkyTurn
extends EventOutcome

## knock 下次白天来头一家店便宜 / stars 首领以前的点都看得见 / xp 几场普通战斗的经验 / look 站着再看一圈 / thin 雾薄一点 /
## clock 行动钟多几点 / jar 交一只罐子换药 / roof 交一块料补屋顶，这里变成休息点
@export var what: StringName = &""


func apply(ctx: EventContext) -> void:
	ctx.hooks.sky_turn(what, ctx)


func blocked_reason(ctx: EventContext) -> String:
	return ctx.hooks.sky_refusal(what)


func describe() -> String:
	return "夜里、天候里的事：%s" % what
