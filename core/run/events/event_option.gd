## 事件的一个选项：一行字，若干条件（都满足才能选），若干后果（按顺序执行）。
class_name EventOption
extends Resource

@export var label: String = ""
## 091：别的语言的选项文字，`{"en": "..."}`；事件屏用 [method label_for] 取
@export var labels: Dictionary = {}
## 标签（082）：信力的「在事件中选特定选项」按它认（[EventChoiceDeed.tag]）；别的机制以后也可以看
@export var tags: Array[StringName] = []
## 条件不满足时：灰掉（默认）还是干脆不显示
@export var hide_when_locked: bool = false
## 113：条件没过时给玩家看的一句（模板，可用占位符）。不显示的选项在事件屏底部灰字显示它；灰掉的选项用它替代条件的默认说明。
## 教程的门禁靠它说「为什么现在不行」（「先把护符放进包里」）
@export var hint_when_hidden: String = ""
## 221 F2：别的语言的那一句，`{"en": "…"}`（同 [member labels]）
@export var hints_when_hidden: Dictionary = {}
@export var requires: Array[EventCondition] = []
@export var outcomes: Array[EventOutcome] = []


## 当前语言（或指定语言）下的选项文字；没写回落 label（[method Names.pick]）
func label_for(lang: String = "") -> String:
	return Names.pick(labels, label, lang)


## 221 F2：当前语言（或指定语言）下的「为什么现在不行」；没写回落 hint_when_hidden
func hint_for(lang: String = "") -> String:
	return Names.pick(hints_when_hidden, hint_when_hidden, lang)


## 每一条条件都过了才能选。返回第一条没过的说明；空串 = 能选
func locked_reason(ctx: EventContext) -> String:
	for c in requires:
		var cond := c as EventCondition
		if cond != null and not cond.check(ctx):
			# MOD-487：空串在这里表示「能选」，失败条件没写说明也不能放行 —— 回落通用理由
			var why := cond.describe_in(ctx)
			return why if why.strip_edges() != "" else UiText.t("cond.not_met")
	for o in outcomes:
		var why := (o as EventOutcome).blocked_reason(ctx) if o != null else ""
		if why != "":
			return why
	return ""
