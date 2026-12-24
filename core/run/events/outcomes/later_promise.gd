## 后果（LATER-01）：答应一件撤离时才知道结果的事，做法在 [LaterEvents]
class_name LaterPromise
extends EventOutcome

## goat 看着羊 / box 不打开盒子 / open 当场打开（一件稀有装备） / bet 押自己出得去 / against 押自己出不去
@export var what: StringName = &""
## 押了几金（钱由同一个选项的 [ChangeMoney] 扣）
@export var stake: int = 0
## 押自己出不去：战败时营地得几金
@export var prize: int = 0


func apply(ctx: EventContext) -> void:
	ctx.hooks.later_promise(self, ctx)


func describe() -> String:
	return "撤离时才知道：%s%s" % [what, " 押 %d" % stake if stake > 0 else ""]
