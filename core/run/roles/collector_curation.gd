## COLLECTOR-07 收藏家的策展和避战牌（docs/plans/2026-12-19-collector.md「两条路线」）：
## 【轻装布展】【贵宾通行证】【常客】。巡展收入的新组合在 collector_exhibit.gd，【实物演示】在 collector_catalog.gd，
## 改展柜大小在 collector_case.gd。
extends RefCounted

const CHARACTER := &"collector"
const PASS := &"vip_pass"
## 借来的记号（[constant ItemInstance.ISSUED_KEY]）：不能卖、不能托付，离场收回
const PASS_MARK := "vip_pass"
## 【轻装布展】每级把柜内总重减掉几成（百分数）
const LIGHT := [0, 50, 75, 100]
## 绕行的价钱；【常客】每级减 15%，向上取整
const FEES := {&"battle": 60, &"elite": 180}
const REGULAR_STEP := 15


static func _rank(run: RunState, key: String) -> int:
	return preload("res://core/run/role_rules.gd").rank(run, key)


static func is_collector(run: RunState) -> bool:
	return run != null and run.character_id == CHARACTER


#region 轻装布展
## 柜内展品折算前、折算后的重量。折的是合计，最后向上取整；没有这张牌两个数一样
static func case_weight(run: RunState, rules: Array) -> Vector2i:
	if not is_collector(run) or run.board == null:
		return Vector2i.ZERO
	var sum := 0.0
	for uid in Showcase.exhibits(run.board):
		var inst := run.board.get_item(int(uid))
		sum += float(ItemWeight.of_in(inst, run.board)) * ItemWeight._scale_factor(inst.def, rules)
	var cut: int = LIGHT[clampi(_rank(run, "light"), 0, 3)]
	return Vector2i(roundi(sum), roundi(sum) if cut == 0 else ceili(sum * (100 - cut) / 100.0 - 0.0001))


static func weight_relief(run: RunState, rules: Array) -> int:
	if _rank(run, "light") <= 0:
		return 0
	var w := case_weight(run, rules)
	return w.x - w.y
#endregion


#region 贵宾通行证
## 拿牌那一下：借来的通行证落到当前地面，照「直接给道具」的做法弹一次「获得」
static func grant_pass(run: RunState) -> ItemInstance:
	var def := run.items.get_def(PASS) if run != null and run.items != null else null
	if def == null or run.storage == null:
		return null
	var inst := ItemInstance.create(def)
	inst.state[ItemInstance.ISSUED_KEY] = PASS_MARK
	if not run.storage.admit(inst):
		return null
	run.record_source(inst, PASS_MARK)
	var lv := LevelModule.of(run)
	if lv != null:
		lv.note_gift(inst, true)
	return inst


## 通行证在柜外的包里
static func pass_ready(run: RunState) -> bool:
	if run == null or run.board == null:
		return false
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if inst.def.id == PASS and not Showcase.shown(run.board, inst):
			return true
	return false


## 这一场的绕行价；绕不开的 0。只认地图上看得见的普通战斗和精英点：首领、猎手、别处引出来的战斗都不行
static func detour_fee(run: RunState) -> int:
	var node := run.events.pending_battle_node() if run != null and run.events != null else null
	if node == null or String(run.events.pending_battle.get("kind", "node")) != "node":
		return 0
	var type := StringName(String(run.events.pending_battle.get("type", "")))
	if not FEES.has(type) or NodeEvents.effective_type(node) != type:
		return 0
	var pct := 100 - REGULAR_STEP * mini(3, _rank(run, "regular"))
	return ceili(int(FEES[type]) * pct / 100.0)


## 战前屏摆不摆「绕行」键：有这张牌、没改信、这一场绕得开
static func detour_offered(run: RunState) -> bool:
	return is_collector(run) and _rank(run, "pass") > 0 and detour_fee(run) > 0


## 绕不了的原因（给玩家看）；空串 = 能绕
static func detour_reason(run: RunState) -> String:
	if not detour_offered(run):
		return UiText.pick({"zh": "这一场绕不开", "en": "This fight can't be avoided"})
	if not pass_ready(run):
		return UiText.pick({"zh": "贵宾通行证要放在展示柜外的包里", "en": "Keep the VIP Pass in a bag outside the display case"})
	if not run.wallet.can_afford(detour_fee(run)):
		return UiText.t("shop.refresh_poor")
	return ""


static func detour_label(run: RunState) -> String:
	return UiText.pick({"zh": "绕行（%d 金）", "en": "Go Around (%d coins)"}) % detour_fee(run)


static func detour_tip() -> String:
	return UiText.pick({"zh": "出示贵宾通行证，付钱绕过去。敌人留在原处，没有经验和战利品", "en": "Show the VIP Pass and pay to go around. The enemy stays put. No XP and no loot"})


## 付钱绕行：这一场清掉，敌人留着，人留在点上，可以继续走。返回原因（空 = 绕开了）
static func detour(run: RunState) -> String:
	var why := detour_reason(run)
	if why != "":
		return why
	var node := run.events.pending_battle_node()
	if not run.wallet.spend(detour_fee(run), &"detour"):
		return UiText.t("shop.refresh_poor")
	run.events.pending_battle = {}
	run.events.battle_retreated.emit(node)
	return ""
#endregion
