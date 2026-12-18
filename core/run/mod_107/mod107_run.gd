## MOD-107 存读："mod107" = {book（集市换货账，按存档 / 种类 / 号）}；开关沿用 MOD-99（mod99.cfg），集市货列、种子、余额是 MetaState 的存档。
## 旧档没有 mod107：有 mod99 就用 Mod107Recovery.import_mod99 转（未结清的 pending = 待核），都没有 = 空账本。
class_name Mod107Run
extends RefCounted

const KEY := "mod107"

const HOST_POINTS := [
	{"at": "load a save / open the camp", "use": "Mod107Recovery.recover_all(flow, book, save) before any market submit (instead of Mod99Market.settle_pending)"},
	{"at": "player confirms the paid refresh", "use": "Mod107Recovery.pay(flow, cfg99, book, save, ticket, rid) — save mod107 before the original service runs"},
	{"at": "return to camp after a run", "use": "Mod107Recovery.after_run(flow, cfg99, book, save, run_id)"},
	{"at": "save / load (save mod107 with meta)", "use": "Mod107Run.save / restore"},
]

const INTS := ["seed", "refreshes", "funds", "cost"]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: {"book": book.duplicate(true)}}


static func _norm(d: Variant) -> void:
	if not (d is Dictionary):
		return
	for n in INTS:
		if (d as Dictionary).has(n) and (d[n] is float or d[n] is int):
			d[n] = int(d[n])
	if (d as Dictionary).get("locks") is Array:
		d["locks"] = (d["locks"] as Array).map(func(v: Variant) -> int: return int(v))


static func restore(d: Dictionary, save_id: String = "") -> Dictionary:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		var m99: Variant = d.get(Mod99Run.KEY)
		if m99 is Dictionary and (m99 as Dictionary).get("book") is Dictionary:
			return Mod107Recovery.import_mod99(Mod99Run.restore(d)[1], save_id)
		return Mod107Recovery.new_book()
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	if not (b.get("ops") is Dictionary):
		b["ops"] = {}
	for k in b["ops"]:
		var op: Dictionary = b["ops"][k]
		_norm(op)
		for n in ["before", "expect", "after", "seen"]:
			_norm(op.get(n))
	return b


static func round_trip(book: Dictionary) -> Dictionary:
	return restore(JSON.parse_string(JSON.stringify(save(book))) as Dictionary)
