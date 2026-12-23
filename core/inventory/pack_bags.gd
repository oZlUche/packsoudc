## BAG-PACK-02（docs/plans/2026-12-15-p08-packs.md 第 4 节；救援背囊见 2026-12-15-faction-kits.md）：炼金背囊、无底袋、探险日志袋、救援背囊 —— 档位表、摆法判定、说明句。
##
## 只看棋盘上的摆法，不存档；走了几步、用过几次在 [code]PackBagModule[/code]
class_name PackBags
extends RefCounted

const ALCHEMY := "alchemy_pack"
const SACK := "bottomless_sack"
const JOURNAL := "journal_bag"
const RESCUE := "rescue_pack"
const KINDS: Array[String] = [ALCHEMY, SACK, JOURNAL, RESCUE]
## 档位（稀有度）→ 两件挨着走几个新地点、一趟合几次
const ALCHEMY_TIERS := {2: {"steps": 3, "uses": 1}, 3: {"steps": 2, "uses": 1}, 4: {"steps": 2, "uses": 2}}
## 一组最多几件
const SACK_TIERS := {2: {"group": 2}, 3: {"group": 3}, 4: {"group": 4}}
## 最多看到第几层：1 最近的出口多远，2 各出口要花多少倒计时，3 各出口收多少钱
const JOURNAL_TIERS := {2: {"level": 1}, 3: {"level": 2}, 4: {"level": 3}}
const RESCUE_TIERS := {2: {"uses": 1, "soup": false}, 3: {"uses": 1, "soup": true}, 4: {"uses": 2, "soup": true}}
const TIERS := {ALCHEMY: ALCHEMY_TIERS, SACK: SACK_TIERS, JOURNAL: JOURNAL_TIERS, RESCUE: RESCUE_TIERS}

## 救援背囊换来的餐食
const RATION := &"ration"
const SOUP := &"vegetable_soup"


## 这件是哪种（"" = 不是）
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


## 炼金背囊：袋里共边挨着的每一对，[小 uid, 大 uid]
static func neighbours(g: GridInventory, bag: ItemInstance) -> Array[Array]:
	var out: Array[Array] = []
	var cells := FieldBags.filled(g, bag)
	var seen := {}
	for c: Vector2i in cells:
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			var a := cells[c] as ItemInstance
			var b := cells.get(c + d) as ItemInstance
			if b == null or a == b:
				continue
			var pair := [mini(a.uid, b.uid), maxi(a.uid, b.uid)]
			if not seen.has(pair):
				seen[pair] = true
				out.append(pair)
	out.sort()
	return out


## 救援背囊：上排、下排各整件躺着一份普通食物、两份不同种、中排空出一格：[上, 下]；摆得不对 = 空
static func meals(g: GridInventory, bag: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var cells := FieldBags.filled(g, bag)
	if cells.has(Vector2i(0, 1)) and cells.has(Vector2i(1, 1)):
		return out
	for y in [0, 2]:
		for x in 2:
			var it := cells.get(Vector2i(x, y)) as ItemInstance
			if it == null or not _is_meal(it) or cells.keys().any(func(c: Vector2i) -> bool: return cells[c] == it and c.y != y):
				continue
			out.append(it)
			break
	if out.size() != 2 or out[0].def.id == out[1].def.id:
		out.clear()
	return out


static func _is_meal(it: ItemInstance) -> bool:
	return it.def.has_tag(&"food") and it.def.rarity <= 0 and not it.is_locked_by_player() and not it.is_pinned()


## 说明里那一句规则
static func rule_line(def: ItemDef) -> String:
	var t := tier_of(def)
	if t.is_empty():
		return ""
	match kind_of(def):
		ALCHEMY:
			return UiText.t("pack.alchemy_rule") % [int(t["steps"]), int(t["uses"])]
		SACK:
			return UiText.t("pack.sack_rule") % int(t["group"])
		JOURNAL:
			return UiText.t("pack.journal_rule_%d" % int(t["level"]))
		RESCUE:
			return UiText.t("pack.rescue_rule_twice" if int(t["uses"]) > 1 else ("pack.rescue_rule_soup" if t["soup"] else "pack.rescue_rule"))
	return ""
