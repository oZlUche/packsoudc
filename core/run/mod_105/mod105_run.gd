## MOD-105：账本存读（"mod105"：已交的请求与每趟用的那一张）。旧档没有 = 空账本。
class_name Mod105Run
extends RefCounted

const L := preload("res://core/run/mod_105/mod105_launch.gd")

const KEY := "mod105"

const HOST_POINTS := [
	{"at": "departure screen confirm", "use": "Mod105Launch.quote (read only; hungry = true for an empty-stomach retry)"},
	{"at": "in place of GameFlow.begin canteen block", "use": "Mod105Launch.launch(flow, snap, chapter, save, book, ticket, recv, writer)"},
	{"at": "meta save / load", "use": "Mod105Run.save(book) / Mod105Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := L.fresh_book()
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return book
	var reqs: Variant = (raw as Dictionary).get("reqs")
	var trips: Variant = (raw as Dictionary).get("trips")
	if not reqs is Dictionary or not trips is Dictionary:
		return book
	for req in reqs:
		var r: Variant = (reqs as Dictionary)[req]
		if not r is Dictionary:
			continue
		var ops: Array = []
		for o in (r as Dictionary).get("ops", []):
			ops.append(String(o))
		(book["reqs"] as Dictionary)[String(req)] = {"req": String(req), "trip": String((r as Dictionary).get("trip", "")),
			"save": String((r as Dictionary).get("save", "")), "ops": ops, "meal": int((r as Dictionary).get("meal", 0)),
			"effect": String((r as Dictionary).get("effect", ""))}
	for trip in trips:
		if (book["reqs"] as Dictionary).has(String((trips as Dictionary)[trip])):
			(book["trips"] as Dictionary)[String(trip)] = String((trips as Dictionary)[trip])
	return book
