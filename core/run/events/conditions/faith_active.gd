## 条件（093）：激活了一个信仰。休息点的「神坛」选项靠它：没信仰不显示。
## 113：[member faith] 给了就只认这一位神（信仰 id，如 `brute`）；空 = 哪位都行
## 作者 2026-11-30：信力等级删了，「至少第几阶」这一项随之去掉
class_name FaithActive
extends EventCondition

## 113：只认这一位神（信仰 id）；空 = 任一
@export var faith: StringName = &""


func check(ctx: EventContext) -> bool:
	if ctx == null:
		return false
	if faith != &"" and ctx.hooks.active_faith_id() != faith:
		return false
	return ctx.hooks.has_faith()


func describe() -> String:
	var who := UiText.t("cond.faith_any") if faith == &"" else UiText.t("cond.quoted") % content_name("faiths", faith)
	return UiText.t("cond.faith_active") % who
