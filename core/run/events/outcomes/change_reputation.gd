## 后果（EVENT-MORE-02）：一方对你的声望加减 —— 当场写进局外的账。
## 一局里同一方加一次、减一次为止（[method RunState.move_rep] 记着，跟存档）；减不会减到已经开放的节点以下；这一方没到营地就不动
class_name ChangeReputation
extends EventOutcome

## 哪一方（[member FactionDef.id]）
@export var faction: StringName = &""
@export var amount: int = 1


func apply(ctx: EventContext) -> void:
	var got := ctx.hooks.move_rep(faction, amount)
	if got != 0:
		ctx.reputation[String(faction)] = int(ctx.reputation.get(String(faction), 0)) + got


func describe() -> String:
	return "%s声望 %+d" % [faction, amount]
