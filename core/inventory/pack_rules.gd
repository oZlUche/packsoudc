## BAG-PACK-01：四种改变摆法的包（[member ItemDef.pack]）。只看此刻的摆法，不存档。
##
## - 镜面背囊 `mirror`：`pairs` 每对左右镜像的两格，格里的两件算作相邻；`active` = 同时最多几对，按写的先后取，凑不成的往后找
## - 裂隙双袋 `rift`：两只一组（同一个定义，按 uid 两两配），`cells` 里同一序号的两格算作相邻；落单的只装东西
## - 百纳袋 `patch`：整件在包里的东西凑齐几个主类，开战护甲加多少；`steps` 每档 [几类, 护甲]，只取最高的一档
## - 贪婪之囊 `greed`：开战时每有 `per` 金币加 `armor` 点护甲，至多 `cap`。到上限时最近的猎手提前走一步（[HunterSystem]，一张图一次）
##
## - 穿梭匣 `shuttle`（BAG-PACK-03）：3×2，左边一列那件由右边的武器带着出手，规则在 [ShuttleCase]
##
## - 轮转架 `rack`：井字形，里面的武器从左到右轮流出手，规则在 [RotaryRack]
##
## - 棋盘布袋、井口袋、分水袋、套娃袋（BAG-PACK-04）：规则在 [OddBags]
##
## 连上的只满足「相邻」：本来就挨着的不连，指定方向的标记格照旧要真的占住，也不从连上的那件再往下传。同一种包里一件东西只连一次
class_name PackRules
extends RefCounted

const MIRROR := "mirror"
const RIFT := "rift"
const PATCH := "patch"
const GREED := "greed"
const SHUTTLE := "shuttle"
const RACK := "rack"
const KINDS: Array[String] = [MIRROR, RIFT, PATCH, GREED, SHUTTLE, RACK, OddBags.CHECKER, OddBags.WELL, OddBags.TIDE, OddBags.NESTING]
const FIELDS := {MIRROR: ["pairs", "active", "haste"], RIFT: ["cells", "haste"], PATCH: ["steps"], GREED: ["per", "armor", "cap"], SHUTTLE: [], RACK: [],
	OddBags.CHECKER: ["cut"], OddBags.WELL: ["hole", "sides"], OddBags.TIDE: ["line", "fast", "save"], OddBags.NESTING: ["damage"]}

const DIRS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## 军功牌的授予位是指定的位置，连线不替它搭
const FIXED_SEATS: Array[StringName] = [&"legion_phalera"]
## 主类从上往下取一个（docs/plans/2026-12-15-improvised-combo.md 第二节）；都不是 = 其余
const CLASSES: Array[StringName] = [&"shield", &"armor", &"weapon", &"remedy", &"food", &"component", &"material"]
const OTHER := &"other"


static func kind_of(def: ItemDef) -> String:
	return String(def.pack.get("kind", "")) if def != null and def.is_bag else ""


## 棋盘上铺着的这种包，uid 升序
static func bags(board: ItemContainer, kind: String) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var g := board as GridInventory
	if g == null or not g.requires_bag:
		return out
	for it: ItemInstance in g.items():
		if kind_of(it.def) == kind and g.acts_as_bag(it.def):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


#region 相邻
## 每条连线：{"a", "b": 道具 uid, "from", "to": 两格, "bag": 包 uid}
static func links(board: ItemContainer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var g := board as GridInventory
	if g == null:
		return out
	var used := {}
	for bag in bags(g, MIRROR):
		var left := int(bag.def.pack.get("active", 1))
		for pair in seats(g, bag):
			if left <= 0:
				break
			if _join(g, out, used, bag.uid, pair[0], pair[1]):
				left -= 1
	used = {}
	for bag in bags(g, RIFT):
		for pair in seats(g, bag):
			if bag.uid < g.bag_at(pair[1]):     # 两只各报一遍，只记小号那只的
				_join(g, out, used, bag.uid, pair[0], pair[1])
	return out


## BAG-EVEN-02：连上的两件各出手快（`haste` 百分之几，看是哪只包连的）
static func hurry(board: GridInventory, fighters: Array[int], stats: Dictionary) -> void:
	for row in links(board):
		var pct := float(board.get_item(row["bag"]).def.pack.get("haste", 0))
		for uid: int in [row["a"], row["b"]]:
			if pct > 0.0 and fighters.has(uid):
				StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, pct).apply_to(stats[uid], 1)


## 这只包的每一对格子（棋盘坐标）；落单的裂隙袋没有
static func seats(board: GridInventory, bag: ItemInstance) -> Array:
	var out: Array = []
	match kind_of(bag.def):
		MIRROR:
			for pair: Array in bag.def.pack.get("pairs", []):
				out.append(bag.absolute_cells(_cells(pair)))
		RIFT:
			var twin := twin_of(board, bag)
			if twin != null:
				var mine := bag.absolute_cells(_cells(bag.def.pack.get("cells", [])))
				var theirs := twin.absolute_cells(_cells(twin.def.pack.get("cells", [])))
				for i in mine.size():
					out.append([mine[i], theirs[i]])
	return out


## 裂隙双袋的另一只：同一个定义按 uid 两两配；落单 = null
static func twin_of(board: GridInventory, bag: ItemInstance) -> ItemInstance:
	var same := bags(board, RIFT).filter(func(b: ItemInstance) -> bool: return b.def.id == bag.def.id)
	var i := same.find(bag)
	var j := i ^ 1
	return same[j] if i >= 0 and j < same.size() else null


static func _cells(rows: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Array in rows:
		out.append(Vector2i(int(r[0]), int(r[1])))
	return out


static func _join(board: GridInventory, out: Array[Dictionary], used: Dictionary, bag: int, from: Vector2i, to: Vector2i) -> bool:
	var a := board.cell_uid(from)
	var b := board.cell_uid(to)
	if a <= GridInventory.EMPTY_UID or b <= GridInventory.EMPTY_UID or a == b or used.has(a) or used.has(b) or _touch(board, a, b):
		return false
	used[a] = true
	used[b] = true
	out.append({"a": a, "b": b, "from": from, "to": to, "bag": bag})
	return true


static func _touch(board: GridInventory, a: int, b: int) -> bool:
	var inst := board.get_item(a)
	return inst.cells().any(func(c: Vector2i) -> bool: return DIRS.any(func(d: Vector2i) -> bool: return board.cell_uid(inst.origin + c + d) == b))


## 替 [param holder] 的这组标记格多连上的道具；标记格没把每个邻格都标上（指定方向）就没有
static func linked(board: GridInventory, holder: ItemInstance, marker_cells: Array[Vector2i]) -> Array[int]:
	var out: Array[int] = []
	if board == null or not board.requires_bag or not is_all_round(holder, marker_cells):
		return out
	for row in links(board):
		if int(row["a"]) == holder.uid:
			out.append(int(row["b"]))
		elif int(row["b"]) == holder.uid:
			out.append(int(row["a"]))
	return out


static func is_all_round(holder: ItemInstance, marker_cells: Array[Vector2i]) -> bool:
	if holder == null or holder.def == null or holder.def.shape == null or marker_cells.is_empty() or FIXED_SEATS.has(holder.def.id):
		return false
	var mine := holder.def.cells_rotated(0)
	for c in mine:
		for d in DIRS:
			if not mine.has(c + d) and not marker_cells.has(c + d):
				return false
	return true
#endregion


#region 画
## 棋盘上要标的格子：{"cell", "on": 这一格现在连着}
static func marks(board: ItemContainer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var g := board as GridInventory
	if g == null:
		return out
	var on := {}
	for row in links(g):
		on[row["from"]] = true
		on[row["to"]] = true
	for bag in bags(g, MIRROR):
		for pair in seats(g, bag):
			for c: Vector2i in pair:
				out.append({"cell": c, "on": on.has(c)})
	for bag in bags(g, RIFT):
		for c in bag.absolute_cells(_cells(bag.def.pack.get("cells", []))):
			out.append({"cell": c, "on": on.has(c)})
	for bag in bags(g, SHUTTLE):     # 左边那一列；接上了才实心
		var pair := ShuttleCase.pairing(g, bag, ShuttleCase.self_acting)
		for c in bag.absolute_cells([Vector2i(0, 0), Vector2i(0, 1)] as Array[Vector2i]):
			out.append({"cell": c, "on": int(pair["left"]) != 0 and not (pair["right"] as Array).is_empty() and g.cell_uid(c) == int(pair["left"])})
	return out


## 轮转架上每件武器排第几（uid → 1、2、3…）；只有一件的不标
static func turns(board: ItemContainer) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for bag in bags(board, RACK):
		var on := RotaryRack.order_of(board as GridInventory, bag, RotaryRack.self_acting)
		if on.size() > 1:
			for i in on.size():
				out[on[i]] = i + 1
	return out
#endregion


#region 护甲
static func class_of(def: ItemDef) -> StringName:
	for tag in CLASSES:
		if def.has_tag(tag):
			return tag
	return OTHER


## 整件在这只包里的东西有几个主类
static func classes_in(board: GridInventory, bag_uid: int) -> int:
	var seen := {}
	for uid in board.contents_of(bag_uid):
		seen[class_of(board.get_item(uid).def)] = true
	return seen.size()


static func patch_armor(def: ItemDef, classes: int) -> int:
	var best := 0
	for step: Array in def.pack.get("steps", []):
		if classes >= int(step[0]):
			best = maxi(best, int(step[1]))
	return best


static func greed_armor(def: ItemDef, coins: int) -> int:
	return mini(int(def.pack.get("cap", 0)), floori(float(maxi(0, coins)) / maxf(1.0, float(def.pack.get("per", 1)))) * int(def.pack.get("armor", 0)))


## 开战加多少护甲：同一种包铺了几只，只算最高的那只
static func armor(board: ItemContainer, coins: int) -> int:
	var patch := 0
	for bag in bags(board, PATCH):
		patch = maxi(patch, patch_armor(bag.def, classes_in(board as GridInventory, bag.uid)))
	var greed := 0
	for bag in bags(board, GREED):
		greed = maxi(greed, greed_armor(bag.def, coins))
	return patch + greed


## 贪婪之囊到上限了没有（铺着的任何一只）
static func greed_full(board: ItemContainer, coins: int) -> bool:
	return bags(board, GREED).any(func(b: ItemInstance) -> bool: return greed_armor(b.def, coins) >= int(b.def.pack.get("cap", 0)))
#endregion


#region 成对
static func is_paired(def: ItemDef) -> bool:
	return kind_of(def) == RIFT


## 一次给几只
static func copies(def: ItemDef) -> int:
	return 2 if is_paired(def) else 1


## 这些定义里有没有落单的裂隙袋
static func has_odd(defs: Array) -> bool:
	var n := {}
	for d: ItemDef in defs:
		if is_paired(d):
			n[d.id] = int(n.get(d.id, 0)) + 1
	return n.values().any(func(k: int) -> bool: return k % 2 == 1)
#endregion


#region 文字
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	var kind := kind_of(inst.def) if inst != null else ""
	var p := inst.def.pack if inst != null and inst.def != null else {}
	var g := board as GridInventory
	var laid := g != null and g.requires_bag and g.has_item(inst.uid)
	var pairs: Array[Dictionary] = []     # 这只袋子现在连着的几对
	if laid and (kind == MIRROR or kind == RIFT):
		pairs.assign(links(g).filter(func(row: Dictionary) -> bool: return g.bag_at(row["from"]) == inst.uid or g.bag_at(row["to"]) == inst.uid))
	match kind:
		MIRROR:
			var n := (p.get("pairs", []) as Array).size()
			out.append(UiText.t("tip.pack_mirror" if n == 1 else ("tip.pack_mirror_pick" if int(p.get("active", 1)) < n else "tip.pack_mirror_all")))
			out.append(UiText.t("tip.pack_link_haste") % int(p.get("haste", 0)))
		RIFT:
			out.append(UiText.t("tip.pack_rift" if (p.get("cells", []) as Array).size() == 1 else "tip.pack_rift_two"))
			out.append(UiText.t("tip.pack_link_haste") % int(p.get("haste", 0)))
			out.append(UiText.t("tip.pack_pair"))
			if laid and twin_of(g, inst) == null:
				out.append(UiText.t("tip.pack_alone"))
		PATCH:
			var steps: Array[String] = []
			for s: Array in p.get("steps", []):
				steps.append(UiText.t("tip.pack_step") % [int(s[0]), int(s[1])])
			out.append(UiText.t("tip.pack_patch") % UiText.t("tip.sep").join(steps))
			if laid:
				var k := classes_in(g, inst.uid)
				var on := patch_armor(inst.def, k) > 0
				out = TipTone.tell_all(out, on)
				out.append(TipTone.state(UiText.t("tip.pack_patch_now") % [k, patch_armor(inst.def, k)], on))
		GREED:
			out.append(UiText.t("tip.pack_greed") % [int(p.get("per", 0)), int(p.get("armor", 0)), int(p.get("cap", 0))])
			out.append(UiText.t("tip.pack_greed_hunter"))
		SHUTTLE:
			out.append(UiText.t("tip.pack_shuttle") % ShuttleCase.HIT_PCT)
			out.append(UiText.t("tip.pack_shuttle_silent"))
			if laid:
				var pair := ShuttleCase.pairing(g, inst, ShuttleCase.self_acting)
				var left := g.get_item(int(pair["left"]))
				if left != null and not (pair["right"] as Array).is_empty():
					out.append(TipTone.state(UiText.t("tip.pack_shuttle_now") % [UiText.t("tip.sep").join((pair["right"] as Array).map(func(u: int) -> String: return Names.of_item(g.get_item(u)))), Names.of_item(left)], true))
				else:
					out.append(UiText.t("tip.pack_shuttle_none" if left == null else "tip.pack_shuttle_idle"))
					out = TipTone.tell_all(out, false)
		RACK:
			out.append(UiText.t("tip.pack_rack"))
			out.append(UiText.t("tip.pack_rack_wait"))
			out.append(UiText.t("tip.pack_rack_follow") % RotaryRack.FOLLOW_PCT)
			out = TipTone.tell_all(out, not laid or not RotaryRack.order_of(g, inst, RotaryRack.self_acting).is_empty())
	if inst != null and OddBags.kind_of(inst.def) != "":
		out.append_array(OddBags.tip_lines(inst, g, laid))
	if laid and (kind == MIRROR or kind == RIFT):
		out = TipTone.tell_all(out, not pairs.is_empty())
		for row in pairs:
			out.append(TipTone.state(UiText.t("tip.pack_linked") % [Names.of_item(g.get_item(int(row["a"]))), Names.of_item(g.get_item(int(row["b"])))], true))
	return out
#endregion
