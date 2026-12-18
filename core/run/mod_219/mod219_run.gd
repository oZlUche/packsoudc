## MOD-219 存读："mod219" = {cfg（开关原样）, book（切收藏回执，按请求号）}。收藏本身仍在局外 favorites 里随原存档。
## 旧档没有：开、空本。
class_name Mod219Run
extends RefCounted

const KEY := "mod219"

const HOST_POINTS := [
	{"at": "ui/inventory/hover_tip.gd ribbon (_fav_def toggle)", "use": "Mod219Fav.look(def, cfg, slot, writable) greys with why; press = toggle(ticket, cfg, book, rid, {slot, writable, save})"},
	{"at": "item badge painters / meta_screen codex fav filter", "use": "Mod219Fav.badge(def, cfg) to draw; filters keep Mod219Fav.has (protection view, not the badge switch)"},
	{"at": "ui/widgets/sell_strip.gd quick sell (flow.sell_selected)", "use": "Mod219Fav.sell_look(meta, uids, ratio, items, rules, techs) on a copy shows skips; original sell_selected unchanged"},
	{"at": "core/run/game_flow.gd meta setter (ItemFavorites.attach)", "use": "unchanged; tickets carry slot + meta object, a switch makes old tickets stale"},
	{"at": "save / load", "use": "Mod219Run.save / restore"},
]


static func save(cfg: Mod219Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod219Config.from({}), Mod219Fav.new_book()]
	var cfg := Mod219Config.from_dict(m["cfg"]) if (m as Dictionary).get("cfg") is Dictionary else Mod219Config.from({})
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	if not (b.get("done") is Dictionary):
		b["done"] = {}
	for rid in b["done"]:
		var r: Dictionary = b["done"][rid]
		r["slot"] = int(r.get("slot", 0))
	return [cfg, b]


static func round_trip(cfg: Mod219Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))))
