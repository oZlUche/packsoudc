## ENVOY-01 沿途报价（边境使团 50 声望）：一局里头一家店，可以打听一次最近的另一家没去过的店在卖哪一类货；离开头一家就问不了。
## 各店收价一样，没有别家的价好比，所以报的是现货。只说一类，不说是哪件、不留货。进度跟存档走（`modules.route_quote`）
class_name RouteQuoteModule
extends RunModule

const ID := &"route_quote"
const DONE := -2     # LINK-01：第一张图已经进过头一家店

## 问过了（地图上要标出来）
signal updated()

## 头一家店（-1 = 还没进过店）
var first := -1
## 问到的：那家店、哪一类（[member GridTidy.KIND_ORDER] 的第几组）；-1 = 没问
var node := -1
var kind := -1


static func of(run: RunState) -> RouteQuoteModule:
	return run.module(ID) as RouteQuoteModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if run.events != null and not run.events.shop_opened.is_connected(_on_shop_opened):
		run.events.shop_opened.connect(_on_shop_opened)


func _on_shop_opened(at: MapNode, session: ShopSession) -> void:
	if first == -1 and not paused and at != null and session != null and not session.private:
		first = at.id


## 现在能不能问：开着的正是头一家店，还没问过，前面还有别的店
func can_ask() -> bool:
	var shop := _run.events.current_shop if _run != null and _run.events != null else null
	return not paused and node == -1 and shop != null and shop.node != null and not shop.private and shop.node.id == first and next_shop() != null


## 最近的一家还没去过的别的店
func next_shop() -> MapNode:
	var best: MapNode = null
	var dist := MapNavigator.distance_map(_run.map, _run.travel.current_id) if _run != null and _run.travel != null else {}
	for id_: int in dist:
		var n := _run.map.get_node(id_)
		if n.type != &"shop" or n.is_visited() or id_ == first:
			continue
		if best == null or int(dist[id_]) < int(dist[best.id]) or (int(dist[id_]) == int(dist[best.id]) and id_ < best.id):
			best = n
	return best


## 问一次。返回说给玩家的一句；问不了 = 空
func ask() -> String:
	if not can_ask():
		return ""
	var shop := next_shop()
	node = shop.id
	kind = stock_kind(shop)
	updated.emit()
	return UiText.t("quote.said") % [int(MapNavigator.distance_map(_run.map, _run.travel.current_id)[node]), kind_name(kind)]


## 那家店摆得最多的一类：照它开门时的办法在一份副本上备一遍货，不动真的那家、不占道具编号
func stock_kind(shop: MapNode) -> int:
	var ev := _run.events
	var uid := ItemInstance._next_uid
	var ctx := ev.hooks.run_context()
	var copy := MapNode.from_dict(shop.to_dict())
	var session := ShopSession.new(copy, ev.economy, ev.items, Wallet.new(0), ev.depth_at(shop), ctx.shop_price_mult, ev.bag_pool, ctx.scrap_stall, Callable(), Sides.FORD_STOCK if Sides.helped(_run, Sides.STONE, &"envoy") else 0, ev.smoke_shop, ctx.shop_remedy)
	var count := {}
	var goods := session.board.items()
	for offer in session.offers:     # SHOP-KIND-01
		goods.append_array((offer["board"] as GridInventory).items())
	for inst: ItemInstance in goods:
		var k := GridTidy.kind_of(inst.def)
		count[k] = int(count.get(k, 0)) + 1
	ItemInstance._next_uid = uid
	var best := -1
	for k: int in count:
		if best < 0 or int(count[k]) > int(count[best]) or (int(count[k]) == int(count[best]) and k < best):
			best = k
	return best


static func kind_name(k: int) -> String:
	return UiText.t("quote.kind_%d" % k) if k >= 0 else UiText.t("quote.kind_none")


## 地图上那家店下面写的字
func marks() -> Dictionary:
	return {node: kind_name(kind)} if node >= 0 and not paused and not _run.map.get_node(node).is_visited() else {}


func to_dict() -> Dictionary:
	return {"first": first, "node": node, "kind": kind}


func restore(d: Dictionary) -> void:
	first = int(d.get("first", -1))
	node = int(d.get("node", -1))
	kind = int(d.get("kind", -1))


func dispose() -> void:
	if _run != null and _run.events != null and _run.events.shop_opened.is_connected(_on_shop_opened):
		_run.events.shop_opened.disconnect(_on_shop_opened)
	super()
