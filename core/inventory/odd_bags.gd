## BAG-PACK-04（docs/plans/2026-12-24-odd-bags.md）：四只改「怎么摆」的包（[member ItemDef.pack]）。只看此刻的摆法，不存档。
##
## - 棋盘布袋 `checker`：格子一黑一白。一件东西占的黑白格一样多，重量减 `cut`%；不一样多，每差一格加 1 重
## - 井口袋 `well`：`hole` = [x, y, 宽, 高] 是空洞，四边里至少 `sides` 边挨着东西才能悬一件进去；悬着的不参战。
##   挨着的不够了就松了，走到下一个地点掉在地上（[PackBagModule]）
## - 分水袋 `tide`：中间那条线（`line` = 第几行）上面的出手快 `fast`%，下面的耗耐少 `save`%，碰到线的两样都没有
## - 套娃袋 `nesting`：每件东西都比右边紧挨着的那件占格多，袋里的武器伤害 +`damage`%
##
## 格子都按包自己没转时的坐标算（包转了向，上面还是那几行）。跨在两只包上、用穿带归了这只的，只看压在这只包里的几格
class_name OddBags
extends RefCounted

const CHECKER := "checker"
const WELL := "well"
const TIDE := "tide"
const NESTING := "nesting"
const KINDS: Array[String] = [CHECKER, WELL, TIDE, NESTING]
const SIDES := 4


static func kind_of(def: ItemDef) -> String:
	var kind := PackRules.kind_of(def)
	return kind if KINDS.has(kind) else ""


## 这件东西压在这只包里的格（包没转时的坐标）
static func _local(bag: ItemInstance, inst: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in inst.cells():
		var p := bag.def.shape.untransform_point(inst.origin - bag.origin + c, bag.rotation)
		if bag.def.shape.cells.has(p):
			out.append(p)
	return out


## 这件东西归哪只有脾气的包；没有 = null
static func _home(g: GridInventory, inst: ItemInstance, kind: String) -> ItemInstance:
	if g == null or not g.requires_bag or inst == null or not g.has_item(inst.uid):
		return null
	var bag := g.get_item(g.bag_of(inst.uid))
	return bag if bag != null and kind_of(bag.def) == kind else null


#region 棋盘布袋
static func is_dark(c: Vector2i) -> bool:
	return (c.x + c.y) % 2 != 0


## 黑白差几格；不在棋盘布袋里 = -1
static func checker_gap(board: ItemContainer, inst: ItemInstance) -> int:
	var bag := _home(board as GridInventory, inst, CHECKER)
	if bag == null:
		return -1
	var gap := 0
	for c in _local(bag, inst):
		gap += 1 if is_dark(c) else -1
	return absi(gap)


## 本来重 [param w] 的这一件，算上棋盘布袋以后多重
static func weight_in(board: ItemContainer, inst: ItemInstance, w: int) -> int:
	var gap := checker_gap(board, inst)
	if gap < 0:
		return w
	return w + gap if gap > 0 else roundi(w * (100.0 - float(_home(board as GridInventory, inst, CHECKER).def.pack.get("cut", 0))) / 100.0)
#endregion


#region 井口袋
static func hole_of(def: ItemDef) -> Rect2i:
	var h: Array = def.pack.get("hole", []) if kind_of(def) == WELL else []
	return Rect2i(int(h[0]), int(h[1]), int(h[2]), int(h[3])) if h.size() == 4 else Rect2i()


static func in_hole(bag: ItemInstance, at: Vector2i) -> bool:
	return bag != null and is_hole(bag.def, bag.origin, bag.rotation, at)


## 包摆在 [param origin]、朝向 [param rot] 时，棋盘上 [param at] 这一格是不是洞
static func is_hole(def: ItemDef, origin: Vector2i, rot: int, at: Vector2i) -> bool:
	return kind_of(def) == WELL and hole_of(def).has_point(def.shape.untransform_point(at - origin, rot))


## 洞的四边（上、右、下、左，包没转时）各挨没挨着东西。[param ignore_uid] 那件不算
static func sides_met(g: GridInventory, bag: ItemInstance, ignore_uid: int = GridInventory.EMPTY_UID) -> Array[bool]:
	var hole := hole_of(bag.def)
	var out: Array[bool] = []
	for d: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var met := false
		for y in range(hole.position.y, hole.end.y):
			for x in range(hole.position.x, hole.end.x):
				var c := Vector2i(x, y) + d
				if hole.has_point(c):
					continue
				var uid := g.cell_uid(bag.origin + bag.def.shape.transform_point(c, bag.rotation))
				met = met or (uid > GridInventory.EMPTY_UID and uid != ignore_uid)
		out.append(met)
	return out


static func holds_up(g: GridInventory, bag: ItemInstance, ignore_uid: int = GridInventory.EMPTY_UID) -> bool:
	return sides_met(g, bag, ignore_uid).count(true) >= int(bag.def.pack.get("sides", SIDES))


## 这些格（棋盘坐标）放得下一件吗：不碰洞，或者整件都在洞里、四边也挨够了（[member GridInventory.rehanging] 时先不查四边）
static func cells_ok(g: GridInventory, bag: ItemInstance, cells: Array[Vector2i], ignore_uid: int = GridInventory.EMPTY_UID) -> bool:
	if kind_of(bag.def) != WELL:
		return true
	var inside := cells.filter(func(c: Vector2i) -> bool: return in_hole(bag, c)).size()
	return inside == 0 or (inside == cells.size() and (g.rehanging or holds_up(g, bag, ignore_uid)))


## 悬在洞里的那件归哪只井口袋；不是悬着的 = null
static func well_of(board: ItemContainer, inst: ItemInstance) -> ItemInstance:
	var g := board as GridInventory
	if g == null or not g.requires_bag or inst == null or inst.def == null or g.acts_as_bag(inst.def) or not g.has_item(inst.uid):
		return null
	var at := inst.origin + inst.cells()[0]
	var bag := g.get_item(g.bag_at(at))
	return bag if in_hole(bag, at) else null


static func hung(board: ItemContainer, inst: ItemInstance) -> bool:
	return well_of(board, inst) != null


## 松了、走到下一个地点就要掉的几件，uid 升序
static func loose(board: ItemContainer) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var g := board as GridInventory
	for bag in PackRules.bags(board, WELL):
		if holds_up(g, bag):
			continue
		for uid in g.contents_of(bag.uid):
			if hung(g, g.get_item(uid)):
				out.append(g.get_item(uid))
	return out
#endregion


#region 分水袋、套娃袋：战斗里
## 这件东西在线的哪边：-1 上面，1 下面，0 碰到线或者不在分水袋里
static func tide_side(board: ItemContainer, inst: ItemInstance) -> int:
	var bag := _home(board as GridInventory, inst, TIDE)
	if bag == null:
		return 0
	var line := int(bag.def.pack.get("line", 0))
	var side := 0
	for c in _local(bag, inst):
		var now := signi(c.y - line)
		if now == 0 or (side != 0 and now != side):
			return 0
		side = now
	return side


## 左右紧挨着的每一对：{"left", "right": uid, "at": 左边那格（包没转时的坐标）, "ok": 左边占格更多}
static func nest_pairs(g: GridInventory, bag: ItemInstance) -> Array[Dictionary]:
	var cells := {}
	for uid in g.contents_of(bag.uid):
		for c in _local(bag, g.get_item(uid)):
			cells[c] = g.get_item(uid)
	var keys := cells.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var seen := {}
	var out: Array[Dictionary] = []
	for c: Vector2i in keys:
		var a: ItemInstance = cells[c]
		var b: ItemInstance = cells.get(c + Vector2i.RIGHT)
		if b == null or a == b or seen.has([a.uid, b.uid]):
			continue
		seen[[a.uid, b.uid]] = true
		out.append({"left": a.uid, "right": b.uid, "at": c, "ok": a.cells().size() > b.cells().size()})
	return out


static func nested(g: GridInventory, bag: ItemInstance) -> bool:
	return nest_pairs(g, bag).all(func(p: Dictionary) -> bool: return p["ok"])


static func apply(board: GridInventory, fighters: Array[int], stats: Dictionary) -> void:
	for bag in PackRules.bags(board, TIDE):
		for uid in board.contents_of(bag.uid):
			if not fighters.has(uid):
				continue
			match tide_side(board, board.get_item(uid)):
				-1:
					StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, float(bag.def.pack.get("fast", 0))).apply_to(stats[uid], 1)
				1:
					StatModifier.make(BattleStats.STAMINA_COST, StatModifier.Mode.MULT, -float(bag.def.pack.get("save", 0))).apply_to(stats[uid], 1)
	for bag in PackRules.bags(board, NESTING):
		if not nested(board, bag):
			continue
		for uid in board.contents_of(bag.uid):
			if fighters.has(uid) and board.get_item(uid).def.has_tag(&"weapon"):
				StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, float(bag.def.pack.get("damage", 0))).apply_to(stats[uid], 1)
#endregion


#region 文字
static func tip_lines(inst: ItemInstance, g: GridInventory, laid: bool) -> Array[String]:
	var out: Array[String] = []
	var p := inst.def.pack
	var inside: Array = g.contents_of(inst.uid) if laid else []
	match kind_of(inst.def):
		CHECKER:
			out.append(UiText.t("tip.odd_checker") % int(p.get("cut", 0)))
			out.append(UiText.t("tip.odd_checker_off"))
			out = TipTone.tell_all(out, not laid or not inside.is_empty())
		WELL:
			var hole := hole_of(inst.def)
			var all := int(p.get("sides", SIDES)) >= SIDES
			out.append(UiText.t("tip.odd_well") % [hole.size.x, hole.size.y] if all else UiText.t("tip.odd_well_some") % [int(p["sides"]), hole.size.x, hole.size.y])
			out.append(UiText.t("tip.odd_well_idle"))
			out = TipTone.tell_all(out, not laid or holds_up(g, inst))
			if laid and loose(g).any(func(i: ItemInstance) -> bool: return well_of(g, i) == inst):
				out.append("[color=@hp]%s[/color]" % UiText.t("tip.odd_well_loose"))
		TIDE:
			out.append(UiText.t("tip.odd_tide") % [int(p.get("fast", 0)), int(p.get("save", 0))])
			out.append(UiText.t("tip.odd_tide_line"))
			out = TipTone.tell_all(out, not laid or inside.any(func(uid: int) -> bool: return tide_side(g, g.get_item(uid)) != 0))
		NESTING:
			var on := laid and nested(g, inst)
			out.append(TipTone.tell(UiText.t("tip.odd_nesting") % int(p.get("damage", 0)), on or not laid))
			if not inside.is_empty():
				out.append(TipTone.state(UiText.t("tip.odd_nesting_on" if on else "tip.odd_nesting_off"), on))
	return out
#endregion
