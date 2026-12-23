## FACTION-04（docs/plans/2026-12-15-faction-rewards.md 第一节）：灰灯互助会 75、100 声望的公灶。
##
## - 留饭（75，`spare_meal`）：每次有效回营后，可把锅里配好的一锅存进公灶，最多存 1 份。
## - 互助餐桌（100，`shared_table`）：能存两份，得是两种不同的。
##
## 出征时带着走（不占格），在休息点当场吃 1 份（[ShelfModule]），一局只吃一份；没吃到的留在公灶。
## 状态记在 [member CommissionBook.perks]，「回营几次」和拼单共用一个数（[method LogisticsDeals.on_return]）
class_name HearthShelf
extends RefCounted

const FACTION := &"greylamp"
const SPARE := &"spare_meal"
const TABLE := &"shared_table"

const SHELF := "shelf"
const SHELF_AT := "shelf_at"
const SHELF_SEQ := "shelf_seq"


static func has(meta: MetaState, effect: StringName) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), effect)


static func slots(meta: MetaState) -> int:
	if has(meta, TABLE):
		return 2
	return 1 if has(meta, SPARE) else 0


## 公灶里存着的：[{"n": 编号, "meal": [method Canteen.meal_of]}]
static func meals(meta: MetaState) -> Array:
	var v: Variant = meta.commissions.perks.get(SHELF, []) if meta != null else []
	return v if v is Array else []


## 两份是不是同一种：食材的种类和件数都一样
static func kind_of(meal: Dictionary) -> String:
	var ids: Dictionary = meal.get("ids", {})
	var parts: Array[String] = []
	for id in ids:
		parts.append("%s*%d" % [id, int(ids[id])])
	parts.sort()
	return ",".join(parts)


## 写给玩家看的：食材名字，最多三种
static func title(meal: Dictionary, items: ItemDatabase) -> String:
	var names: Array[String] = []
	for id in meal.get("ids", {}):
		var def := items.get_def(StringName(String(id))) if items != null else null
		if def != null and not names.has(Names.of(def)):
			names.append(Names.of(def))
	return UiText.t("tip.list_sep").join(names.slice(0, 3)) + ("…" if names.size() > 3 else "")


## 锅里这一锅现在能不能存：空串 = 能
static func why_not(meta: MetaState) -> String:
	if slots(meta) == 0:
		return UiText.t("shelf.locked")
	var c := meta.canteen
	if c.pot.item_count() == 0:
		return UiText.t("canteen.menu_empty_pot")
	if c.eaten:
		return UiText.t("canteen.eaten_note")
	if meals(meta).size() >= slots(meta):
		return UiText.t("shelf.full")
	if int(meta.commissions.perks.get(SHELF_AT, -1)) == int(meta.commissions.perks.get(LogisticsDeals.RETURNS, 0)):
		return UiText.t("shelf.once")
	var meal := c.current_meal()
	if not (meal.get("traits", {}) as Dictionary).is_empty():
		return UiText.t("shelf.organ")
	if int(meal.get("satiety", 0)) <= 0:
		return UiText.t("shelf.thin")
	if meals(meta).any(func(m: Dictionary) -> bool: return kind_of(m["meal"]) == kind_of(meal)):
		return UiText.t("shelf.same")
	return ""


## 存进去：锅里的食材这一刻就用掉
static func put(meta: MetaState) -> bool:
	if why_not(meta) != "":
		return false
	var p := meta.commissions.perks
	var row := {"n": int(p.get(SHELF_SEQ, 0)) + 1, "meal": MapGraph.normalize(meta.canteen.current_meal())}
	p[SHELF_SEQ] = row["n"]
	p[SHELF] = meals(meta) + [row]
	p[SHELF_AT] = int(p.get(LogisticsDeals.RETURNS, 0))
	meta.canteen.pot.clear()
	meta.canteen.active = -1
	meta.changed.emit()
	return true


## 一局打完：吃掉的那份从公灶划掉（按编号认，重复结算不会多划）
static func settle(meta: MetaState, eaten: int) -> void:
	if meta == null or eaten < 0 or meals(meta).is_empty():
		return
	meta.commissions.perks[SHELF] = meals(meta).filter(func(m: Dictionary) -> bool: return int(m["n"]) != eaten)
