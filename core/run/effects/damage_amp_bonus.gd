## 报告 478：一条独立的伤害加成（[DamageAmp]）—— 战斗里自己单独乘一次，不和增伤那类状态相加；同一张牌的几层相加。
## 「加多少、什么时候算」都写在这里，卡牌、局外科技、角色被动都能用，不用写代码
class_name DamageAmpBonus
extends RunEffect

const WHEN := {
	&"always": DamageAmp.When.ALWAYS,
	&"self_half": DamageAmp.When.SELF_HALF,
	&"foe_under_half": DamageAmp.When.FOE_UNDER_HALF,
}

## 来源编号（同号相加、异号相乘），一般写牌的 id
@export var source: StringName = &""
@export var percent: int = 0
@export_enum("always", "self_half", "foe_under_half") var when: String = "always"


func modify(ctx: RunContext) -> void:
	if percent > 0:
		ctx.amps.append(DamageAmp.make(source, percent, WHEN.get(StringName(when), DamageAmp.When.ALWAYS)))


func describe() -> String:
	return UiText.t("bonus.damage_amp_" + when) % percent
