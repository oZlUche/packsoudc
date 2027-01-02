## 一件道具在星轨上算什么（A 地、B 水、C 火、D 风）。规则只写在这里，快照、读线、提示、合相都来问（STAR-ELEM-01，docs/plans/2026-12-24-star-elements.md）
extends RefCounted

const ELEMENTS := {
	&"round_shield": "A",
	&"whetstone": "A",
	&"bandage": "B",
	&"salve": "B",
	&"steam_vent": "C",
	&"knife": "D",
	&"shortsword": "D",
	&"boundary_stone": "A", &"sinker_stone": "A", &"paper_whirl": "D"     # STAR-SMALL-01
}
## KIT-02：普通魔晶石在星轨上的属性（火晶算火、冰晶算水、雷晶算风）
const CRYSTALS := {
	&"fire_crystal_low": "C", &"fire_crystal": "C", &"fire_crystal_high": "C",
	&"ice_crystal_low": "B", &"ice_crystal": "B", &"ice_crystal_high": "B",
	&"lightning_crystal_low": "D", &"lightning_crystal": "D", &"lightning_crystal_high": "D"
}
## 名单上的全部：先查它，一件不改
static var LISTED := ELEMENTS.merged(CRYSTALS)
## 武器、饰物带的元素在星轨上算哪一种
const BORN := {&"fire": "C", &"ice": "B", &"lightning": "D"}

## 不带元素的武器看轻重：这么轻以下算风，再重都算火（作者 2027-01-02：中间的也给属性）
const LIGHT := 3
## 认法改过两回，旧的留着：读线时拿来核对，以前成形的线不会少。
## [constant FIRST] 不看轻重、不认武器饰物以外带元素的；[constant GAPPED] 只有 [constant GAP_TO] 重起才算火，中间的不算（STAR-TUNE-01）
enum {FIRST, GAPPED, NOW}
const GAP_TO := 8

## 能读星轨的盘 → 哪一种（[code]star_grid.gd[/code]）：占星师的星轨仪、经尺，专属事件里拿到的十字盘、三岔盘
const READERS: Dictionary[StringName, String] = {&"star_ruler": "ruler", &"bag_star_ruler": "ruler", &"bag_star_cross": "cross", &"bag_star_fork": "fork"}


## 这块盘现在读得了星轨吗：随身的，或者这一趟在事件里拿到的（ROLE-EVENT-01）
static func reads(bag: ItemInstance) -> bool:
	return bag != null and READERS.has(bag.def.id) and (bag.is_pinned() or bag.is_issued())


## 棋盘上带着能读星轨的东西吗（悬停说明写不写元素）
static func carried(board: GridInventory) -> bool:
	return board != null and board.bags().any(func(b: ItemInstance) -> bool: return reads(b))


## 这件道具算哪一种，最多一种，从上往下先符合哪条算哪条；不算 = 空。[param listed] = 名单（试摆和测试可以换一份）。
## [param reading] = 照哪一回的认法。
## 只看定义：词条、附魔和临时给的元素都在实例上，进不来
static func letter_of(def: ItemDef, rotation: int = 0, listed: Dictionary = LISTED, reading: int = NOW) -> String:
	if def == null or def.is_bag:
		return ""
	if listed.has(def.id):
		return _listed(listed[def.id], rotation)
	if def.has_tag(&"weapon") or def.has_tag(&"trinket"):
		var born := born_with(def)
		if born.size() == 1:
			return BORN[born[0]]
		if born.size() > 1:
			return ""
		if def.has_tag(&"weapon") and reading != FIRST:
			if ItemWeight.of(def) <= LIGHT:
				return "D"
			if ItemWeight.of(def) >= GAP_TO:
				return "C"
	if def.has_tag(&"shield") or def.has_tag(&"armor"):
		return "A"
	if def.has_tag(&"remedy"):
		return "B"
	if reading == NOW and def.has_tag(&"weapon"):     # 不轻不重的；同时是盾的照旧算地
		return "C"
	if reading == FIRST:
		return ""
	var kept := born_with(def)     # 材料、零件、箭、食材：本来带着哪一种就算哪一种（作者 12-25）
	return BORN[kept[0]] if kept.size() == 1 else ""


## 这件道具本来带着火、冰、雷里的哪几种：标签、自己造成的伤害、自己施加的状态（连同给相邻道具的）
static func born_with(def: ItemDef) -> Array[StringName]:
	var rules: Array = []
	if def.combat != null:
		rules.append_array(def.combat.rules)
	if def.adjacency != null:
		rules.append_array(def.adjacency.grant_rules)
	var found := ReactionResolver.elements_of_rules(rules)
	for rule: AbilityRule in rules:
		for e: Variant in rule.effects:
			if e is DealDamage:
				found.append((e as DealDamage).damage_type)
	for apply: ElementApply in def.applies:
		if apply != null and apply.buff != null:
			found.append(apply.buff.element)
	var out: Array[StringName] = []
	for el: StringName in BORN:
		if def.has_tag(el) or found.has(el):
			out.append(el)
	return out


## 名单上写两个字母的（试摆桌的长件）跟着朝向换
static func _listed(raw: Variant, rotation: int) -> String:
	var s := str(raw) if raw is String or raw is StringName else ""
	if s.length() < 1 or s.length() > 2:
		return ""
	for c in s:
		if not "ABCD".contains(c):
			return ""
	return s[posmod(rotation, s.length())]


static func place(board: RefCounted, uid: int, origin: Vector2i, def: ItemDef, turns: int = 0, sealed: bool = false) -> bool:
	if board == null or not board.has_method("place"):
		return false
	if def == null or def.is_bag or letter_of(def) == "":
		return false
	var shape: Array[Vector2i] = def.cells_rotated(0)
	if shape.is_empty():
		return false
	var active: bool = not sealed
	var result: bool = board.call("place", uid, origin, shape, letter_of(def), turns, active)
	return result
