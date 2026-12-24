## MERCHANT-03 行商的六张普通牌（docs/plans/2026-12-24-merchant-tamer-cards-2.md 第一节）。能反复选，信什么神都能出。
##
## 【压秤】开战时身上每 50 金，武器伤害 +1%，每级最多 +8%；【样品】这一趟头一次卖出的东西每种多得 4 金；
## 【急件】交货时行动钟还剩一半以上，多得 12 金；【贴身货】承运货挨着的道具急速 +10%；
## 【路上吃饱】手上有运输单时耐力回复 +2；【留一手】每家店第一次成交后多摆出 1 件稀有以上的货
class_name MerchantCommon
extends RefCounted

const WEIGH_COINS := 50
const WEIGH_MAX := 8
const SAMPLE_COINS := 4
const RUSH_COINS := 12
const HUG_HASTE := 10
const FED_REGEN := 2.4
const KEEP_RARITY := 2
## 这一趟卖过的东西（道具 id），记在 [member LevelModule.god_state]，改信也留着
const SOLD_KEY := "merchant_sold"
## 这张图上已经成交过的店
const DEALT_KEY := "merchant_dealt"
## 要有运输单才有用的牌
const HAUL_CARDS: Array[String] = ["rush", "hug", "fed"]

const TEXT := {
	"sample": {"zh": "样品：+%d 金", "en": "Samples: +%d coins"},
	"keep": {"zh": "留一手：多摆出 %d 件", "en": "Held Back: %d more on the shelf"},
	"now_weigh": {"zh": "按现在的钱，选了是 +%d%%。", "en": "With your coins now: +%d%% once taken."},
	"now_sample": {"zh": "本趟已卖过 %d 种。", "en": "Kinds sold this run: %d."},
	"now_hug": {"zh": "现在挨着承运货的道具：%d 件。", "en": "Items touching a consignment: %d."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key)


static func rank(run: RunState, key: String) -> int:
	return MerchantCards.rank(run, key)


#region 开战
## 【压秤】现在加几成（百分数）
static func weigh_pct(run: RunState) -> int:
	return rank(run, "weigh") * weigh_step(run)


## 按身上的钱，每一级给几成
static func weigh_step(run: RunState) -> int:
	if run.wallet == null:
		return 0
	@warning_ignore("integer_division")
	return mini(WEIGH_MAX, run.wallet.balance / WEIGH_COINS)


## 【贴身货】挨着承运货的道具；挨着两件也只算一次，承运货自己不算
static func hugged(run: RunState) -> Array[int]:
	var out: Array[int] = []
	if run == null or run.board == null:
		return out
	for cargo: ItemInstance in run.board.items():
		if not cargo.def.has_tag(MerchantRoute.CARGO_TAG):
			continue
		for uid in RuleBreakers.touching(run.board, cargo):
			if not out.has(uid) and not run.board.get_item(uid).def.has_tag(MerchantRoute.CARGO_TAG):
				out.append(uid)
	return out


static func compile(run: RunState, spec: CombatantSpec) -> void:
	var pct := weigh_pct(run)
	if pct > 0:
		var arms := {}
		for item in spec.items:
			if item.tags.has(&"weapon"):
				arms[item.source_uid] = pct
		if not arms.is_empty():     # 空清单 = 全都给，不能放
			spec.amps.append(DamageAmp.for_items(&"card_merchant_weigh", arms))
	var hug := rank(run, "hug")
	if hug > 0:
		for uid in hugged(run):
			var item := spec.item_of(uid)
			if item != null:
				item.stats.ensure(BattleStats.HASTE).add_percent(HUG_HASTE * hug)
	var fed := rank(run, "fed")
	if fed > 0 and not MerchantRoute.open_orders(run).is_empty():
		spec.baseline.ensure(BattleStats.REGEN_STAMINA).base += StatMath.from_float(FED_REGEN * fed)
#endregion


#region 交货
## 【急件】现在交货能多得多少。行动钟刚好剩一半也算；这张图不计时就一直算
static func rush_pay(run: RunState) -> int:
	var clock := CountdownModule.of(run)
	var early := clock == null or not clock.has_countdown() or clock.left() * 2 >= clock.limit()
	return RUSH_COINS * rank(run, "rush") if early else 0
#endregion


#region 店里
static func sold_kinds(run: RunState) -> Array:
	var lv := LevelModule.of(run)
	return lv.god_state.get(SOLD_KEY, []) if lv != null else []


## 行商走进地图上的一家店：成交时记账。没拿牌也记，拿牌以前卖过的不算新
static func on_shop(run: RunState, node: MapNode, session: ShopSession) -> void:
	if not MerchantRoute.is_merchant(run) or run.map == null or node == null or session == null or session.private \
			or run.map.get_node(node.id) != node or NodeEvents.effective_type(node) != &"shop":
		return
	session.dealt.connect(_on_dealt.bind(run, node, weakref(session), {}))


## [param paid]：这次进店给过样品钱的 uid → 金；当场反悔买回来的要退
static func _on_dealt(got: Array, gave: Array, _paid: int, _change: int, run: RunState, node: MapNode, at: WeakRef, paid: Dictionary) -> void:
	_sample(run, at.get_ref(), got, gave, paid)
	_keep(run, node, at.get_ref())


static func _sample(run: RunState, session: ShopSession, got: Array, gave: Array, paid: Dictionary) -> void:
	var lv := LevelModule.of(run)
	if lv == null:
		return
	var sold: Array = sold_kinds(run).duplicate()
	for inst: ItemInstance in got:
		if paid.has(inst.uid):
			run.wallet.spend(mini(int(paid[inst.uid]), run.wallet.balance), &"merchant_sample")
			paid.erase(inst.uid)
			sold.erase(String(inst.def.id))
	var coins := 0
	for inst: ItemInstance in gave:
		var id := String(inst.def.id)
		if inst.def.is_bullion() or sold.has(id):
			continue
		sold.append(id)
		paid[inst.uid] = SAMPLE_COINS * rank(run, "sample")
		coins += int(paid[inst.uid])
	if sold != sold_kinds(run):
		lv.god_state[SOLD_KEY] = sold
	if coins > 0:
		run.wallet.earn(coins, &"merchant_sample")
		session.notes.append(tx("sample") % coins)


static func _keep(run: RunState, node: MapNode, session: ShopSession) -> void:
	var seen: Array = run.map.layout_meta.get(DEALT_KEY, [])
	if seen.has(node.id):
		return
	run.map.layout_meta[DEALT_KEY] = seen + [node.id]
	var n := session.add_goods(rank(run, "keep"), KEEP_RARITY, "%d:merchant_keep:%d" % [run.run_seed, node.id])
	if n > 0:
		session.notes.append(tx("keep") % n)
#endregion


## 选牌页：这张牌现在的收益（空 = 不写）
static func now_text(run: RunState, card_id: StringName) -> String:
	match String(card_id):
		"card_merchant_weigh":
			return tx("now_weigh") % (weigh_step(run) * (rank(run, "weigh") + 1))
		"card_merchant_sample":
			return tx("now_sample") % sold_kinds(run).size()
		"card_merchant_hug":
			return tx("now_hug") % hugged(run).size()
	return ""
