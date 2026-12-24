## KIT-03（docs/plans/2026-12-15-faction-kits.md「分猎包」「接穗剪」「育苗匣」）：三件换东西的器具 —— 档位表、摆法判定、说明句。
##
## 只看棋盘，不存档；走了几步、用过几次、换成什么在 [code]TradeKitModule[/code]。
## 摆法按包自己的本地格算（包转了向，左右列还是那两列）
class_name TradeKits
extends RefCounted

const HUNT := "share_pack"
const SHEARS := "graft_shears"
const CASE := "seedling_case"
const KINDS: Array[String] = [HUNT, SHEARS, CASE]
## 档位（稀有度）→ 走几个新地点、一趟几次、给几种候选；`mark` = 能给几种作物做标记
const HUNT_TIERS := {2: {"steps": 0, "uses": 1, "picks": 1}, 3: {"steps": 0, "uses": 1, "picks": 2}, 4: {"steps": 0, "uses": 2, "picks": 2}}
const SHEARS_TIERS := {2: {"steps": 4, "uses": 1, "picks": 1, "mark": 0}, 3: {"steps": 3, "uses": 1, "picks": 1, "mark": 1}, 4: {"steps": 2, "uses": 1, "picks": 1, "mark": 2}}
## `free` = 至少空几格
const CASE_TIERS := {2: {"steps": 4, "uses": 1, "picks": 1, "free": 2}, 3: {"steps": 4, "uses": 1, "picks": 2, "free": 1}, 4: {"steps": 3, "uses": 1, "picks": 3, "free": 1}}
const TIERS := {HUNT: HUNT_TIERS, SHEARS: SHEARS_TIERS, CASE: CASE_TIERS}

## 换过、标过的东西身上的记号：同一件只经一只器具的手（采种人也不收）。标记另写在 [constant GRAFTED]
const TOUCHED := "kit_traded"
const GRAFTED := "grafted"
## 标记让这一株少等几局；苗圃那边最少还要等 1 局
const GRAFT_CUT := 1
## 普通兽材最高到哪一档
const HIDE_RARITY_MAX := 3


static func kind_of(def: ItemDef) -> String:
	if def != null:
		for k in KINDS:
			if String(def.id).begins_with(k + "_"):
				return k
	return ""


static func tier_of(def: ItemDef) -> Dictionary:
	var kind := kind_of(def)
	return (TIERS[kind] as Dictionary).get(def.rarity, {}) if kind != "" else {}


## 经过手的（换过、标过）
static func touched(inst: ItemInstance) -> bool:
	return inst != null and (inst.state.has(TOUCHED) or inst.state.has(GRAFTED))


static func grafted(inst: ItemInstance) -> bool:
	return inst != null and bool(inst.state.get(GRAFTED, false))


## 能换的普通兽材
static func is_hide(def: ItemDef) -> bool:
	return def != null and def.has_tag(&"beast_part") and def.has_tag(&"material") and not def.has_tag(&"weapon") and not def.is_bag \
		and def.rarity <= HIDE_RARITY_MAX and _plain(def)


## 苗圃种得了的作物（食材要灰灯食堂开了）
static func is_crop(meta: MetaState, def: ItemDef) -> bool:
	return def != null and _plain(def) and Nursery.crop_for_seed(def) != &"" and (meta == null or Nursery.why_not_seed(meta, def) == "")


static func _plain(def: ItemDef) -> bool:
	return not (def.is_unique() or def.is_blessed() or def.is_commission() or def.is_ticket() or def.is_sealed() or def.is_lesser() or def.is_no_random_source())


## 摆法不对的原因（文案键；空 = 摆对了）
static func layout_why(g: GridInventory, inst: ItemInstance, meta: MetaState) -> String:
	match kind_of(inst.def) if inst != null else "":
		HUNT:
			return "" if hunt_pair(g, inst).size() == 2 else "trade.hunt_layout"
		CASE:
			return "" if case_pair(g, inst, meta).size() == 2 else ("trade.case_layout" if int(tier_of(inst.def)["free"]) > 1 else "trade.case_layout_one")
		SHEARS:
			return "" if crop_kinds(g, meta) >= 2 else "trade.shears_layout"
	return "field.off"


## 分猎包左右两列各一件、不是同一种的兽材，中列至少空一格
static func hunt_pair(g: GridInventory, bag: ItemInstance) -> Array[ItemInstance]:
	var none: Array[ItemInstance] = []
	var sides: Array = [[], [], []]
	for uid in g.contents_of(bag.uid):
		var it := g.get_item(uid)
		var xs := _cells_in(bag, it).map(func(c: Vector2i) -> int: return c.x)
		if xs.min() != xs.max():
			return none
		(sides[int(xs[0])] as Array).append(it)
	if (sides[0] as Array).size() != 1 or (sides[2] as Array).size() != 1 or FieldBags._empty_in_column(g, bag, 1) < 1:
		return none
	var pair: Array[ItemInstance] = [sides[0][0], sides[2][0]]
	return pair if is_hide(pair[0].def) and is_hide(pair[1].def) and pair[0].def.id != pair[1].def.id else none


## 育苗匣一条对角上的两种作物，另外空够了格
static func case_pair(g: GridInventory, bag: ItemInstance, meta: MetaState) -> Array[ItemInstance]:
	var none: Array[ItemInstance] = []
	var cells := FieldBags.filled(g, bag)
	if 4 - cells.size() < int(tier_of(bag.def).get("free", 2)):
		return none
	for corners: Array in [[Vector2i(0, 0), Vector2i(1, 1)], [Vector2i(1, 0), Vector2i(0, 1)]]:
		var a := cells.get(corners[0]) as ItemInstance
		var b := cells.get(corners[1]) as ItemInstance
		if a != null and b != null and a.def.id != b.def.id and is_crop(meta, a.def) and is_crop(meta, b.def):
			return [a, b] as Array[ItemInstance]
	return none


## 棋盘上带着几种作物
static func crop_kinds(g: GridInventory, meta: MetaState) -> int:
	var ids := {}
	for it: ItemInstance in g.items():
		if is_crop(meta, it.def):
			ids[it.def.id] = true
	return ids.size()


static func _cells_in(bag: ItemInstance, it: ItemInstance) -> Array:
	return it.def.cells_rotated(it.rotation).map(func(c: Vector2i) -> Vector2i: return bag.def.shape.untransform_point(it.origin - bag.origin + c, bag.rotation))


## 说明里那一句规则
static func rule_line(def: ItemDef) -> String:
	var t := tier_of(def)
	if t.is_empty():
		return ""
	match kind_of(def):
		HUNT:
			return UiText.t("trade.hunt_rule") % [int(t["picks"]), int(t["uses"])]
		CASE:
			return UiText.t("trade.case_rule") % [int(t["free"]), int(t["steps"]), int(t["picks"])]
		SHEARS:
			if int(t["mark"]) == 0:
				return UiText.t("trade.shears_rule") % int(t["steps"])
			return UiText.t("trade.shears_rule_mark") % [int(t["steps"]), int(t["mark"]), GRAFT_CUT]
	return ""
