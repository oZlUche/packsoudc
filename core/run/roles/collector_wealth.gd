## COLLECTOR-05 收藏家的持金流六张牌（docs/plans/2026-12-19-collector.md、2026-12-19-collector-investment.md）。
##
## - 消费账本 S：出征起一直记（不看拿没拿牌、奉没奉神），存在 [member RunState.exhibit] 的 `ledger`：
##   `paid` 投资、刷新、服务、雇佣、绕行与一掷千金的实付；`goods` 各店买卖的净支出（可以是负的，读的时候最低按零）
## - 一次开战：服务早已付清，锁定余额 B 与账本 S。有【身价】时 W = B + 柜内估值，否则 W = B。
##   【财大气粗】物理 =（W +【千金散尽】的 S 一半）× 比例；【金甲】只读 W；【一掷千金】只读 B，打出实付那么多真实伤害。全部向下取整
## - 一掷千金在锁定之后才扣钱，所以进的是下一场的 S。选档是 [member RunState.collector_throw]，只活在按下「开战」那一刻，不进存档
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
const GILDED_PERMILLE := 12
## 一掷千金每级多开放的一档
const TIERS: Array[int] = [10, 25, 50]
## 钱包流水的理由：服务一律 `service_*`，另外这些也算消费
const THROW_REASON := &"collector_throw"
const PAID_REASONS: Array[StringName] = [&"shop_refresh", &"collector_invest", &"detour", THROW_REASON]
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


## 累计消费 S
static func spent(run: RunState) -> int:
	var book: Dictionary = run.exhibit.get(LEDGER, {}) if run != null else {}
	return maxi(0, int(book.get("paid", 0))) + maxi(0, int(book.get("goods", 0)))
#endregion


#region 一次开战
## 【一掷千金】现在能选的档（百分点；不含「不投」）
static func tiers(run: RunState) -> Array[int]:
	return TIERS.slice(0, _rank(run, THROW)) as Array[int]


## 按此刻的余额与账本算这一场：{"balance", "spent", "armor", "physical", "stake"}。
## [param throw_pct] 没开放的档按不投算
static func snapshot(run: RunState, throw_pct: int = 0) -> Dictionary:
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
	@warning_ignore("integer_division")
	var stake := b * throw_pct / 100 if tiers(run).has(throw_pct) else 0
	return {"balance": b, "spent": s, "armor": armor, "physical": physical, "stake": stake}


## 开战前锁定：写进玩家的 [CombatantSpec]（都是零就不写）
static func compile(run: RunState, spec: CombatantSpec) -> void:
	if spec == null or not CollectorExhibit.is_collector(run):
		return
	var snap := snapshot(run, run.collector_throw)
	if int(snap["armor"]) + int(snap["physical"]) + int(snap["stake"]) > 0:
		CollectorBattle.of(spec).exhibit["wealth"] = {"armor": snap["armor"], "physical": snap["physical"], "stake": snap["stake"]}


## 真的开打了：按锁定的投入扣一次钱。付不出就不打这份真实伤害
static func pay(run: RunState, spec: CombatantSpec) -> void:
	if run == null:
		return
	run.collector_throw = 0
	var w: Dictionary = CollectorBattle.lit(spec).get("wealth", {}) if spec != null else {}
	var stake := int(w.get("stake", 0))
	if stake > 0 and not run.wallet.spend(stake, THROW_REASON):
		w["stake"] = 0
#endregion


#region 给人看的
## 战前屏「一掷千金」键上的字
static func throw_text(run: RunState, pct: int) -> String:
	if pct <= 0:
		return UiText.t("role.throw_none")
	return UiText.t("role.throw_pct") % [pct, int(snapshot(run, pct)["stake"])]


## 战前屏那两行：先是这一场花多少、剩多少，再是开场的护甲与伤害。一张相关的牌都没生效就是空串
static func summary(run: RunState, pct: int) -> String:
	if _rank(run, WEALTH) + _rank(run, GILDED) == 0:
		return ""
	var snap := snapshot(run, pct)
	var stake := int(snap["stake"])
	var out: Array[String] = []
	var hired := _hired(run)
	if stake + hired > 0:
		out.append(UiText.t("role.wealth_cost") % (stake + hired))
	out.append(UiText.t("role.wealth_left") % (int(snap["balance"]) - stake))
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
