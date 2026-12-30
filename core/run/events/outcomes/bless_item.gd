## 后果（095）：赐福一件 —— 棋盘（其次地上）里能被赐福的最值钱的一件换成赐福版。[member faith] 空 = 激活的信仰（没激活就不做）
class_name BlessItem
extends EventOutcome

@export var faith: StringName = &""


func apply(ctx: EventContext) -> void:
	var fid := faith
	if fid == &"":
		fid = ctx.hooks.active_faith_id()
	if fid == &"" or ctx.items == null:
		return
	for c in [ctx.board, ctx.storage]:
		var inst := Blessings.best_candidate(c, ctx.items, fid)
		if inst != null:
			var was := Names.of(inst.def)
			var one := Blessings.bless_in(c, ctx.storage, inst, ctx.items, fid)
			if one != null:
				ctx.log.append(UiText.t("outcome.blessed") % [was, Names.of(one.def)])
				if c != null and c.has_signal("changed"):
					c.changed.emit()
			return


func describe() -> String:
	return "赐福一件（%s）" % ("激活的信仰" if faith == &"" else String(faith))
