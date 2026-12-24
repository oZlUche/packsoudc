## FACTION-01（docs/plans/2026-12-15-faction-rewards.md 第一节）：阵营专精 —— 每趟最多带一项，也可以不带，回营免费换。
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
