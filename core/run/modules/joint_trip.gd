## NOTE-03：猎盟、使团的联合委托在局里怎么算（[constant JointNotes.ROWS] 的 `parts`，[method CommissionModule.on_trip] 问）：
## - `ask` = 带着同一枚元素晶石打开过几家店；`bought` = 在店里买过一件普通工料；`hauled` = 带着它打开了另一家店；
## - `sold` = 卖过一件这一局得到的、能种的食材；`other` = 撤离时带出和卖掉的不一样的一种；
## - `around` = 走过同一头野兽旁边几处种类不同的地点；`edge` = 带着能种的食材走过野兽旁边几处地点；
## - `sample` = 带着试阵台上赢过的那一款，走到一处战斗点；`any` = 其中一样就行。
##
## 买卖读 [member RunState.trades]，走过哪读 [member MapTravel.arrivals]；另外只记两样（没有就不存）：
## 每枚晶石问过哪几家（[member asked]）、带着食材走过哪几处（[member edges]）
class_name JointTrip
extends RefCounted

const COMMON := {"tags": ["material"], "not_tags": ["ingredient"], "rarity_max": 0}
## 身上带进来的、店里买的都不算这一局得到的
const NOT_FOUND: Array[String] = ["departure", "warehouse", "shop", "trial"]

## 晶石 uid（字符串）→ [店的点号]
var asked: Dictionary = {}
## [点号]
var edges: Array[int] = []


#region 记
func on_shop(run: RunState, node: MapNode) -> void:
	for inst: ItemInstance in run.board.items():
		if JointNotes.CRYSTALS.has(String(inst.def.id)):
			var shops: Array = asked.get_or_add(str(inst.uid), [])
			if not shops.has(node.id):
				shops.append(node.id)


func on_visit(run: RunState, node: MapNode) -> void:
	if not edges.has(node.id) and not beasts_beside(run, node.id).is_empty() and run.board != null \
			and run.board.items().any(func(i: ItemInstance) -> bool: return is_crop(i.def)):
		edges.append(node.id)
#endregion


#region 问
## [param shop] = 正开着的店，[param here] = 刚走到的点，[param carried] = 撤离带出的；不是那一刻就是空
func done(run: RunState, part: Dictionary, params: Dictionary, shop: MapNode, here: MapNode, carried: Array) -> bool:
	if part.has("any"):
		return (part["any"] as Array).any(func(p: Dictionary) -> bool: return done(run, p, params, shop, here, carried))
	if part.has("carry"):
		return carried.any(func(it: ItemInstance) -> bool: return it != null and CommissionModule.carry_match(part["carry"], it.def))
	if part.has("ask"):
		return asked.values().any(func(shops: Array) -> bool: return shops.size() >= int(part["ask"]))
	if part.has("edge"):
		return edges.size() >= int(part["edge"])
	if part.has("around"):
		return around(run) >= int(part["around"])
	if part.has("bought"):
		return not _bought(run).is_empty()
	if part.has("hauled"):
		var from := _bought(run)
		return shop != null and from.keys().any(func(uid: int) -> bool: return from[uid] != shop.id and run.board.has_item(uid))
	if part.has("sold"):
		return not _sold(run).is_empty()
	if part.has("other"):
		var sold := _sold(run)
		return carried.any(func(it: ItemInstance) -> bool: return it != null and is_crop(it.def) and sold.keys().any(func(id: String) -> bool: return id != String(it.def.id)))
	if part.has("sample"):
		var tried: Array = params.get("tried", [])
		return here != null and String(NodeEvents.effective_type(here)) == "battle" \
			and run.board.items().any(func(i: ItemInstance) -> bool: return not i.is_issued() and tried.has(String(i.def.id)))
	return false


## 这张图上做不了这一样
static func lacking(run: RunState, part: Dictionary) -> bool:
	if part.has("any"):
		return (part["any"] as Array).all(func(p: Dictionary) -> bool: return lacking(run, p) or p.has("carry"))
	if part.has("ask") or part.has("bought") or part.has("hauled") or part.has("sold"):
		var need := 1 if part.has("sold") else 2
		return run.map.node_ids().filter(func(id: int) -> bool: return NodeEvents.effective_type(run.map.get_node(id)) == &"shop").size() < need
	if part.has("edge") or part.has("around"):
		return not run.map.node_ids().any(func(id: int) -> bool: return is_beast(run, id))
	if part.has("from"):
		return not run.map.node_ids().any(func(id: int) -> bool: return (part["from"] as Array).has(String(run.map.get_node(id).content.get("enemy", ""))))
	return false


## 同一头野兽旁边，走过的地点最多有几种
static func around(run: RunState) -> int:
	var best := 0
	for id: int in run.map.node_ids():
		if not is_beast(run, id):
			continue
		var kinds := {}
		for at: int in run.travel.arrivals:
			if at != id and _linked(run.map, at, id):
				kinds[NodeEvents.effective_type(run.map.get_node(at))] = true
		best = maxi(best, kinds.size())
	return best


## 这个点旁边有野兽的点
static func beasts_beside(run: RunState, at: int) -> Array:
	return run.map.node_ids().filter(func(id: int) -> bool: return id != at and is_beast(run, id) and _linked(run.map, at, id))


static func _linked(map: MapGraph, a: int, b: int) -> bool:
	return map.neighbors(a).has(b) or map.neighbors(b).has(a)


static func is_beast(run: RunState, id: int) -> bool:
	var node := run.map.get_node(id) if run.map.has_node(id) else null
	if node == null or run.enemies == null or not [&"battle", &"elite"].has(NodeEvents.effective_type(node)):
		return false
	var def := run.enemies.enemy(StringName(String(node.content.get("enemy", ""))))
	return def != null and def.species == &"beast"


static func is_crop(def: ItemDef) -> bool:
	return def != null and JointNotes.crops().has(String(def.id))


## 买过的普通工料：uid → 在哪家店
static func _bought(run: RunState) -> Dictionary:
	var out := {}
	for t: Dictionary in run.trades:
		for uid in t["bought"]:
			var def := _def_of(run, int(uid))
			if CommissionModule.carry_match(COMMON, def):
				out[int(uid)] = int(t["node"])
	return out


## 卖过的、这一局得到的、能种的食材（道具 id → true）
static func _sold(run: RunState) -> Dictionary:
	var out := {}
	for t: Dictionary in run.trades:
		for uid in t["sold"]:
			var row: Dictionary = run.item_sources.get(str(int(uid)), {})
			if not NOT_FOUND.has(String(row.get("source", ""))) and is_crop(_def_of(run, int(uid))):
				out[String(row["def"])] = true
	return out


static func _def_of(run: RunState, uid: int) -> ItemDef:
	return run.items.get_def(StringName(String((run.item_sources.get(str(uid), {}) as Dictionary).get("def", ""))))
#endregion


func to_dict() -> Dictionary:
	return {} if asked.is_empty() and edges.is_empty() else {"asked": asked.duplicate(true), "edges": edges.duplicate()}


func restore(d: Dictionary) -> void:
	asked.clear()
	edges.clear()
	for uid in d.get("asked", {}):
		asked[String(uid)] = (d["asked"][uid] as Array).map(func(n: Variant) -> int: return int(n))
	for n in d.get("edges", []):
		edges.append(int(n))
