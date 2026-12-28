## 后果（ROLE-EVENT-01）：角色专属事件里自己的那几件事，[member what] 是哪一件，做法在 [RoleEvents]
class_name RoleEventTurn
extends EventOutcome

## stars 这一趟改星次数变多 / promise 下一趟第一则就是它，还能任选
@export var what: StringName = &""
## stars：拿到的那张图、之后的每张图各多改几次
@export var here: int = 0
@export var later: int = 0


func apply(ctx: EventContext) -> void:
	ctx.hooks.role_event_turn(self)


func describe() -> String:
	return "专属事件里的事：%s" % what
