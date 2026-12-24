## BAG-FIELD-01（docs/plans/2026-12-15-faction-kits.md「实验匣」「折页图囊」「行愿袋」「对开货囊」）：四只路上办事的背包 —— 档位表、摆法判定、说明句。
##
## 只看棋盘上的摆法，不存档；走了几步、用过几次、办什么事在 [code]FieldBagModule[/code]。
## 摆法按包自己的本地格算（包转了向，上排还是那一排）
class_name FieldBags
extends RefCounted

const LAB := "lab_case"
const MAP := "map_folder"
const PRAYER := "prayer_pouch"
const TWIN := "twin_sack"
const KINDS: Array[String] = [LAB, MAP, PRAYER, TWIN]
## 档位（稀有度）→ 要走几个新地点、一趟能用几次；`any` = 能挑另外两种元素
const LAB_TIERS := {2: {"steps": 4, "uses": 1, "any": false}, 3: {"steps": 3, "uses": 1, "any": true}, 4: {"steps": 2, "uses": 2, "any": true}}
## `free` = 中列至少空几格；`uses` = 能看几条岔路
const MAP_TIERS := {2: {"steps": 3, "uses": 1, "free": 2}, 3: {"steps": 3, "uses": 1, "free": 1}, 4: {"steps": 2, "uses": 2, "free": 1}}
## `more` = 多给几个别的选择；`herbs` = 草药也收
const PRAYER_TIERS := {2: {"steps": 4, "uses": 1, "more": 1, "herbs": false}, 3: {"steps": 3, "uses": 1, "more": 1, "herbs": true}, 4: {"steps": 2, "uses": 1, "more": 2, "herbs": true}}
## `free` = 中列至少空几格
const TWIN_TIERS := {2: {"steps": 0, "uses": 1, "free": 2, "pct": 20, "cap": 40}, 3: {"steps": 0, "uses": 1, "free": 1, "pct": 25, "cap": 80}, 4: {"steps": 0, "uses": 1, "free": 1, "pct": 30, "cap": 160}}
const TIERS := {LAB: LAB_TIERS, MAP: MAP_TIERS, PRAYER: PRAYER_TIERS, TWIN: TWIN_TIERS}

const ELEMENTS: Array[String] = ["fire", "ice", "lightning"]
## 能换元素的晶石：编号 = 元素 + 这里的后缀（同档互换）。高阶晶石、晶核、特殊晶石都不行
const CRYSTAL_SUFFIXES: Array[String] = ["_crystal_low", "_crystal"]
## 普通草药（紫、金行愿袋也收）
const HERBS: Array[StringName] = [&"dried_herbs", &"mint_bundle", &"fragrant_root"]
## 换过元素的晶石身上的记号：同一颗不换第二次
const RECOLORED := "field_recolored"


## 这件是哪种路上办事的背包（"" = 不是）
static func kind_of(def: ItemDef) -> String:
	if def == null or not def.is_bag:
		return ""
	var s := String(def.id)
	for k in KINDS:
		if s.begins_with(k):
			return k
	return ""


static func tier_of(def: ItemDef) -> Dictionary:
	var kind := kind_of(def)
	return (TIERS[kind] as Dictionary).get(def.rarity, {}) if kind != "" else {}


## 包里每个本地格上放着谁（空格不列）
static func filled(g: GridInventory, bag: ItemInstance) -> Dictionary:
	var out := {}
	if g == null or bag == null:
		return out
	for uid in g.contents_of(bag.uid):
		var it := g.get_item(uid)
		for c in it.def.cells_rotated(it.rotation):
			out[bag.def.shape.untransform_point(it.origin - bag.origin + c, bag.rotation)] = it
	return out


## 摆法不对的原因（文案键；空 = 摆对了）
static func layout_why(g: GridInventory, bag: ItemInstance) -> String:
	match kind_of(bag.def) if bag != null else "":
		LAB:
			return "" if lab_pair(g, bag).size() == 2 and _empty_in_row(g, bag, 1) >= 1 else "field.lab_layout"
		MAP:
			var free := int(tier_of(bag.def).get("free", 2))
			return "" if _empty_in_column(g, bag, 1) >= free else ("field.map_layout" if free > 1 else "field.map_layout_one")
		PRAYER:
			return "" if offering_of(g, bag) != null else ("field.prayer_layout_herb" if tier_of(bag.def).get("herbs", false) else "field.prayer_layout")
		TWIN:
			var need := int(tier_of(bag.def).get("free", 2))
			return "" if twin_pair(g, bag).size() == 2 else ("field.twin_layout" if need > 1 else "field.twin_layout_one")
	return "field.lab_layout"


#region 实验匣
## 晶石的元素（"" = 不是能换元素的晶石）
static func element_of(def: ItemDef) -> String:
	if def == null:
		return ""
	for e in ELEMENTS:
		for s in CRYSTAL_SUFFIXES:
			if String(def.id) == e + s:
				return e
	return ""


## 同档、换成 [param element] 的编号
static func recolor_id(def: ItemDef, element: String) -> StringName:
	var from := element_of(def)
	return StringName(element + String(def.id).trim_prefix(from)) if from != "" else &""


## 压着上排的晶石：正好两颗、元素不同才算（不然空）
static func lab_pair(g: GridInventory, bag: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var cells := filled(g, bag)
	for x in 3:
		var it := cells.get(Vector2i(x, 0)) as ItemInstance
		if it != null and not out.has(it) and element_of(it.def) != "":
			out.append(it)
	if out.size() != 2 or element_of(out[0].def) == element_of(out[1].def):
		return []
	return out


## 能换哪几种：[{"uid", "to"（新编号）}]。蓝档只能换成匣里没有的那一种
static func lab_choices(g: GridInventory, bag: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pair := lab_pair(g, bag)
	var here := pair.map(func(i: ItemInstance) -> String: return element_of(i.def))
	for it in pair:
		if it.state.has(RECOLORED) or it.is_locked_by_player():
			continue
		for e in ELEMENTS:
			if e == element_of(it.def) or (here.has(e) and not bool(tier_of(bag.def).get("any", false))):
				continue
			out.append({"uid": it.uid, "to": recolor_id(it.def, e)})
	return out
#endregion


#region 行愿袋
## 袋里能当供品的那一份（食物先，其次草药；同类先挑 uid 小的）；没有 = null
static func offering_of(g: GridInventory, bag: ItemInstance) -> ItemInstance:
	var foods: Array[ItemInstance] = []
	var herbs: Array[ItemInstance] = []
	for uid in g.contents_of(bag.uid):
		var it := g.get_item(uid)
		if it.is_locked_by_player() or it.is_pinned() or it.def.is_blessed() or it.def.has_faith():
			continue
		if it.def.has_tag(&"food") and it.def.rarity <= 0:
			foods.append(it)
		elif HERBS.has(it.def.id) and bool(tier_of(bag.def).get("herbs", false)):
			herbs.append(it)
	var pool := foods if not foods.is_empty() else herbs
	pool.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return pool[0] if not pool.is_empty() else null
#endregion


#region 对开货囊
## 左右两列各一件、不是同一种货，中列空够了：[左, 右]；摆得不对 = 空
static func twin_pair(g: GridInventory, bag: ItemInstance) -> Array[ItemInstance]:
	var sides: Array = [[], [], []]
	for uid in g.contents_of(bag.uid):
		var it := g.get_item(uid)
		var xs := {}
		for c in it.def.cells_rotated(it.rotation):
			xs[bag.def.shape.untransform_point(it.origin - bag.origin + c, bag.rotation).x] = true
		if xs.size() != 1 or not int(xs.keys()[0]) in [0, 1, 2]:
			return []     # 横跨两列：不是左右对开
		(sides[int(xs.keys()[0])] as Array).append(it)
	if (sides[0] as Array).size() != 1 or (sides[2] as Array).size() != 1 or _empty_in_column(g, bag, 1) < int(tier_of(bag.def).get("free", 2)):
		return []
	var left := sides[0][0] as ItemInstance
	var right := sides[2][0] as ItemInstance
	var pair: Array[ItemInstance] = []
	if left.def.id != right.def.id:
		pair = [left, right]
	return pair
#endregion


## 说明里那一句规则
static func rule_line(def: ItemDef) -> String:
	var t := tier_of(def)
	if t.is_empty():
		return ""
	var steps := int(t["steps"])
	match kind_of(def):
		LAB:
			var key := "field.lab_rule_twice" if int(t["uses"]) > 1 else ("field.lab_rule_any" if t["any"] else "field.lab_rule")
			return UiText.t(key) % steps
		MAP:
			return UiText.t("field.map_rule_one" if int(t["free"]) < 2 else "field.map_rule") % [steps, int(t["uses"])]
		PRAYER:
			return UiText.t("field.prayer_rule_herb" if t["herbs"] else "field.prayer_rule") % [steps, int(t["more"])]
		TWIN:
			return UiText.t("field.twin_rule_one" if int(t["free"]) < 2 else "field.twin_rule") % [int(t["pct"]), int(t["cap"])]
	return ""


static func _empty_in_row(g: GridInventory, bag: ItemInstance, y: int) -> int:
	var cells := filled(g, bag)
	var n := 0
	for x in 3:
		n += int(not cells.has(Vector2i(x, y)))
	return n


static func _empty_in_column(g: GridInventory, bag: ItemInstance, x: int) -> int:
	var cells := filled(g, bag)
	var n := 0
	for y in 2:
		n += int(not cells.has(Vector2i(x, y)))
	return n
