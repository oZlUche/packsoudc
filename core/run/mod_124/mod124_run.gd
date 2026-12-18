## MOD-124：账本存读（"mod124"：请求号 → 回执；pending：阵营 → 待核那一份）。旧档没有 = 空账本。
class_name Mod124Run
extends RefCounted

const M := preload("res://core/run/mod_124/mod124_gift.gd")

const KEY := "mod124"

const HOST_POINTS := [
	{"at": "faction gift dialog (meta_screen show_gift)", "use": "Mod124Gift.new(flow, save, book).view(id) / quote(id)"},
	{"at": "gift claim key (in place of Commissions.claim_gift with a fresh random)", "use": "Mod124Gift.claim(ticket, req)"},
	{"at": "after load, before claims", "use": "Mod124Gift.recover(id, meta read back) for each pending faction"},
	{"at": "meta save / load", "use": "Mod124Run.save(book) / Mod124Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := M.fresh_book()
	var raw: Variant = d.get(KEY)
	if not (raw is Dictionary):
		return book
	for part in ["reqs", "pending"]:
		var src: Variant = (raw as Dictionary).get(part)
		if src is Dictionary:
			for k in src:
				var rc: Variant = src[k]
				if rc is Dictionary and String((rc as Dictionary).get("save", "")) != "" and int((rc as Dictionary).get("n", 0)) > 0:
					(book[part] as Dictionary)[String(k)] = rc
	return book
