## MOD-112：账本存读（"mod112"：请求号 → 回执、实例 → 请求号、旧记录）。旧档没有 = 空账本；
## MOD-100 的 claims 只并进旧记录，不配给任何请求。
class_name Mod112Run
extends RefCounted

const C := preload("res://core/run/mod_112/mod112_claim.gd")

const KEY := "mod112"

const HOST_POINTS := [
	{"at": "commission page, claim key", "use": "Mod112Claim.new(flow, snap, save, book).quote(id) then claim(ticket, req)"},
	{"at": "after a claim (UI refresh, notices)", "use": "Mod112Claim.on_commit (may call claim again: replay)"},
	{"at": "meta save / load", "use": "Mod112Run.save(book) / Mod112Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := C.fresh_book()
	var raw: Variant = d.get(KEY)
	if raw is Dictionary:
		for part in ["reqs", "insts", "legacy"]:
			var v: Variant = (raw as Dictionary).get(part)
			if v is Dictionary:
				for k in v:
					(book[part] as Dictionary)[String(k)] = (v as Dictionary)[k]
		# 实例表只认能在 reqs 里找到、存档与实例都对得上的
		for k in (book["insts"] as Dictionary).keys():
			var req := String(book["insts"][k])
			var rc: Variant = (book["reqs"] as Dictionary).get(req)
			if not rc is Dictionary or "%s|%s" % [String((rc as Dictionary).get("save", "")), String((rc as Dictionary).get("inst", ""))] != String(k):
				(book["insts"] as Dictionary).erase(k)
	var old: Variant = d.get("mod100")
	if old is Dictionary and (old as Dictionary).get("claims") is Dictionary:
		book = C.adopt_legacy(book, (old as Dictionary)["claims"])
	return book
