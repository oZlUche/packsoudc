## MOD-323：地图商店首次进货与货架实摆的核对（只读）。对照 [ShopSession] 的 _stock、_fill（first = 真）、fixed_stock 和 _make_room_for：
##   [method plan] 照同样的随机数、同样的顺序，在一块草稿棋盘上用预览编号重做一遍首批进货，不碰节点、不占正式物品编号。分开列：
##     抽中（节点写死的货架 / 普通货不放回抽取 / 包 / 金银，各带面积和抽中序号）、缺定义（写死的货架里认不得的 id）、
##     候选不足（要几件、池里只有几件）、摆入（格、朝向、计价基准、售价）、摆不下丢掉的、金银摆不下时让出来的那件普通货，最后的清单。
##   [method compare] 把 plan 的最后清单和一家真店的棋盘逐件比（道具、格、朝向、计价基准），报第一处不同。
## 只核首批：不改 MOD-141 的刷新、交易盘和价格。
class_name Mod323ShopStock
extends RefCounted

const SRC_FIXED := "fixed"
const SRC_POOL := "pool"
const SRC_BAG := "bag"
const SRC_BULLION := "bullion"


## 照 _fill(first = 真) 重做首批（只读）。[param node] 只读它的 content_seed 和 content（写死的货架）
static func plan(node: MapNode, rules: EconomyRules, items: ItemDatabase, depth: float = 0.0, bag_pool: BagPool = null,
		price_mult: float = 1.0) -> Dictionary:
	var out := {"fixed": false, "asked": 0, "pool": 0, "short": 0, "drawn": [], "missing": [], "placed": [], "dropped": [],
		"yielded": {}, "gold": {}, "final": []}
	if rules == null or items == null:
		return out
	var seed_ := node.content_seed if node != null else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:shop" % seed_)
	var picks: Array = []     # [def, src]
	var gold: ItemDef = null
	var content: Dictionary = node.content if node != null else {}
	if content.has(ShopSession.FIXED_KEY):
		out["fixed"] = true
		var raw: Array = content.get(ShopSession.FIXED_KEY, [])
		out["asked"] = raw.size()
		for n in raw.size():
			var def := items.get_def(StringName(String(raw[n])))
			if def == null:
				(out["missing"] as Array).append({"n": n, "id": String(raw[n])})
			else:
				picks.append([def, SRC_FIXED])
	else:
		var cands := ShopSession.candidates(rules, items)
		out["pool"] = cands.size()
		out["asked"] = rules.shop_stock
		var weights: Array[float] = []
		for id in cands:
			weights.append(rules.shop_rarity_weight(items.get_def(id).rarity, depth))
		for _n in rules.shop_stock:
			if cands.is_empty():
				break
			var k := ShopSession._weighted(rng, weights)
			picks.append([items.get_def(cands[k]), SRC_POOL])
			cands.remove_at(k)
			weights.remove_at(k)
		out["short"] = rules.shop_stock - picks.size()
		var probe := ShopSession.new(null, null, items, null)     # 只借它的包 / 金银抽法（rules 为空：不进货、不写节点）
		probe.rules = rules
		probe.depth = depth
		probe.bag_pool = bag_pool
		var bag := probe._roll_bag(seed_)
		if bag != null:
			picks.append([bag, SRC_BAG])
		gold = probe._roll_bullion(seed_)
		if gold != null:
			picks.append([gold, SRC_BULLION])
	for k in picks.size():
		var d: ItemDef = picks[k][0]
		(out["drawn"] as Array).append({"k": k, "id": String(d.id), "src": picks[k][1], "area": _area(d)})
	var order := range(picks.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var ca := _area(picks[a][0])
		var cb := _area(picks[b][0])
		return ca > cb or (ca == cb and a < b))
	var board := GridInventory.new(ShopSession.BOARD_SIZE, 0, false)
	var seq := 0
	var by_uid := {}
	var gold_k := -1
	for k in order:
		seq += 1
		var def: ItemDef = picks[k][0]
		var inst := ItemInstance.create_preview(def, 0, seq)
		inst.set_basis(ItemValue.of_instance(inst))
		if board.try_add(inst):
			by_uid[inst.uid] = k
			(out["placed"] as Array).append(_row(k, inst, rules, price_mult))
			if def == gold and picks[k][1] == SRC_BULLION:
				gold_k = k
		else:
			(out["dropped"] as Array).append(k)
	if gold != null:
		var gk := picks.size() - 1
		if gold_k >= 0:
			out["gold"] = {"k": gold_k, "how": "first"}
		else:
			seq += 1
			var y := _make_room(board, gold, seq)
			if y.is_empty():
				out["gold"] = {"k": gk, "how": "dropped"}
			else:
				var yk: int = by_uid.get(int(y["uid"]), -1)
				out["yielded"] = {"k": yk, "id": y["id"], "cell": y["cell"], "rot": y["rot"]}
				out["gold"] = {"k": gk, "how": "room"}
	var final: Array = []
	for v in board.items():
		final.append(_row(-1, v as ItemInstance, rules, price_mult))
	final.sort_custom(func(a, b): return a["cell"] < b["cell"])
	out["final"] = final
	return out


static func _area(def: ItemDef) -> int:
	return def.shape.cells_rotated(0).size() if def.shape != null else 1


static func _row(k: int, inst: ItemInstance, rules: EconomyRules, price_mult: float) -> Dictionary:
	return {"k": k, "id": String(inst.def.id), "cell": [inst.origin.x, inst.origin.y], "rot": inst.rotation, "basis": inst.basis(),
		"price": ShopSession.price_for(inst.def, rules, price_mult)}


## 照 _make_room_for：从最小的普通货起逐件试拿掉给 [param def] 腾地方。腾出来了返回让出的那件 {uid, id, cell, rot}；腾不出来返回空（不拿走任何货）
static func _make_room(board: GridInventory, def: ItemDef, seq: int) -> Dictionary:
	var goods: Array = board.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag and not i.def.is_bullion())
	goods.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return a.def.cell_count() < b.def.cell_count() or (a.def.cell_count() == b.def.cell_count() and String(a.def.id) < String(b.def.id)))
	for g in goods:
		var inst := g as ItemInstance
		var at := inst.origin
		var rot := inst.rotation
		board.remove(inst.uid)
		var fresh := ItemInstance.create_preview(def, 0, seq)
		fresh.set_basis(ItemValue.of_instance(fresh))
		if board.try_add(fresh):
			return {"uid": inst.uid, "id": String(inst.def.id), "cell": [at.x, at.y], "rot": rot}
		board.place(inst, at, rot)
	return {}


## plan 的最后清单和一块真店棋盘逐件比（道具、格、朝向、计价基准）。一样返回空；不一样返回第一处 {at, want, got}
static func compare(p: Dictionary, board: GridInventory, rules: EconomyRules, price_mult: float = 1.0) -> Dictionary:
	var got: Array = []
	for v in board.items():
		got.append(_row(-1, v as ItemInstance, rules, price_mult))
	got.sort_custom(func(a, b): return a["cell"] < b["cell"])
	var want: Array = p.get("final", [])
	for i in maxi(want.size(), got.size()):
		var w: Variant = null
		var g: Variant = null
		if i < want.size():
			w = _key(want[i])
		if i < got.size():
			g = _key(got[i])
		if w != g:
			return {"at": i, "want": w, "got": g}
	return {}


static func _key(row: Dictionary) -> Array:
	return [row["id"], row["cell"], row["rot"], row["basis"], row["price"]]
