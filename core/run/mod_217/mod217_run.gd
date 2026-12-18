## MOD-217 存读："mod217" = {cfg（开关原样）, book（换包回执，按请求号）}。旧档没有：开、空本。
class_name Mod217Run
extends RefCounted

const KEY := "mod217"

const HOST_POINTS := [
	{"at": "ui/inventory/drag_layer.gd _replaceable_bag / _replace_fallen (preview, red fallen)", "use": "Mod217Swap.look(board, victim, bag, payload, origin, rot, stash, cfg): ok + fallen rows; refusal why greys the drop"},
	{"at": "ui/inventory/drag_layer.gd _drop_replacing_bag (release)", "use": "Mod217Swap.confirm(board, bag, payload, stash, cfg, book, ticket, rid, {save}); old bag back in hand = result.old"},
	{"at": "core/run/layout_trial.gd replace_bag (layout trial)", "use": "unchanged, not this card"},
	{"at": "save / load (save mod217 with the run)", "use": "Mod217Run.save / restore"},
]


static func save(cfg: Mod217Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod217Config.from({}), Mod217Swap.new_book()]
	var cfg := Mod217Config.from_dict(m["cfg"]) if (m as Dictionary).get("cfg") is Dictionary else Mod217Config.from({})
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	if not (b.get("done") is Dictionary):
		b["done"] = {}
	for rid in b["done"]:
		var r: Dictionary = b["done"][rid]
		for k in ["kept", "fallen", "carried_fallen"]:
			r[k] = (r.get(k, []) as Array).map(func(x: Variant) -> int: return int(x))
		for k in ["old", "bag", "receiver"]:
			r[k] = int(r.get(k, 0))
	return [cfg, b]


static func round_trip(cfg: Mod217Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))))
