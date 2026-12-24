## TECH-TREE-03【驮架】：棋盘上一只包里的普通材料计重减半，算在减得最多的那只包上，一共最多减 [param cap]。
##
## 按原始重量算一次：先看这件不打折有多重，减到它的一半为止。包本身、搬货器具、操练已经减掉的都算在这一半里，不再叠；
## 只看直接装在这只包里的，嵌套的里层不重复算。不改材料，不存档。普通材料的范围同 [method HaulRelief.is_cargo]
class_name HaulFrame
extends RefCounted


## {"bag": 哪只包的 uid（没有 -1）, "total": 一共减几, "cuts": {uid: 减几}}
static func plan(board: ItemContainer, cap: int, rules: Array = []) -> Dictionary:
	var best := {"bag": GridInventory.EMPTY_UID, "total": 0, "cuts": {}}
	if cap <= 0 or not (board is GridInventory) or not (board as GridInventory).requires_bag:
		return best
	var g := board as GridInventory
	var hauled := HaulRelief.cuts(g)
	var bags := g.bags()
	bags.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for bag: ItemInstance in bags:
		var got := _of_bag(g, bag, cap, rules, hauled)
		if int(got["total"]) > int(best["total"]):
			best = got
	return best


static func _of_bag(g: GridInventory, bag: ItemInstance, cap: int, rules: Array, hauled: Dictionary) -> Dictionary:
	var gains: Array = []
	var garden := g.garden_view()
	for uid in g.contents_of(bag.uid):
		var it := g.get_item(uid)
		if not HaulRelief.is_cargo(it):
			continue
		var full := ItemWeight.of_in_scaled(it, g, rules)
		var off := float((hauled.get(uid, {}) as Dictionary).get("cut", 0))
		if (garden.get("exempt", {}) as Dictionary).has(uid):     # 园丁围住的已经不计重，作物按【轻装采收】减过
			continue
		if (garden.get("crops", {}) as Dictionary).has(uid):
			off = maxf(off, full * int(garden.get("light", 0)) / 100.0)
		var now := floori(full - off)
		var cut := now - ceili(ItemWeight.of_in(it, null) / 2.0)
		if cut > 0:
			gains.append([cut, uid])
	gains.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out := {"bag": bag.uid, "total": 0, "cuts": {}}
	for row in gains:
		var cut := mini(int(row[0]), cap - int(out["total"]))
		if cut <= 0:
			break
		out["cuts"][row[1]] = cut
		out["total"] = int(out["total"]) + cut
	return out
