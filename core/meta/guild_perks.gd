## GUILD-02（docs/plans/2026-12-23-camp-facilities.md 第四节、docs/plans/2026-12-15-faction-rewards.md 第一节）：北境猎盟 50、75、100 声望。
## - 猎饵屋（50，`bait_house`）：出发前花钱买一份猎饵，放进仓库自己带；仓库里有一份就先不卖。
## - 完整剥取（75，`full_dress`）、放归记录（100，`release_log`）：局内的那一半在 [GuildModule]。
class_name GuildPerks
extends RefCounted

const FACTION := &"hunters"
const HOUSE := &"bait_house"
const DRESS := &"full_dress"
const RELEASE := &"release_log"
const PRICE := 24


static func has(meta: MetaState, effect: StringName) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), effect)


## 带进局的：开了哪几样；一样都没有 = 空（不装模块）
static func input_of(meta: MetaState) -> Dictionary:
	var out := {}
	for pair: Array in [["bait", HOUSE], ["dress", DRESS], ["release", RELEASE]]:
		if has(meta, pair[1]):
			out[pair[0]] = true
	return out


## 现在买不了的原因（空 = 能买）
static func buy_why(meta: MetaState, items: ItemDatabase) -> String:
	var def := items.get_def(GuildModule.BAIT) if items != null else null
	if not has(meta, HOUSE) or def == null:
		return UiText.t("bait.closed")
	if meta.warehouse.items().any(func(i: ItemInstance) -> bool: return i.def.id == GuildModule.BAIT):
		return UiText.t("bait.own")
	return UiText.t("bait.poor") if meta.funds < PRICE else ""


## 买一份放进仓库。返回没买成的原因（空 = 买了）
static func buy(meta: MetaState, items: ItemDatabase) -> String:
	var why := buy_why(meta, items)
	if why != "":
		return why
	var inst := ItemInstance.create(items.get_def(GuildModule.BAIT), 0)
	inst.uid = meta.allocate_uid()
	if not meta.warehouse.try_add(inst, true):
		return UiText.t("market.full")
	meta.spend_funds(PRICE)
	meta.changed.emit()
	return ""
