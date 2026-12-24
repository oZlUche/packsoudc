## 条件（EVENT-ROLE-01 认得你的人）：这一局走的是角色 [member character]。配 hide_when_locked：换了人，这个选项整个不出现
class_name CharacterIs
extends EventCondition

@export var character: StringName = &""


func check(ctx: EventContext) -> bool:
	return ctx != null and character != &"" and ctx.hooks.character_id() == character


func describe() -> String:
	return UiText.t("cond.character") % content_name("characters", character)
