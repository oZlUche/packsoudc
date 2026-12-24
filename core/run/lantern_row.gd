## AREA-01：没有人的集市的九个摊子各卖什么。开局定一次、写进点的内容（跟着存档走，读档不重抽）。
## 点的类型是商店，内容里有 [constant KEY] 的由 [LanternStall] 开
class_name LanternRow
extends RefCounted

## 点的内容里：{"kind": 卖哪一类（-1 = 中间那摊，什么都有）, "dark": 灯灭了没}
const KEY := "lantern"
const CENTRE := "centre"
const ANY := -1


static func is_stall(node: MapNode) -> bool:
	return node != null and node.content.get(KEY, null) is Dictionary


static func is_dark(node: MapNode) -> bool:
	return is_stall(node) and bool(node.content[KEY].get("dark", false))


static func kind_name(node: MapNode) -> String:
	var kind := int(node.content[KEY].get("kind", ANY))
	return UiText.t("lantern.centre") if kind == ANY else RouteQuoteModule.kind_name(kind)


static func laid(map: MapGraph) -> bool:
	return map != null and map.node_ids().any(func(id: int) -> bool: return is_stall(map.get_node(id)))


## 摆摊。[param rare] = 别处难得见到的那些，每趟总有一件摆在卖那一类的摊子上
static func lay(map: MapGraph, rule: LanternRule, items: ItemDatabase, exclude: Array[StringName], run_seed: int, rare: Array[StringName]) -> void:
	if map == null or rule == null or items == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:lantern" % run_seed)
	var ring: Array[MapNode] = []
	var centre: MapNode = null
	for id in map.node_ids():
		var node := map.get_node(id)
		if node.type != &"shop":
			continue
		if bool(node.layout.get(CENTRE, false)):
			centre = node
		else:
			ring.append(node)
	var kinds: Array = []
	for i in ring.size():
		kinds.append(rule.kinds[i % rule.kinds.size()] if not rule.kinds.is_empty() else ANY)
	shuffle(kinds, rng)
	var special := _pick_rare(items, rare, kinds, rng)
	var special_at := kinds.find(GridTidy.kind_of(special)) if special != null else -1
	var used := {}
	if special != null:
		used[special.id] = true
	if centre != null:
		var top := stockable(items, exclude, ANY, rule.centre_rarity, rule.centre_rarity).filter(func(d: ItemDef) -> bool: return d.cell_count() <= rule.goods_cells - rule.goods + 1)
		var best: Array[ItemDef] = []
		if not top.is_empty():
			best.append(top[rng.randi_range(0, top.size() - 1)])
		_stock(centre, ANY, rule, best, stockable(items, exclude, ANY, rule.rarity_to, rule.rarity_to), rng, used)
	for i in ring.size():
		var first: Array[ItemDef] = []
		if i == special_at:
			first.append(special)
		_stock(ring[i], int(kinds[i]), rule, first, stockable(items, exclude, int(kinds[i]), rule.rarity_from, rule.rarity_to), rng, used)


## 能上架的：随机来源里有的、不是包和金银、没有 [param exclude] 里的标签
static func stockable(items: ItemDatabase, exclude: Array[StringName], kind: int, from: int, to: int) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for id in items.ids():
		var d := items.get_def(id)
		if d == null or d.is_bag or d.is_bullion() or d.rarity < from or d.rarity > to or d.has_any_tag(exclude):
			continue
		if kind == ANY or GridTidy.kind_of(d) == kind:
			out.append(d)
	return out


static func _pick_rare(items: ItemDatabase, rare: Array[StringName], kinds: Array, rng: RandomNumberGenerator) -> ItemDef:
	var fit: Array[ItemDef] = []
	for id in rare:
		var d := items.get_def(id)
		if d != null and kinds.has(GridTidy.kind_of(d)):
			fit.append(d)
	return fit[rng.randi_range(0, fit.size() - 1)] if not fit.is_empty() else null


## 从 [param pool] 里补满一摊：每抽一件都给后面几件留够最小的位置。形状凑不到一起就重来，真凑不齐时少摆
static func _stock(node: MapNode, kind: int, rule: LanternRule, first: Array[ItemDef], pool: Array[ItemDef], rng: RandomNumberGenerator, used: Dictionary) -> void:
	var picks := first
	for _try in 40:
		var got := _draw(first, pool, rule, rng, used)
		if got.size() > picks.size() and _fits(got, rule.table):
			picks = got
		if picks.size() >= rule.goods:
			break
	for d in picks:
		used[d.id] = true
	node.content[KEY] = {"kind": kind}
	node.content[ShopSession.FIXED_KEY] = picks.map(func(d: ItemDef) -> String: return String(d.id))


static func _draw(first: Array[ItemDef], pool: Array[ItemDef], rule: LanternRule, rng: RandomNumberGenerator, used: Dictionary) -> Array[ItemDef]:
	var out: Array[ItemDef] = first.duplicate()
	var left := rule.goods_cells
	for d in out:
		left -= d.cell_count()
	while out.size() < rule.goods:
		var free := pool.filter(func(d: ItemDef) -> bool: return not used.has(d.id) and not out.has(d))
		var sizes := free.map(func(d: ItemDef) -> int: return d.cell_count())
		sizes.sort()
		var room := left
		for i in mini(rule.goods - out.size() - 1, sizes.size()):
			room -= int(sizes[i])
		var fit := free.filter(func(d: ItemDef) -> bool: return d.cell_count() <= room)
		if fit.is_empty():
			break
		var got: ItemDef = fit[rng.randi_range(0, fit.size() - 1)]
		out.append(got)
		left -= got.cell_count()
	return out


## 和开张时同一个摆法：大件先放
## CURSE-01：把 [param def] 换上这一摊，顶掉放得下它的那一件里最靠后的。摆不下返回 false
static func swap_in(node: MapNode, def: ItemDef, rule: LanternRule, items: ItemDatabase) -> bool:
	var ids: Array = node.content.get(ShopSession.FIXED_KEY, [])
	for i in range(ids.size() - 1, -1, -1):
		var next := ids.duplicate()
		next[i] = String(def.id)
		var defs: Array[ItemDef] = []
		for id: String in next:
			defs.append(items.get_def(StringName(id)))
		if _fits(defs, rule.table):
			node.content[ShopSession.FIXED_KEY] = next
			return true
	return false


static func _fits(defs: Array[ItemDef], table: Vector2i) -> bool:
	var order := defs.duplicate()
	order.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return a.cell_count() > b.cell_count())
	var board := GridInventory.new(table, 0, false)
	for i in order.size():
		if not board.try_add(ItemInstance.create_preview(order[i], 0, i + 1)):
			return false
	return true


static func shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t
