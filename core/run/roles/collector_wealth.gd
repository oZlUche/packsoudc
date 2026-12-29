## COLLECTOR-05 收藏家的持金流六张牌（docs/plans/2026-12-19-collector.md、2026-12-19-collector-investment.md）。
##
## - 消费账本 S：出征起一直记（不看拿没拿牌、奉没奉神），存在 [member RunState.exhibit] 的 `ledger`：
##   `paid` 投资、刷新、服务、雇佣、绕行的实付；`goods` 各店买卖的净支出（可以是负的，读的时候最低按零）
## - 一次开战：服务早已付清，锁定余额 B 与账本 S。有【身价】时 W = B + 柜内估值，否则 W = B。
##   【财大气粗】物理 =（W +【千金散尽】的 S 一半）× 比例；【金甲】只读 W；【一掷千金】只读本次待结算的消费。全部向下取整
extends RefCounted

const CollectorExhibit := preload("res://core/run/roles/collector_exhibit.gd")

const LEDGER := "ledger"
const WEALTH := &"card_collector_wealth"
const POMP := &"card_collector_pomp"
const THROW := &"card_collector_throw"
const SQUANDER := &"card_collector_squander"
const GILDED := &"card_collector_gilded"
const WORTH := &"card_collector_worth"
## 财大气粗的比例：没有声势、声势 Ⅰ～Ⅲ
const PCT: Array[int] = [5, 7, 9, 11]
## 金甲每级占 W 的千分比
const GILDED_PERMILLE := 30
## 一掷千金按消费时的层数换算，独立于整局累计消费。
const PENDING := "throw_pending"
const TIERS: Array[int] = [10, 25, 50]
## 钱包流水的理由：服务一律 `service_*`，另外这些也算消费
const PAID_REASONS: Array[StringName] = [&"shop_refresh", &"collector_invest", &"detour"]
const GOODS_REASONS: Array[StringName] = [&"shop", &"shop_sell", &"shop_stall"]


static func _rank(run: RunState, id: StringName) -> int:
	if not CollectorExhibit.is_collector(run):
		return 0
	return preload("res://core/run/role_rules.gd").rank(run, String(id).trim_prefix("card_collector_"))


#region 消费账本
## 钱包的每一笔：[param delta] 负的是花。同一个理由退回来的钱冲销原账
static func record(run: RunState, delta: int, reason: StringName) -> void:
	if not CollectorExhibit.is_collector(run) or delta == 0:
		return
	var key := ""
	if GOODS_REASONS.has(reason):
		key = "goods"
	elif PAID_REASONS.has(reason) or String(reason).begins_with("service_"):
		key = "paid"
	if key == "":
		return
	var book: Dictionary = run.exhibit.get(LEDGER, {})
	book[key] = int(book.get(key, 0)) - delta
	run.exhibit[LEDGER] = book
	var rank := _rank(run, THROW)
	if rank > 0:
		_record_pending(run, "goods" if key == "goods" else String(reason), -delta, rank)


## 按消费种类分账。退款优先冲销高档消费，卖货盈余只抵本场之后的购入。
static func _record_pending(run: RunState, key: String, cost: int, rank: int) -> void:
	var pending: Dictionary = run.exhibit.get(PENDING, {})
	var amounts: Array = pending.get(key, [0, 0, 0])
	if cost > 0:
		# 先卖后买时，先抵掉本场已有的售款。
		var credit := mini(cost, maxi(0, -int(amounts[0])))
		amounts[0] = int(amounts[0]) + credit
		var i := mini(rank, TIERS.size()) - 1
		amounts[i] = int(amounts[i]) + cost - credit
	else:
		for i in range(TIERS.size() - 1, 0, -1):
			var refund := mini(int(amounts[i]), -cost)
			amounts[i] = int(amounts[i]) - refund
			cost += refund
		amounts[0] = int(amounts[0]) + cost
	pending[key] = amounts
	run.exhibit[PENDING] = pending


static func pending_damage(run: RunState) -> int:
	if _rank(run, THROW) <= 0:
		return 0
	var total := 0
	var pending: Dictionary = run.exhibit.get(PENDING, {})
	for amounts: Array in pending.values():
		for i in TIERS.size():
			total += maxi(0, int(amounts[i])) * TIERS[i]
	@warning_ignore("integer_division")
	return total / 100


## 累计消费 S
static func spent(run: RunState) -> int:
	var book: Dictionary = run.exhibit.get(LEDGER, {}) if run != null else {}
	return maxi(0, int(book.get("paid", 0))) + maxi(0, int(book.get("goods", 0)))
#endregion


#region 一次开战
## 预览与编译都只读。真正开战才清空本次累计。
static func snapshot(run: RunState) -> Dictionary:
	var b := run.wallet.balance if run != null and run.wallet != null else 0
	var s := spent(run)
	var w := b
	if _rank(run, WORTH) > 0:
		w += int(CollectorExhibit.appraise(run.board)["value"])
	var physical := 0
	if _rank(run, WEALTH) > 0:
		var pct: int = PCT[clampi(_rank(run, POMP), 0, PCT.size() - 1)]
		@warning_ignore("integer_division")
		physical = (2 * w + (s if _rank(run, SQUANDER) > 0 else 0)) * pct / 200
	@warning_ignore("integer_division")
	var armor := w * GILDED_PERMILLE * _rank(run, GILDED) / 1000
	var stake := pending_damage(run)
	return {"balance": b, "spent": s, "armor": armor, "physical": physical, "stake": stake}


## 开战前锁定：写进玩家的 [CombatantSpec]（都是零就不写）
static func compile(run: RunState, spec: CombatantSpec) -> void:
	if spec == null or not CollectorExhibit.is_collector(run):
		return
	var snap := snapshot(run)
	if int(snap["armor"]) + int(snap["physical"]) + int(snap["stake"]) > 0:
		CollectorBattle.of(spec).exhibit["wealth"] = {"armor": snap["armor"], "physical": snap["physical"], "stake": snap["stake"]}


## 取消战前准备或只预演时不调用。
static func consume(run: RunState) -> void:
	if _rank(run, THROW) > 0:
		run.exhibit.erase(PENDING)
#endregion


#region 给人看的
## 战前只展示已付的雇佣费、余额与开场效果。
static func summary(run: RunState) -> String:
	if _rank(run, WEALTH) + _rank(run, GILDED) == 0:
		return ""
	var snap := snapshot(run)
	var stake := int(snap["stake"])
	var out: Array[String] = []
	var hired := _hired(run)
	if hired > 0:
		out.append(UiText.t("role.wealth_cost") % hired)
	out.append(UiText.t("role.wealth_left") % int(snap["balance"]))
	var top := " · ".join(out)
	out.clear()
	if int(snap["armor"]) > 0:
		out.append(UiText.t("role.wealth_armor") % int(snap["armor"]))
	if _rank(run, WEALTH) > 0:
		out.append(UiText.t("role.wealth_physical") % int(snap["physical"]))
	if stake > 0:
		out.append(UiText.t("role.wealth_true") % stake)
	return top if out.is_empty() else top + "\n" + " · ".join(out)


## 这一场已经付掉的雇佣费
static func _hired(run: RunState) -> int:
	const Shop := preload("res://core/run/roles/private_shop.gd")
	var escort := int(Shop.PRICES[Shop.ESCORT]) if Shop.escort_booked(run) else 0
	return escort + Shop.shooters(run) * int(Shop.PRICES[Shop.BOUNTY])     # COLLECTOR-08 射手


## 选牌页接在牌面后面的一句：【身价】写现在哪几张牌会受益，【千金散尽】写已经花了多少
static func now_text(run: RunState, card_id: StringName) -> String:
	if not CollectorExhibit.is_collector(run):
		return ""
	if card_id == SQUANDER:
		return UiText.t("role.squander_now") % spent(run)
	if card_id != WORTH:
		return ""
	var lv := LevelModule.of(run)
	var names: Array[String] = []
	for id: StringName in [WEALTH, GILDED]:
		if lv != null and lv.count_of(id) > 0:
			names.append(Names.of(lv.card_def(id)))
	return UiText.t("role.worth_none") if names.is_empty() else UiText.t("role.worth_now") % UiText.t("role.worth_join").join(names)
#endregion
