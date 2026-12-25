## JOINT-05（docs/plans/2026-12-15-joint-rewards.md 第一节）：拿一件换一件的两种联合服务，给 [JointModule] 用的规则。
##
## - 晶货鉴样：在店里拿自己的一枚基础晶石换货架上另一种元素的，补差价，不找零；二档能看另一家见过的店要补多少；
##   三档店里没有时可以订一枚，加收目标原价的两成（向上取整），当场拿到。
## - 腺体分离：在休息点把本局得到的一件腺体换成同档的另一种，一档一种、二档两种可挑；三档可以改为留着原件，标出一处可能有另一种的战斗点。
##
## 换来的那件待在原件的位置，不占新格子
class_name JointTrade
extends RefCounted

const GLANDS: Array[StringName] = [&"fire_gland", &"frost_gland", &"viper_gland"]
const ORDER_PCT := 20


#region 晶货鉴样
static func shop_of(run: RunState) -> ShopSession:
	var shop := run.events.current_shop if run != null and run.events != null else null
	return shop if shop != null and shop.active and shop.node != null and not shop.private else null


## 拿 [param mine] 换挂价 [param tag]、本身值 [param worth] 的一枚要补多少。
## 店里价、转手卖的价、带回去的价，哪样差得多就按哪样补：换来换去不赚钱
static func gap(shop: ShopSession, mine: ItemInstance, tag: int, worth: int, resale: int) -> int:
	return maxi(0, maxi(tag - shop.goods_price(mine), maxi(worth - ItemValue.of_instance(mine), resale - shop.sell_price_of(mine.def, mine))))


## 货架上能换的基础晶石，一种元素只留最便宜的一枚：{道具 id: ItemInstance}
static func on_shelf(shop: ShopSession) -> Dictionary:
	var out := {}
	for inst: ItemInstance in shop.board.items():
		if JointAltar.CRYSTALS.has(inst.def.id) and shop.is_merchants(inst.uid) and not inst.is_broken() \
				and (not out.has(inst.def.id) or shop.tag_price(inst) < shop.tag_price(out[inst.def.id])):
			out[inst.def.id] = inst
	return out


## 这家店的报价，记下来给下一家比：{道具 id: [挂价, 本身值多少, 卖价]}
static func quotes(shop: ShopSession) -> Dictionary:
	var out := {}
	var shelf := on_shelf(shop)
	for id: StringName in shelf:
		out[String(id)] = [shop.tag_price(shelf[id]), ItemValue.of_instance(shelf[id]), shop.sell_price_of(shelf[id].def, shelf[id])]
	return out


## 在这家店拿 [param mine] 能换的：[{"id", "uid": 货架上那枚（0 = 要订）, "pay": 一共付多少, "extra": 里头的加价}]
static func offers(run: RunState, mine: ItemInstance, tier: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var shop := shop_of(run)
	if shop == null or mine == null:
		return out
	var shelf := on_shelf(shop)
	for id: StringName in JointAltar.CRYSTALS:
		var def := run.items.get_def(id)
		if id == mine.def.id or def == null or def.rarity != mine.def.rarity:
			continue
		if shelf.has(id):
			var inst: ItemInstance = shelf[id]
			out.append({"id": id, "uid": inst.uid, "pay": gap(shop, mine, shop.tag_price(inst), ItemValue.of_instance(inst), shop.sell_price_of(def, inst)), "extra": 0})
		elif tier >= 3 and run.items.ids().has(id):
			var extra := ceili(ShopSession.price_for(def, shop.rules) * ORDER_PCT / 100.0)
			out.append({"id": id, "uid": 0, "pay": gap(shop, mine, shop.price_of(def), ItemValue.of(def), shop.sell_price_of(def)) + extra, "extra": extra})
	return out


## 另一家的报价 [param seen]（[method quotes]）按 [param mine] 算成要补多少：{道具 id: 补多少}
static func compare(run: RunState, mine: ItemInstance, seen: Dictionary) -> Dictionary:
	var out := {}
	var shop := shop_of(run)
	for id: String in seen:
		if shop != null and mine != null and id != String(mine.def.id):
			out[StringName(id)] = gap(shop, mine, int(seen[id][0]), int(seen[id][1]), int(seen[id][2]))
	return out


static func assay_why(run: RunState, tier: int) -> String:
	var shop := shop_of(run)
	if shop == null:
		return UiText.t("joint.at_shop")
	if not shop.table_empty():
		return UiText.t("shop.refresh_table")
	var mine := JointAltar.crystals(run)
	if mine.is_empty():
		return UiText.t("joint.need_crystal")
	return "" if mine.any(func(c: ItemInstance) -> bool: return not offers(run, c, tier).is_empty()) else UiText.t("joint.no_stock")


## [param mine] 换成 [param want] 放不进背包的原因（空 = 放得下）：先原位，再另找空处
static func fit_why(run: RunState, mine: ItemInstance, want: StringName) -> String:
	var got := ItemInstance.create_preview(run.items.get_def(want), 0, 1)
	var trial := run.board.layout_copy()
	var ok := BoardStack.land(trial, BoardStack.lift(trial, trial.get_item(mine.uid)), got)
	if ok:
		return ""
	var why := run.board.vow.refusal(run.board, got) if run.board.vow != null else ""
	return why if why != "" else UiText.t("stack.why_spot")


## 换。返回说给玩家的一句，空 = 没成
static func assay(run: RunState, tier: int, crystal_uid: int, want: StringName) -> String:
	var mine := run.board.get_item(crystal_uid)
	if assay_why(run, tier) != "" or not JointAltar.crystals(run).has(mine):
		return ""
	for row in offers(run, mine, tier):
		if row["id"] != want or not run.wallet.can_afford(int(row["pay"])) or fit_why(run, mine, want) != "":
			continue
		if int(row["pay"]) > 0 and not run.wallet.spend(int(row["pay"]), &"shop"):
			return ""
		run.board.begin_batch()
		var home := BoardStack.lift(run.board, mine)
		var got := shop_of(run).barter(int(row["uid"]), mine, int(row["pay"]))
		if got == null:
			got = ItemInstance.create(run.items.get_def(want))
		if mine.has_basis() or int(row["pay"]) > 0:
			got.set_basis(mini(ItemValue.of_instance(got), mine.basis() + int(row["pay"])))     # 319：带进来的本金和补的钱不算战利分
		BoardStack.land(run.board, home, got)     # 放不放得下，收钱之前问过了（[method fit_why]）
		run.board.end_batch()
		run.record_source(got, "shop")
		run.refresh_encumbrance()
		return UiText.t("joint.swapped") % [Names.of(mine.def), Names.of(got.def)]
	return ""
#endregion


#region 腺体分离
## 背包里本局得到的腺体
static func glands(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in run.board.items():
		if GLANDS.has(inst.def.id) and JointAltar.is_free(run, inst) \
				and KitModule.SEAL_FROM.has(String((run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))):
			out.append(inst)
	return out


## 同档、已开放、不比它贵的另外几种，次序按这一局的种子定死：换个休息点、读档再看都一样
static func others(run: RunState, gland: ItemInstance) -> Array[StringName]:
	var open := run.items.ids()
	var pool: Array[StringName] = GLANDS.filter(func(id: StringName) -> bool:
		var def := run.items.get_def(id)
		return id != gland.def.id and open.has(id) and def.rarity == gland.def.rarity and ItemValue.of(def) <= ItemValue.of_instance(gland))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:gland_split:%s" % [run.run_seed, gland.def.id])
	var out: Array[StringName] = []
	while not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


## 能换成哪几种
static func splits(run: RunState, gland: ItemInstance, tier: int) -> Array[StringName]:
	return others(run, gland).slice(0, 1 if tier < 2 else 2)


## 最近一个还没去过、野兽身上可能有 [param want] 的普通战斗点（-1 = 没有）
static func lair(run: RunState, want: StringName) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id: int in dist:
		var n := run.map.get_node(id)
		if n.type != &"battle" or n.is_visited() or id == run.travel.current_id:
			continue
		var foe := run.enemies.enemy(StringName(String(n.content.get("enemy", ""))))
		if foe == null or foe.species != &"beast" or not foe.signature.has(want):
			continue
		if best < 0 or int(dist[id]) < int(dist[best]) or (dist[id] == dist[best] and id < best):
			best = id
	return best


static func split_why(run: RunState, tier: int) -> String:
	if glands(run).is_empty():
		return UiText.t("joint.need_gland")
	return "" if glands(run).any(func(g: ItemInstance) -> bool: return not splits(run, g, tier).is_empty()) else UiText.t("joint.no_split")


## 换成 [param want]，待在原位
static func split(run: RunState, tier: int, uid: int, want: StringName) -> String:
	var gland := run.board.get_item(uid)
	if not glands(run).has(gland) or not splits(run, gland, tier).has(want):
		return ""
	var fresh := ItemInstance.create(run.items.get_def(want))
	run.board.begin_batch()
	var home := BoardStack.lift(run.board, gland)
	var ok := BoardStack.land(run.board, home, fresh)
	if not ok:
		BoardStack.undo_lift(run.board, home)
	run.board.end_batch()
	if not ok:
		return ""
	run.record_source(fresh, String((run.item_sources[str(uid)] as Dictionary)["source"]))     # 还算本局得来的
	run.refresh_encumbrance()
	return UiText.t("joint.swapped") % [Names.of(gland.def), Names.of(fresh.def)]
#endregion
