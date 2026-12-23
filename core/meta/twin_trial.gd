## FACTION-05（docs/plans/2026-12-15-faction-rewards.md 第一节）：魔法师协会 100【对照试验】——
## 每次有效回营可给一次词条刷新多抽一条候选，从原词条、第一条、第二条里留一条。费用按原价 150% 向上取整，提交时一次付清。
## 机会按「回营几次」记（[constant LogisticsDeals.RETURNS]），用掉的那次回营不再有，也攒不下来。
class_name TwinTrial
extends RefCounted

const FACTION := &"society"
const EFFECT := &"twin_trial"
const FEE_PCT := 150
## [member CommissionBook.perks] 里的键：第几次回营用掉的
const USED_AT := "twin_at"


static func ready(meta: MetaState) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), EFFECT) \
		and int(meta.commissions.perks.get(USED_AT, -1)) != int(meta.commissions.perks.get(LogisticsDeals.RETURNS, 0))


static func spend(meta: MetaState) -> void:
	meta.commissions.perks[USED_AT] = int(meta.commissions.perks.get(LogisticsDeals.RETURNS, 0))


static func fee(base: Dictionary) -> Dictionary:
	var out := {}
	for k in base:
		out[k] = ceili(float(int(base[k]) * FEE_PCT) / 100.0)
	return out
