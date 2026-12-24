## MERCHANT-02 行商的八张无信者牌（docs/plans/2026-12-23-merchant-cards.md）。全走质变位，每张一次；信神时全部停用，
## 已经接下的运输单照单子上记的走，改回无信者就恢复。
##
## 【议价】每交一单，商店买东西便宜 4%，最多 16%（[method price_mult]）；【走单】每单报酬比上一单多 10 金；
## 【分运】承运货不计重，开战时每件给 12 点护甲；【熟客】第一次走进一家商店得 8 金、5 经验；
## 【免单条款】每张图第一次绕行或打发猎手不花代价；【挑终点】开单时从近、远两处挑一处，远的多 15 金；
## 【拆包】承运货拆成两个单格包，两个都送到才算；【两头跑】同时接两单。后四张的单子规则在 [MerchantRoute]
class_name MerchantCards
extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")
const HAGGLE_PCT := 4
const HAGGLE_MAX := 16
const RAMP := 10
const PORTER_ARMOR := 12
const REGULAR_COINS := 8
const REGULAR_XP := 5.0
const FAR_PAY := 15
## 远的收货点最多比近的多走几步
const FAR_GAP := 4
const FREE_KEY := "merchant_free_used"
const SHOPS_KEY := "merchant_shops"
## 只对以后开的单子有用的牌：单子开完了、这一章没有运输单就不出
const ORDER_CARDS: Array[String] = ["ramp", "choice", "split", "double"]
## 要有运输单才有用的牌
const HAUL_CARDS: Array[String] = ["haggle", "porter"]

const TEXT := {
	"regular": {"zh": "熟客：+%d 金", "en": "Known Customer: +%d coins"},
	"now_haggle": {"zh": "本趟已交 %d 单，现在便宜 %d%%。", "en": "Orders delivered: %d, now %d%% off."},
	"now_ramp": {"zh": "下一单报酬 %d 金。", "en": "The next order pays %d coins."},
	"now_porter": {"zh": "背包里的承运货：%d 件。", "en": "Consignments in your pack: %d."},
	"now_left": {"zh": "本图还能开 %d 单。", "en": "Orders left on this map: %d."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key)


## 牌在这一局的层数（信神时为 0）
static func rank(run: RunState, key: String) -> int:
	return RoleRules.rank(run, key) if MerchantRoute.is_merchant(run) else 0


## 这张牌在现在这一局还有没有用（没用的不进选牌）
static func useful(run: RunState, card_id: StringName) -> bool:
	var key := String(card_id).trim_prefix("card_merchant_")
	var hauls := HAUL_CARDS.has(key) or MerchantCommon.HAUL_CARDS.has(key)
	if not ORDER_CARDS.has(key) and not hauls:
		return true
	if MerchantRoute.tier(run).is_empty():
		return false
	var opened: Array = MerchantRoute.state(run).get("orders", [])
	if opened.size() < MerchantRoute.MAX_ORDERS:
		return true
	return hauls and not MerchantRoute.open_orders(run).is_empty()


#region 花钱
static func haggle_pct(run: RunState) -> int:
	return mini(HAGGLE_MAX, HAGGLE_PCT * MerchantRoute.done_count(run))


## 【议价】：商店买价倍数（卖价不变）
static func price_mult(run: RunState) -> float:
	return 1.0 - haggle_pct(run) / 100.0 if rank(run, "haggle") > 0 else 1.0


## 商店开门（[signal NodeEvents.shop_opened]）：【熟客】第一次走进这家店得钱和经验。没拿牌时也记着去过哪几家
static func on_shop(run: RunState, node: MapNode, session: ShopSession) -> void:
	if not MerchantRoute.is_merchant(run) or run.map == null or node == null or session == null or session.private \
			or run.map.get_node(node.id) != node or NodeEvents.effective_type(node) != &"shop":
		return
	var seen: Dictionary = run.map.layout_meta.get(SHOPS_KEY, {})
	if seen.has(str(node.id)):
		return
	var paid := rank(run, "regular") > 0
	seen[str(node.id)] = paid
	run.map.layout_meta[SHOPS_KEY] = seen
	if not paid:
		return
	run.wallet.earn(REGULAR_COINS, &"merchant_regular")
	var lv := LevelModule.of(run)
	if lv != null:
		lv.gain(REGULAR_XP, &"merchant_regular", str(node.id))


## 【熟客】在这家店付过没有（界面比前后两次）
static func regular_paid(run: RunState) -> int:
	return (run.map.layout_meta.get(SHOPS_KEY, {}) as Dictionary).values().count(true) if run != null and run.map != null else 0
#endregion


#region 免单
static func free_ready(run: RunState) -> bool:
	return rank(run, "waiver") > 0 and run.map != null and not bool(run.map.layout_meta.get(FREE_KEY, false))


static func use_free(run: RunState) -> void:
	run.map.layout_meta[FREE_KEY] = true
#endregion


#region 分运
static func weight_rule(run: RunState) -> Dictionary:
	if rank(run, "porter") <= 0:
		return {}
	return {"tags": [MerchantRoute.CARGO_TAG], "percent": -100, "multiply": true}


## 背包里的承运货有几件（拆开的包各算一件）
static func carried(run: RunState) -> int:
	if run == null or run.board == null:
		return 0
	return run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.has_tag(MerchantRoute.CARGO_TAG)).size()


## 开战前：每件承运货一份护甲
static func compile(run: RunState, spec: CombatantSpec) -> void:
	if rank(run, "porter") > 0:
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += PORTER_ARMOR * carried(run) * StatMath.ONE
#endregion


## 选牌页：这张牌现在的收益（空 = 不写）
static func now_text(run: RunState, card_id: StringName) -> String:
	if run == null or run.map == null:
		return ""
	var orders: Array = MerchantRoute.state(run).get("orders", [])
	match String(card_id):
		"card_merchant_haggle":
			return tx("now_haggle") % [MerchantRoute.done_count(run), haggle_pct(run)]
		"card_merchant_ramp":
			var pay := int(MerchantRoute.tier(run).get("pay", MerchantRoute.LOW.pay))
			var last := int((orders[-1] as Dictionary).get("pay", pay)) if not orders.is_empty() else pay - RAMP
			return tx("now_ramp") % (last + RAMP)
		"card_merchant_porter":
			return tx("now_porter") % carried(run)
		"card_merchant_choice", "card_merchant_split", "card_merchant_double":
			return tx("now_left") % maxi(0, MerchantRoute.MAX_ORDERS - orders.size())
	return MerchantCommon.now_text(run, card_id)
