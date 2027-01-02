## FACTION-01（docs/plans/2026-12-15-faction-rewards.md 第一节）、FACTION-HIRE（docs/plans/faction-hire.md）：阵营专精 ——
## 每趟雇零到 [constant MAX] 项，按项数收营地的钱（[constant PRICES]），出发成功那一刻才扣；试用的那次不收钱。
##
## 一方有没有专精看声望节点里有没有 `effect` = `specialty` 的那个：节点的声望 = 永久开放；`value.trial` = 到这个声望能试用一次，
## 确认出征才算用掉（[member CommissionBook.trials]）。名字和说明也在 `value` 里（`name` / `names` / `text` / `texts`）。
## 效果在 `core/run/specialties/<阵营 id>.gd`（[SpecialtyEffect]）
class_name Specialties
extends RefCounted

const EFFECT := &"specialty"
const PATH := "res://core/run/specialties/%s.gd"

const OPEN := &"open"
const TRIAL := &"trial"
const USED := &"used"     # 试用过了，还没到永久开放
const LOCKED := &"locked"

const MAX := 3
## 付钱的有几项 → 一共多少
const PRICES: Array[int] = [0, 15, 45, 105]

static var _effects: Dictionary = {}


## 有专精的各方，按委托簿的先后
static func factions() -> Array[FactionDef]:
	var out: Array[FactionDef] = []
	for f in Commissions.factions():
		if f.listed and not node_of(f).is_empty():
			out.append(f)
	return out


static func node_of(f: FactionDef) -> Dictionary:
	return Commissions.node_with(f, EFFECT)


static func effect_of(faction: StringName) -> SpecialtyEffect:
	if not _effects.has(faction):
		var path := PATH % faction
		_effects[faction] = (load(path) as GDScript).new() if ResourceLoader.exists(path) else null
	return _effects[faction] as SpecialtyEffect


static func status(book: CommissionBook, f: FactionDef) -> StringName:
	var n := node_of(f)
	if book == null or n.is_empty() or effect_of(f.id) == null:
		return LOCKED
	if Commissions.reached(book, f, n):
		return OPEN
	if book.rep_of(f.id) < trial_rep(f):
		return LOCKED
	return USED if book.trials.has(String(f.id)) else TRIAL


static func usable(book: CommissionBook, f: FactionDef) -> bool:
	return status(book, f) in [OPEN, TRIAL]


## 雇 [param ids] 这几项一共多少钱。出征页写的价和出发时扣的都问这里：只数永久开放的，试用的不算，先后无关
static func quote(book: CommissionBook, ids: Array[StringName]) -> int:
	var paid := ids.filter(func(id: StringName) -> bool: return status(book, Commissions.faction(id)) == OPEN).size()
	return PRICES[mini(paid, PRICES.size() - 1)]


static func ids_of(hires: Array[Dictionary]) -> Array[StringName]:
	var out: Array[StringName] = []
	for h in hires:
		out.append(StringName(String(h["faction"])))
	return out


## 这几项为什么不能一起雇（空串 = 行）：多了、重了、有一方现在用不了
static func refuse(book: CommissionBook, hires: Array[Dictionary]) -> String:
	if hires.size() > MAX:
		return UiText.t("spec.full") % MAX
	var ids := ids_of(hires)
	for id in ids:
		var f := Commissions.faction(id)
		if f == null or ids.count(id) > 1 or not usable(book, f):
			return blame(id, UiText.t("spec.cannot"))
	return ""


## 「随队工匠：……」
static func blame(id: StringName, why: String) -> String:
	var f := Commissions.faction(id)
	return (name_of(f) if f != null else String(id)) + UiText.t("tip.colon") + why


static func rep(f: FactionDef) -> int:
	return int(node_of(f).get("rep", 0))


static func trial_rep(f: FactionDef) -> int:
	return int(_value(f).get("trial", rep(f)))


static func name_of(f: FactionDef) -> String:
	return Names.pick(_value(f).get("names", {}), String(_value(f).get("name", "")))


static func text_of(f: FactionDef) -> String:
	var eff := effect_of(f.id)
	return Names.pick(_value(f).get("texts", {}), String(_value(f).get("text", ""))).format(eff.text_values() if eff != null else {})


static func _value(f: FactionDef) -> Dictionary:
	var v: Variant = node_of(f).get("value", {})
	return v if v is Dictionary else {}
