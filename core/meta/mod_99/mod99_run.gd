## MOD-99 存读："mod99" = {cfg（开关原样）, book（付费回执、补货回执、未结清的 pending）}；集市货列、种子、余额是 MetaState 的存档，本层不另存。
## 旧档没有 mod99：两键全开、空回执本（旧趟号没有回执：宿主照原规则只在返营时调一次）。
class_name Mod99Run
extends RefCounted

const KEY := "mod99"

const HOST_POINTS := [
	{"at": "market page opens / before the paid refresh key", "use": "Mod99Market.quote(flow, cfg) — read only, shows cost and keeps {ver, cost} as the ticket"},
	{"at": "player confirms the paid refresh", "use": "Mod99Market.pay(flow, cfg, book, ticket, rid)"},
	{"at": "return to camp after a run", "use": "Mod99Market.after_run(flow, cfg, book, run_id) instead of after_run_market"},
	{"at": "save / load (save mod99 with meta)", "use": "Mod99Run.save / restore; the next submit settles a pending left by an interrupted one"},
]


static func save(cfg: Mod99Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func _ints(d: Dictionary, names: Array) -> void:
	for n in names:
		if d.has(n) and (d[n] is float or d[n] is int):
			d[n] = int(d[n])


static func restore(d: Dictionary, legacy: Variant = {}) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod99Config.from({}, null, legacy), Mod99Market.new_book()]
	var cfg := Mod99Config.from_dict(m["cfg"], legacy) if (m as Dictionary).get("cfg") is Dictionary else Mod99Config.from({}, null, legacy)
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	_ints(b, ["v"])
	var nums := ["cost", "funds_before", "funds_after", "seed_before", "seed_after", "seed", "funds"]
	for k in b.get("paid", {}):
		_ints(b["paid"][k], nums)
	for k in b.get("runs", {}):
		_ints(b["runs"][k], nums)
	_ints(b.get("pending", {}), nums)
	return [cfg, b]


static func round_trip(cfg: Mod99Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))) as Dictionary)
