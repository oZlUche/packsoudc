## MOD-442：探针效果。按触发它的那条事件追加 [member fan] 条下一层通用事件（编号 = 父编号.i，深度 + 1）。
class_name Mod442Emit
extends CombatEffect

@export var fan: int = 1


func apply(ctx: RuleContext) -> void:
	var p: Dictionary = ctx.event.payload if ctx.event != null else {}
	for i in fan:
		ctx.battle.emit(Mod442Probe.PING, ctx.owner.side, {"id": "%s.%d" % [p.get("id", "?"), i], "d": int(p.get("d", 0)) + 1})


func describe() -> String:
	return ""
