## AGAIN-01（docs/plans/2026-12-24-same-as-last-time.md）：酿桶、食堂、铁匠铺、集市、小摊各记最近一次怎么做的、照这样做过几次；
## 同一样做法做满 [constant AT] 次，那一处就出【照上回】。这里只记和认，算价、摆、买在 [AgainDesk]。
## 状态挂在 [member MetaState.same]：{处: {"n": 几次, "sig": 认做法用的串, 各处自己的内容}}；没做过的处不写
class_name SameAgain
extends RefCounted

const BREW := &"brew"
const POT := &"pot"
const FORGE := &"forge"
const MARKET := &"market"
const STALL := &"stall"
const PLACES: Array[StringName] = [BREW, POT, FORGE, MARKET, STALL]
const AT := 3
const STAPLES: Array[StringName] = [&"material", &"component"]


## 集市那一颗只记材料、零件和食材
static func staple(def: ItemDef) -> bool:
	return def != null and not _one_off(def) and (Canteen.is_ingredient(def) or def.tags.any(func(t: StringName) -> bool: return STAPLES.has(t)))


## 铁匠铺：材料、零件、箭才记；装备、武器不记
static func forgeable(def: ItemDef) -> bool:
	return def != null and not _one_off(def) and not def.tags.has(&"weapon") and (def.tags.has(&"ammo") or def.tags.any(func(t: StringName) -> bool: return STAPLES.has(t)))


static func _one_off(def: ItemDef) -> bool:
	return def.is_unique() or def.is_valuable() or def.is_bag or def.has_faith()


## 做满次数了没有
static func ready(same: Dictionary, place: StringName, stay: int = 0) -> bool:
	return int(seen(same, place, stay).get("n", 0)) >= AT


## 那一处现在记着什么；集市的一篮按这趟回营折好再给
static func seen(same: Dictionary, place: StringName, stay: int = 0) -> Dictionary:
	var rec: Dictionary = same.get(String(place), {})
	return _fold(rec, stay) if place == MARKET else rec


static func _note(same: Dictionary, place: StringName, sig: String, more: Dictionary = {}) -> Dictionary:
	var rec: Dictionary = same.get(String(place), {})
	var out := {"n": int(rec.get("n", 0)) + 1 if String(rec.get("sig", "")) == sig else 1, "sig": sig}
	out.merge(more)
	same[String(place)] = out
	return out


static func cells_sig(cells: Array) -> String:
	var rows: Array[String] = []
	for c: Dictionary in cells:
		rows.append("%s@%d,%d,%d" % [c.get("id", ""), int(c.get("x", 0)), int(c.get("y", 0)), int(c.get("rot", 0))])
	rows.sort()
	return "|".join(rows)


static func note_brew(same: Dictionary, cells: Array) -> void:
	_note(same, BREW, cells_sig(cells), {"cells": cells.duplicate(true)})


## 出征那一刻桌上的摆法；没摆什么不算一次
static func note_stall(same: Dictionary, cells: Array) -> void:
	if not cells.is_empty():
		_note(same, STALL, cells_sig(cells), {"cells": cells.duplicate(true)})


## 摆法已经在 [member Canteen.last] 里，这里只记次数
static func note_pot(same: Dictionary, cells: Array) -> void:
	if not cells.is_empty():
		_note(same, POT, cells_sig(cells))


## 打了一件。"now" = 这趟回营打了几件，"last" = 再上一趟打了几件；[param stay] = 第几趟回营
static func note_forge(same: Dictionary, id: StringName, dust: Dictionary, stay: int) -> void:
	var rec: Dictionary = same.get(String(FORGE), {})
	var out := _note(same, FORGE, String(id), {"dust": dust.duplicate(), "stay": stay, "now": 1, "last": 0})
	if int(out["n"]) == 1:
		return
	var here := int(rec.get("stay", 0)) == stay
	out["now"] = int(rec["now"]) + 1 if here else 1
	out["last"] = int(rec["last"]) if here else int(rec["now"])


## 上一趟打了几件；同一趟里刚学会的先按一件算
static func forge_count(rec: Dictionary, stay: int) -> int:
	return maxi(1, int(rec.get("last" if int(rec.get("stay", 0)) == stay else "now", 1)))


## 买了 [param n] 件。一趟回营买的算一篮，离开以后才算「上回」。[param again] = 用【照上回】买的：没买齐也不改那一篮
static func note_buy(same: Dictionary, id: StringName, n: int, stay: int, again: bool = false) -> void:
	var rec := _fold(same.get(String(MARKET), {}), stay)
	rec["stay"] = stay
	var now: Dictionary = rec["now"]
	now[String(id)] = int(now.get(String(id), 0)) + n
	rec["again"] = bool(rec["again"]) or again
	same[String(MARKET)] = rec


static func _fold(rec: Dictionary, stay: int) -> Dictionary:
	var out := {"n": int(rec.get("n", 0)), "stay": int(rec.get("stay", stay)), "done": (rec.get("done", {}) as Dictionary).duplicate(),
		"now": (rec.get("now", {}) as Dictionary).duplicate(), "again": bool(rec.get("again", false))}
	if int(out["stay"]) == stay or (out["now"] as Dictionary).is_empty():
		return out
	var now: Dictionary = out["now"]
	var done: Dictionary = out["done"]
	if out["again"] and done.keys().any(func(k: String) -> bool: return not now.has(k)) and now.keys().all(func(k: String) -> bool: return done.has(k)):
		out["n"] += 1
	else:
		out["n"] = out["n"] + 1 if now.has_all(done.keys()) and now.size() == done.size() else 1
		out["done"] = now
	out["now"] = {}
	out["again"] = false
	out["stay"] = stay
	return out


## 读档：认得的处、认得的数才留
static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	for place in PLACES:
		var r: Variant = raw.get(String(place)) if raw is Dictionary else null
		if not r is Dictionary or int(r.get("n", 0)) < 0:
			continue
		var rec := {"n": int(r.get("n", 0))}
		if place == MARKET:
			rec.merge({"stay": int(r.get("stay", 0)), "done": _counts(r.get("done")), "now": _counts(r.get("now")), "again": bool(r.get("again", false))})
		else:
			rec["sig"] = String(r.get("sig", ""))
		if place == BREW or place == STALL:
			var cells: Array[Dictionary] = []
			for c in r["cells"] if r.get("cells") is Array else []:
				if c is Dictionary:
					cells.append({"id": String(c.get("id", "")), "x": int(c.get("x", 0)), "y": int(c.get("y", 0)), "rot": int(c.get("rot", 0))})
			rec["cells"] = cells
		elif place == FORGE:
			rec.merge({"dust": _counts(r.get("dust")), "stay": int(r.get("stay", 0)), "now": int(r.get("now", 0)), "last": int(r.get("last", 0))})
		out[String(place)] = rec
	return out


static func _counts(raw: Variant) -> Dictionary:
	var out := {}
	for k in raw if raw is Dictionary else {}:
		if int(raw[k]) > 0:
			out[String(k)] = int(raw[k])
	return out
