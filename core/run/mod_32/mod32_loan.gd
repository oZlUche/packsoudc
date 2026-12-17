## MOD-32：借包准备页的开关层。准备页、布局步、出发、路上与离场全是原服务（[P07LoanLayoutTrip] 调 [P07LoanLayout]）；
## 本层只管准备阶段：
## - 新借关着：开页（含关页重开）把三只借包卸下（不上板、不算借出）；放回借包、恢复推荐、撤销回到有借包的样子都拒（disabled）；
##   自有包用 [method own_in]（在原服务里把借包位换成同款自有包，一步成或一步不成，借包从不留板）；出发前先卸掉板上残留的借包
##   （里面的东西找不到位置 = 出发拒绝，布局、实例、内容一样不动），卸下的借包没借出，不进本趟借出记录；
## - 恢复推荐关着：恢复按钮在原服务前拒（旧按钮也一样），手摆、卸包、换包照常；
## - 已出发的一趟按本趟借出记录走到底（路上、存读、丢包、离场先判内容物再收空借包），不读本表。
class_name Mod32Loan
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")

const BLOCKED := [
	{"at": "P07LoanLayout.fresh always lays the three loans; P07LoanLayoutTrip.open / depart lend them (core/run/faith/p07_loan_layout*.gd)", "need": "fresh(ch, trip, owned, lend = false) leaves the loan slots empty; a place_own(s, db, own_uid, slot) step for an own bag in an empty slot"},
]


static func _refuse(acc: Dictionary, why: String, note: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "acc": acc, "note": note}


static func _loans_on(lay: Dictionary) -> Array:
	var out: Array = []
	for e in lay.get("bags", []):
		if String(e["kind"]) == L.LOAN:
			out.append(String(e["slot"]))
	return out


## 把板上的借包全部卸下（原 unload）；{ok, why, lay, note}
static func _unload_all(lay0: Dictionary, db: ItemDatabase) -> Dictionary:
	var lay := lay0
	for slot in _loans_on(lay0):
		var r := L.unload(lay, db, slot)
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "lay": lay0, "note": r["note"]}
		lay = r["state"]
	return {"ok": true, "why": "", "lay": lay, "note": {}}


## 开准备页（同一趟重开 = 原副本）。新借关着：卸下借包、清掉这次开页前的撤销历史
static func open(acc: Dictionary, cfg: Mod32Config, db: ItemDatabase) -> Dictionary:
	var r := T.open(acc)
	if not bool(r["ok"]) or cfg.on(Mod32Keys.NEW):
		return r
	var out: Dictionary = r["acc"]
	var lay: Dictionary = out["trip"]["lay"]
	if _loans_on(lay).is_empty():
		return r
	var u := _unload_all(lay, db)
	if not bool(u["ok"]):
		return r
	out = out.duplicate(true)
	var clean: Dictionary = u["lay"]
	clean["hist"] = []
	out["trip"]["lay"] = clean
	return {"ok": true, "why": "", "acc": out, "note": r["note"]}


static func close(acc: Dictionary) -> Dictionary:
	return T.close(acc)


## 布局步（swap / unload / put_back / restore / undo / move_bag）：先看开关，再交原服务；新借关着，结果板上有借包 = 拒
static func lay_step(acc: Dictionary, cfg: Mod32Config, db: ItemDatabase, step: String, args: Array = []) -> Dictionary:
	if step == "restore" and not cfg.on(Mod32Keys.RESTORE):
		return _refuse(acc, cfg.why_off(Mod32Keys.RESTORE))
	var no_new := not cfg.on(Mod32Keys.NEW)
	if no_new and step in ["put_back", "restore"]:
		return _refuse(acc, cfg.why_off(Mod32Keys.NEW))
	var r := T.lay(acc, db, step, args)
	if bool(r["ok"]) and no_new and not _loans_on(r["acc"]["trip"]["lay"]).is_empty() and _loans_on(acc["trip"]["lay"]).is_empty():
		return _refuse(acc, cfg.why_off(Mod32Keys.NEW))
	return r


## 自有包进借包位 [param slot]（同款）：原服务里放回该位借包再换成自有包，两步合一；任一步不成 = 原样拒
static func own_in(acc: Dictionary, db: ItemDatabase, own_uid: int, slot: String) -> Dictionary:
	if T.phase(acc) != T.PREP:
		return _refuse(acc, T.WHY_NOT_PREP)
	var lay0: Dictionary = acc["trip"]["lay"]
	var lay := lay0
	var placed := false
	if L._slot_at(lay, "bags", slot) < 0:
		var b := L.put_back(lay, db, slot)
		if not bool(b["ok"]):
			return _refuse(acc, String(b["why"]), b["note"])
		lay = b["state"]
		placed = true
	var s := L.swap_own(lay, db, slot, own_uid)
	if not bool(s["ok"]):
		return _refuse(acc, String(s["why"]), s["note"])
	var after: Dictionary = s["state"]
	if placed:
		after["hist"] = (after["hist"] as Array).slice(0, (after["hist"] as Array).size() - 1)
	var out := acc.duplicate(true)
	out["trip"]["lay"] = after
	return {"ok": true, "why": "", "acc": out, "note": s["note"]}


static func carry(acc: Dictionary, db: ItemDatabase, uid: int) -> Dictionary:
	return T.carry(acc, db, uid)


## 出发。新借关着：先卸板上借包（卸不下 = 拒，原样），卸下的借包不算借出（从副本拿掉）；再交原 depart
static func depart(acc: Dictionary, cfg: Mod32Config, db: ItemDatabase) -> Dictionary:
	if T.phase(acc) != T.PREP or cfg.on(Mod32Keys.NEW):
		return T.depart(acc)
	var u := _unload_all(acc["trip"]["lay"], db)
	if not bool(u["ok"]):
		return _refuse(acc, String(u["why"]), u["note"])
	var out := acc.duplicate(true)
	var lay: Dictionary = u["lay"]
	lay["off"] = (lay["off"] as Array).filter(func(e: Dictionary) -> bool: return String(e["kind"]) != L.LOAN)
	out["trip"]["lay"] = lay
	return T.depart(out)


## 准备页的按钮状态：{loans, off_loans, own, restore, put_back, new}（原因 "" = 可按）
static func page(acc: Dictionary, cfg: Mod32Config) -> Dictionary:
	if T.phase(acc) != T.PREP:
		return {}
	var lay: Dictionary = acc["trip"]["lay"]
	var off_loans: Array = []
	for e in lay["off"]:
		if String(e["kind"]) == L.LOAN:
			off_loans.append(String(e["slot"]))
	return {"loans": _loans_on(lay), "off_loans": off_loans, "own": (lay["own"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"])),
		"restore": cfg.why_off(Mod32Keys.RESTORE) if not cfg.on(Mod32Keys.RESTORE) else cfg.why_off(Mod32Keys.NEW),
		"put_back": cfg.why_off(Mod32Keys.NEW), "new": cfg.on(Mod32Keys.NEW)}
