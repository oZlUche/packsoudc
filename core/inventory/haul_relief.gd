## BAG-HAUL-01：运输架、活扣肩带减材料的计重；折返包走回头路时袋内重量按一半算这一步的超重。
##
## BAG-PACK-03 护送夹袋：整件在里面的东西不参战（[method held]，和展品一样停用）；正好放着一件非消耗品时，它不算进超重的额外耗时。
##
## 只看棋盘上的摆法，不存档。同一件材料被几样器具照顾时只取减得最多的那个，减到 0 为止；
## 比较两侧重量、挑减哪件都按减重前的重量（[method ItemWeight.of_in]）。不压体积，空格不给奖励。
class_name HaulRelief
extends RefCounted

const RACK := "rack"
const STRAP := "strap"
const RETURN := "return"
const ESCORT := "escort"
const KINDS: Array[String] = [RACK, STRAP, RETURN, ESCORT]


static func kind_of(def: ItemDef) -> String:
	return String(def.haul.get("kind", "")) if def != null else ""


## 能被减重的货：普通材料（不含包、零件、钉住的、石化的）
static func is_cargo(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and not inst.def.is_bag and not inst.def.is_unique() and inst.def.has_tag(&"material") \
		and not inst.def.has_tag(&"component") and not inst.is_pinned() and not inst.is_stone()


## uid → {"cut": 减了几, "by": 哪件器具的 uid}。只列真减了的
static func cuts(board: ItemContainer) -> Dictionary:
	var out := {}
	if not (board is GridInventory) or not (board as GridInventory).requires_bag:
		return out
	var g := board as GridInventory
	var racks: Array[ItemInstance] = []
	var straps: Array[ItemInstance] = []
	for it: ItemInstance in g.items():
		match kind_of(it.def):
			RACK:
				if it.def.is_bag:
					racks.append(it)
			STRAP:
				if not it.def.is_bag:
					straps.append(it)
	racks.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	straps.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for rack in racks:
		_give(out, g, rack, _rack_targets(g, rack))
	for strap in straps:
		_give(out, g, strap, _strap_targets(g, strap))
	for bag in g.bags():     # TECH-TUNE-01 配重扣：两件一起减的数记在重的那件上；已经减过的不再当配重
		var b := BagTune.ballast_of(g, bag, out)
		if int(b.get("cut", 0)) > 0:
			out[(b["pair"][0] as ItemInstance).uid] = {"cut": b["cut"], "by": bag.uid}
	return out


## 一共减了多少
static func total(board: ItemContainer) -> int:
	var sum := 0
	for v: Dictionary in cuts(board).values():
		sum += int(v["cut"])
	return sum


## 这一件被减了几（悬浮窗）
static func cut_of(board: ItemContainer, uid: int) -> Dictionary:
	return cuts(board).get(uid, {})


## BAG-EVEN-02：这张图折返包已经免过几步回头路（[member MapGraph.layout_meta]，换图清零、跟着存档）
const BACKS_KEY := "return_backs"


## 这张图还有几步回头路不花行动点：看里面至少放着一件东西的折返包，带几只都只算最多的一只
static func backs_left(run: RunState) -> int:
	var g := run.board if run != null else null
	var most := 0
	for bag: ItemInstance in g.bags() if g != null else []:
		if kind_of(bag.def) == RETURN and not g.contents_of(bag.uid).is_empty():
			most = maxi(most, int(bag.def.haul.get("free", 0)))
	return maxi(0, most - int(run.map.layout_meta.get(BACKS_KEY, 0))) if most > 0 else 0


## 折返包里所有东西（按减重后的重量）的一半，向下取整：走回头路时少算这么多
static func return_half(board: ItemContainer, more: Dictionary = {}) -> int:
	if not (board is GridInventory):
		return 0
	var g := board as GridInventory
	var cut := cuts(g)
	var garden := g.garden_view()     # GARDENER-03：围住的已经不计重，这里不再减一遍
	var sum := 0
	for bag: ItemInstance in g.items():
		if not bag.def.is_bag or kind_of(bag.def) != RETURN:
			continue
		for uid in g.contents_of(bag.uid):
			if (garden.get("exempt", {}) as Dictionary).has(uid):
				continue
			var it := g.get_item(uid)
			sum += maxi(0, ItemWeight.of_in(it, g) - int((cut.get(uid, {}) as Dictionary).get("cut", 0)) - int(more.get(uid, 0)))
	return floori(sum / 2.0)


#region 护送夹袋
## 这一件整件躺在护送夹袋里：不参战、不给也不受邻接
static func held(board: GridInventory, inst: ItemInstance) -> bool:
	if board == null or not board.requires_bag or inst == null or not board.has_item(inst.uid):
		return false
	var bag := board.get_item(board.bag_of(inst.uid))
	return bag != null and bag.def.is_bag and kind_of(bag.def) == ESCORT


## 每只护送夹袋里正护着的那件：整件在里面、只有它一件、不是消耗品。uid 升序
static func escorted(board: ItemContainer) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var g := board as GridInventory
	if g == null or not g.requires_bag:
		return out
	for bag: ItemInstance in g.items():
		if not bag.def.is_bag or kind_of(bag.def) != ESCORT:
			continue
		var inside := g.contents_of(bag.uid)
		if inside.size() == 1 and not is_consumable(g.get_item(inside[0]).def):
			out.append(g.get_item(inside[0]))
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## 用掉就没的：药、食物、弹药
static func is_consumable(def: ItemDef) -> bool:
	return def.has_any_tag([&"food", &"remedy", &"charm", &"ammo"] as Array[StringName])


## 护着的东西一共多重（减重之后）：算超重耗时时少算这么多，携带上限照旧按全重
static func escort_weight(board: ItemContainer, more: Dictionary = {}) -> int:
	var here := escorted(board)
	if here.is_empty():
		return 0
	var cut := cuts(board)
	var sum := 0
	for it in here:
		sum += maxi(0, ItemWeight.of_in(it, board as GridInventory) - int((cut.get(it.uid, {}) as Dictionary).get("cut", 0)) - int(more.get(it.uid, 0)))
	return sum
#endregion


## 每件器具挑几件、各减几：照顾到的候选按「再多减多少」从大到小挑 count 件（同样多先挑 uid 小的）
static func _give(out: Dictionary, g: GridInventory, tool: ItemInstance, cands: Array) -> void:
	var cut := int(tool.def.haul.get("cut", 0))
	var count := maxi(1, int(tool.def.haul.get("count", 1)))
	if cut <= 0 or cands.is_empty():
		return
	var gains: Array = []
	for it: ItemInstance in cands:
		var now := int((out.get(it.uid, {}) as Dictionary).get("cut", 0))
		var could := mini(cut, ItemWeight.of_in(it, g))
		if could > now:
			gains.append([could - now, it.uid, could])
	gains.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	for i in mini(count, gains.size()):
		out[gains[i][1]] = {"cut": int(gains[i][2]), "by": tool.uid}


## 运输架：本地 3 列，整件落在一列里的材料归那一列。两侧都有材料、重量差 ≤ tolerance 时，中列的材料是候选
static func _rack_targets(g: GridInventory, rack: ItemInstance) -> Array:
	var cols := [[], [], []]
	for uid in g.contents_of(rack.uid):
		var it := g.get_item(uid)
		if not is_cargo(it):
			continue
		var xs := {}
		for c in it.def.cells_rotated(it.rotation):
			xs[rack.def.shape.untransform_point(it.origin - rack.origin + c, rack.rotation).x] = true
		if xs.size() == 1 and int(xs.keys()[0]) in [0, 1, 2]:
			cols[int(xs.keys()[0])].append(it)
	if cols[0].is_empty() or cols[2].is_empty():
		return []
	var left := 0
	var right := 0
	for it: ItemInstance in cols[0]:
		left += ItemWeight.of_in(it, g)
	for it: ItemInstance in cols[2]:
		right += ItemWeight.of_in(it, g)
	if absi(left - right) > int(rack.def.haul.get("tolerance", 0)):
		return []
	return cols[1]


## 活扣肩带：和它同在一个包里、正交贴着它的材料
static func _strap_targets(g: GridInventory, strap: ItemInstance) -> Array:
	var home := g.bag_of(strap.uid)
	if home == GridInventory.EMPTY_UID:
		return []
	var mine := {}
	for c in strap.def.cells_rotated(strap.rotation):
		mine[strap.origin + c] = true
	var near := {}
	for c: Vector2i in mine:
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var at: Vector2i = c + d
			if not mine.has(at) and g.in_bounds(at):
				near[at] = true
	var out: Array = []
	for uid in g.contents_of(home):
		var it := g.get_item(uid)
		if uid == strap.uid or not is_cargo(it):
			continue
		for c in it.def.cells_rotated(it.rotation):
			if near.has(it.origin + c):
				out.append(it)
				break
	return out
