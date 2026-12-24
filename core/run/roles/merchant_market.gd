## TRADE-01 行商的各店行情（docs/collaboration/推进/发布/2026-12-23-内容第十九批.md#trade-01）。只有行商有，别的角色的店一切照旧。
##
## - 每家店定好两类想要的货（按这一局的种子，进图时就定死）；走到相邻的点就看得见，看过就一直记着。
## - 卖这两类：这家店头一件按标价 140% 收，第二件 120%，第三件起照平常价；一摞按件数算，桌上有几件时标价高的先占名额。
## - 在这家店买过的东西，这家店不算；卖给店里又买回来的，这张图哪家都不再算（同一件来回倒不赚第二次）。
##   当场反悔、照原价买回来的不算买，名额也还给你。
## 账放在运输单账本里（`map.layout_meta["merchant_route"]["market"]`），随地图存读；老存档没有这一段，用到时补上
class_name MerchantMarket
extends RefCounted

const KEY := "market"
const PCT: Array[int] = [140, 120]
const WANTS := 2
## 会被想要的货：店里常进常出的几类。金银、贵重品按面值收，不在里面
const KINDS: Array[StringName] = [&"weapon", &"shield", &"armor", &"trinket", &"remedy", &"food", &"ammo", &"component", &"crystal", &"material"]

const TEXT := {
	"wants": {"zh": "想要：%s", "en": "Wants: %s"},
	"join": {"zh": "、", "en": ", "},
	"rates": {"zh": "头一件按标价 %d%% 收，第二件 %d%%，之后照平常价。在这家店买过的不算。", "en": "Pays %d%% of list price for the first one and %d%% for the second, then the usual price. Goods it sold you don't count."},
	"filled": {"zh": "想要的货收够了", "en": "Has all it wanted"},
}

var _run: RunState = null
var _id := -1
var _shop: ShopSession = null
## 这次进店按行情收走的件数 uid → 件数（当场反悔时还名额）；离店就没了
var _sold: Dictionary = {}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key)


#region 账
static func applies(run: RunState) -> bool:
	return MerchantRoute.is_merchant(run) and not MerchantRoute.state(run).is_empty()


static func _is_shop(run: RunState, id: int) -> bool:
	return run.map.has_node(id) and NodeEvents.effective_type(run.map.get_node(id)) == &"shop" and OddShop.of(run.map.get_node(id)) != OddShop.WEIGH     # SHOP-KIND-01：论斤的只看重量


## 这家店的一行账 {"wants": [类, 类], "used": 已按行情收了几件, "bought": [在这儿买过的 id], "seen": 看见过}；第一次问时开出来
static func shop_of(run: RunState, id: int) -> Dictionary:
	var market: Dictionary = MerchantRoute.state(run).get_or_add(KEY, {"shops": {}, "stale": []})
	var shops: Dictionary = market["shops"]
	if not shops.has(str(id)):
		shops[str(id)] = {"wants": roll_wants(run.run_seed, id), "used": 0, "bought": [], "seen": false}
	return shops[str(id)]


## 这家店想要哪两类
static func roll_wants(run_seed: int, id: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:merchant_market:%d" % [run_seed, id])
	var pool := KINDS.duplicate()
	var out := []
	for _i in WANTS:
		out.append(String(pool.pop_at(rng.randi_range(0, pool.size() - 1))))
	return out


static func _stale(run: RunState) -> Array:
	return (MerchantRoute.state(run).get(KEY, {}) as Dictionary).get("stale", [])


static func left(run: RunState, id: int) -> int:
	return maxi(0, PCT.size() - int(shop_of(run, id)["used"]))


## 走到 [param at]：脚下和相邻的店都看清了想要什么
static func look(run: RunState, at: int) -> void:
	if not applies(run):
		return
	for id in [at] + Array(run.map.neighbors(at)):
		if _is_shop(run, int(id)):
			shop_of(run, int(id))["seen"] = true


## 看见过的店 → 那一行字（地图上的标记、悬停说明）
static func labels(run: RunState) -> Dictionary:
	var out := {}
	if applies(run):
		for id in (MerchantRoute.state(run).get(KEY, {}) as Dictionary).get("shops", {}):
			if bool(shop_of(run, int(id))["seen"]) and _is_shop(run, int(id)):
				out[int(id)] = line(run, int(id))
	return out


static func line(run: RunState, id: int) -> String:
	if left(run, id) <= 0:
		return tx("filled")
	var names: Array = shop_of(run, id)["wants"].map(func(k: String) -> String: return TagRegistry.name_of(StringName(k)))
	return tx("wants") % tx("join").join(PackedStringArray(names))
#endregion


#region 店里
## 行商走进一家店（[signal NodeEvents.shop_opened]）：给这次买卖接上行情。别的角色、随身的店、不在地图上的店不接
static func attach(run: RunState, node: MapNode, session: ShopSession) -> void:
	if not applies(run) or node == null or session == null or session.private or run.map.get_node(node.id) != node or not _is_shop(run, node.id):
		return
	var m := MerchantMarket.new()
	m._run = run
	m._id = node.id
	m._shop = session
	session.market = m
	shop_of(run, node.id)["seen"] = true


func text() -> String:
	return line(_run, _id)


func tip() -> String:
	return tx("rates") % PCT


## 这件算不算这家店想要的货
func wanted(inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or inst.def.is_bag or ShopSession.SCRAP_TO_INTACT.has(String(inst.def.id)):
		return false
	var row := shop_of(_run, _id)
	var id := String(inst.def.id)
	return not row["bought"].has(id) and not _stale(_run).has(id) \
		and row["wants"].any(func(k: String) -> bool: return inst.def.has_tag(StringName(k)))


## 这件的标价（一件；讨价不算在内，碎了的打一次折）
func _list(inst: ItemInstance) -> int:
	var p := ShopSession.price_of_value(inst.def, ItemValue.unit_of(inst), _shop.rules)
	return maxi(1, roundi(p * inst.def.wear.broken_value_ratio)) if ItemValue.damaged(inst) else p


## 桌上这些东西各收多少：uid → 价。[param used] 给了就写进各占几个名额
func quote(goods: Array, used: Dictionary = {}) -> Dictionary:
	var out := {}
	var hot: Array = []
	for g in goods:
		var inst := g as ItemInstance
		out[inst.uid] = _shop.sell_price_of(inst.def, inst)
		if wanted(inst):
			hot.append(inst)
	hot.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var pa := _list(a)
		var pb := _list(b)
		return pa > pb or (pa == pb and a.uid < b.uid))
	var at := int(shop_of(_run, _id)["used"])
	for inst: ItemInstance in hot:
		var n := inst.stack_count()
		var k := mini(n, PCT.size() - at)
		if k <= 0:
			break
		var plain := int(out[inst.uid])
		var sum := floori(plain * (n - k) / float(n))
		for i in k:
			sum += roundi(_list(inst) * PCT[at + i] / 100.0)
		out[inst.uid] = maxi(plain, sum)
		used[inst.uid] = k
		at += k
	return out


## 成交前叫：[param got] 你拿到的，[param gave] 你给出去的
func settle(got: Array, gave: Array) -> void:
	var row := shop_of(_run, _id)
	var used := {}
	quote(gave, used)
	for g in got:
		var inst := g as ItemInstance
		var id := String(inst.def.id)
		if _shop.resale.has(inst.uid):     # 当场反悔：照原价买回来，名额还你
			row["used"] = maxi(0, int(row["used"]) - int(_sold.get(inst.uid, 0)))
			_sold.erase(inst.uid)
			continue
		if not row["bought"].has(id):
			row["bought"].append(id)
		if inst.state.has(ShopSession.SOLD_IN_KEY) and not _stale(_run).has(id):
			_stale(_run).append(id)
	for uid in used:
		row["used"] = int(row["used"]) + int(used[uid])
		_sold[uid] = int(used[uid])
#endregion
