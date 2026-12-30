## JOINT-04（docs/plans/2026-12-15-joint-rewards.md 第一节）：两种在店里用的联合服务，给 [JointModule] 用的规则。随行商人不算一家店。
##
## - 种苗集市：两件相同的普通作物换一件别的普通作物，只换苗圃现在种得了的，不会比交出去的两件加起来更值钱；
##   二档给两种挑，三档给三种，两件不同的也收。
## - 回程配货：问前面最近那家店有没有某种普通工料。单子和哪几样有货按那家店的种子定，有货就真的摆在那家店里；
##   二档能付一成定金锁一件，三档能问两种。
class_name JointMarket
extends RefCounted

const GIVE := 2     # 种苗集市收几件
const LISTED := 4     # 回程配货的单子上几种
const STOCKED := 3     # 其中几种有货
const DEPOSIT := 0.1
## 送到店里的那件带这个记号，值 = 还差多少钱
const ORDER_KEY := "joint_order"


static func shop(run: RunState) -> ShopSession:
	var s := run.events.current_shop if run != null and run.events != null else null
	return s if s != null and s.node != null and not s.private else null


static func _shuffled(ids: Array[StringName], key: String) -> Array[StringName]:
	Ids.sort(ids)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var out: Array[StringName] = []
	while not ids.is_empty():
		out.append(ids.pop_at(rng.randi_range(0, ids.size() - 1)))
	return out


static func _plain(def: ItemDef) -> bool:
	return def != null and def.rarity == 0 and not (def.is_bag or def.is_unique() or def.is_blessed() or def.is_commission() or def.is_ticket() or def.is_token() \
		or def.is_sealed() or def.is_signature() or def.is_keepsake()) and not def.has_tag(&"no_random_source")


#region 种苗集市
static func is_crop(def: ItemDef) -> bool:
	return _plain(def) and def.has_tag(Nursery.PLANTABLE)


## 背包里交得出去的普通作物
static func crops(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in run.board.items():
		if is_crop(inst.def) and JointAltar.is_free(run, inst):
			out.append(inst)
	return out


static func fits(tier: int, given: Array[ItemInstance]) -> bool:
	return given.size() == GIVE and (tier >= 3 or given[0].def.id == given[1].def.id)


## 交这两件能换的；店和种子定顺序，换着交也翻不出新的一批
static func swaps(run: RunState, tier: int, given: Array[ItemInstance]) -> Array[StringName]:
	var out: Array[StringName] = []
	if shop(run) == null or not fits(tier, given):
		return out
	var worth := ItemValue.unit_of(given[0]) + ItemValue.unit_of(given[1])     # 一捆只交一件
	var pool: Array[StringName] = []
	for id in run.items.ids():
		if is_crop(run.items.get_def(id)) and Nursery.why_not_seed(run.meta, run.items.get_def(id)) == "":
			pool.append(id)
	for id in _shuffled(pool, "%d:joint_seeds:%d" % [run.run_seed, shop(run).node.id]):
		if out.size() < tier and not given.any(func(i: ItemInstance) -> bool: return i.def.id == id) and ItemValue.of(run.items.get_def(id)) <= worth:
			out.append(id)
	return out


static func seeds_why(run: RunState, tier: int) -> String:
	if shop(run) == null:
		return UiText.t("joint.at_shop")
	var mine := crops(run)
	for i in mine.size():
		for k in range(i + 1, mine.size()):
			var two: Array[ItemInstance] = [mine[i], mine[k]]
			if not swaps(run, tier, two).is_empty():
				return ""
	return UiText.t("joint.need_crops" if tier < 3 else "joint.need_crops_any")


## 换：交两件，新的一件落在地上（跟别的直接给的东西一样，由界面弹窗说）。没成 = null
static func swap(run: RunState, tier: int, uids: Array[int], want: StringName) -> ItemInstance:
	var given: Array[ItemInstance] = []
	given.assign(crops(run).filter(func(i: ItemInstance) -> bool: return uids.has(i.uid)))
	if not swaps(run, tier, given).has(want):
		return null
	for inst: ItemInstance in given:
		preload("res://core/run/scavenger_bundle.gd").take_one(run.board, inst.uid)
	var fresh := ItemInstance.create(run.items.get_def(want), 0)
	run.storage.insert(fresh)
	run.refresh_encumbrance()
	return fresh
#endregion


#region 回程配货
static func is_goods(def: ItemDef) -> bool:
	return _plain(def) and def.has_tag(&"material") and not def.has_tag(&"ingredient") and not def.has_tag(Nursery.PLANTABLE)


## 前面最近的一家没去过的别的店（-1 = 没有）
static func next_shop(run: RunState) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"shop" and not n.is_visited() and id != run.travel.current_id and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
			best = id
	return best


## 能问哪几种；前 [constant STOCKED] 种有货的次序另抽，单子上看不出来
static func listed(run: RunState, at: int) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id in run.items.ids():
		if is_goods(run.items.get_def(id)):
			pool.append(id)
	return _shuffled(pool, "%d:joint_order:%d" % [run.run_seed, at]).slice(0, LISTED)


static func in_stock(run: RunState, at: int, id: StringName) -> bool:
	return _shuffled(listed(run, at), "%d:joint_stock:%d" % [run.run_seed, at]).slice(0, STOCKED).has(id)


static func price(run: RunState, id: StringName) -> int:
	return shop(run).price_of(run.items.get_def(id)) if shop(run) != null else 0


static func deposit(p: int) -> int:
	return ceili(p * DEPOSIT)


static func order_why(run: RunState) -> String:
	if shop(run) == null:
		return UiText.t("joint.at_shop")
	return UiText.t("joint.no_next_shop") if next_shop(run) < 0 else ""
#endregion
