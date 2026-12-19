## MOD-98：账本存读（"mod98"：已执行过的趟与操作单）。旧档没有 = 空账本。
class_name Mod98Run
extends RefCounted

const KEY := "mod98"

const HOST_POINTS := [
	{"at": "departure screen confirm (before GameFlow.begin)", "use": "Mod98Meal.quote / verify (read only)"},
	{"at": "after GameFlow.begin, in place of its canteen block", "use": "Mod98Meal.commit(flow, snap, chapter, book, ticket, Mod98Meal.receipt_of(run, trip))"},
	{"at": "meta save / load", "use": "Mod98Run.save(book) / Mod98Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var raw: Variant = d.get(KEY)
	var book := Mod98Meal.fresh_book()
	if not raw is Dictionary or not (raw as Dictionary).get("trips") is Dictionary:
		return book
	for trip in (raw as Dictionary)["trips"]:
		var r: Variant = (raw as Dictionary)["trips"][trip]
		if r is Dictionary:
			var ops: Array = []
			for o in (r as Dictionary).get("ops", []):
				ops.append(String(o))
			(book["trips"] as Dictionary)[String(trip)] = {"ops": ops, "meal": int((r as Dictionary).get("meal", 0))}
	return book
