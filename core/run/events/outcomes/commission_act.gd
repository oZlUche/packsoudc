## 336（阵营与委托 W1）：后果 —— 在这个撤离点上做 [member action]（`inspect` 查验 / `deliver` 交信 / 415 `talk` 和万神院的代表谈话），记进这一局的委托进度。
## 交信当场成立（之后败退也算）。结果页写一句：查验了 / 信已送达 / 委托办成（带回的那一步写「记下了，撤离回营才算」）
class_name CommissionAct
extends EventOutcome

@export var action: StringName = &"inspect"


func apply(ctx: EventContext) -> void:
	if ctx == null or ctx.hooks == null:
		return
	for row in ctx.hooks.commission_act(action, ctx.node):
		var name := Names.of(Commissions.def(StringName(String((row as Dictionary).get("id", "")))))
		if action == &"deliver":
			ctx.log.append(UiText.t("notice.delivered") % name)
		elif action == CommissionModule.DONATE:
			ctx.log.append(UiText.t("notice.meal_left"))
		elif action == &"inspect" and not bool(row.get("finished", false)):
			ctx.log.append(UiText.t("notice.inspected"))
		if bool(row.get("finished", false)):
			ctx.log.append(UiText.t("notice.commission_carry" if _carried(row) else "notice.commission_done") % name)


## 这一步是带回的（[constant CommissionStage.CARRY]）：现场只是记下，撤离才算办成 —— 不能写「办成」（415 / 154 B）
static func _carried(row: Dictionary) -> bool:
	var d := Commissions.def(StringName(String(row.get("id", ""))))
	var s := int(row.get("stage", -1))
	return d != null and s >= 0 and s < d.stages.size() and d.stages[s].where == CommissionStage.CARRY


func describe() -> String:
	return "委托：%s" % action
