## 后果（DISPUTE-01）：两方争一件事，帮一边 —— 帮的声望加、另一方减，记进局外，以后那张图多一处小变化（[Sides]）。
## 一则一辈子只选一次；声望不会减到已经开放的节点以下
class_name TakeSide
extends EventOutcome

## 帮哪一方、另一方是谁（[member FactionDef.id]）
@export var faction: StringName = &""
@export var against: StringName = &""
@export var gain: int = 4
@export var lose: int = 2


func apply(ctx: EventContext) -> void:
	var moved := ctx.hooks.take_side(faction, against, gain, lose)
	if Sides.picked(ctx.meta, faction, against):
		ctx.log.append(UiText.t("side_after.%s.%s" % [Sides.event_of(faction, against), faction]))
	for id in moved:
		ctx.reputation[id] = int(ctx.reputation.get(id, 0)) + int(moved[id])


func describe() -> String:
	return "帮%s：声望 +%d，%s −%d" % [faction, gain, against, lose]
