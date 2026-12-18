## MOD-193 存读："mod193" = {cfg（提醒开关原样）, book（入库回执，按请求号）}；待存清单、仓库、券夹是 MetaState 的存档。
## 旧档没有 mod193：提醒开、空本。
class_name Mod193Run
extends RefCounted

const KEY := "mod193"

const HOST_POINTS := [
	{"at": "GameFlow.show_meta (enter camp)", "use": "Mod193Pending.store(flow, cfg, book, rid) in place of meta.store_pending() + save_meta(); rid = per entry"},
	{"at": "GameFlow._migrate_tutorial_ledger (load)", "use": "same store call after the ledger marks; tutorial claims untouched"},
	{"at": "camp notice (optional)", "use": "show receipt.notice when Mod193Config.notice_why() is empty; never blocks the store"},
	{"at": "save / load (save mod193 with meta)", "use": "Mod193Run.save / restore"},
]


static func save(cfg: Mod193Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod193Config.from({}), Mod193Pending.new_book()]
	var cfg := Mod193Config.from_dict(m["cfg"]) if (m as Dictionary).get("cfg") is Dictionary else Mod193Config.from({})
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	if not (b.get("jobs") is Dictionary):
		b["jobs"] = {}
	for rid in b["jobs"]:
		var j: Dictionary = b["jobs"][rid]
		for n in ["pages_added", "count"]:
			if j.has(n):
				j[n] = int(j[n])
		for arr in ["rows", "stored", "pocketed", "left"]:
			for r in j.get(arr, []):
				for n in ["i", "uid", "n", "page"]:
					if (r as Dictionary).has(n):
						r[n] = int(r[n])
		var t: Dictionary = j.get("tickets", {})
		for k in t:
			t[k] = int(t[k])
		var no: Dictionary = j.get("notice", {})
		for k in no:
			no[k] = int(no[k])
	return [cfg, b]


## 存一轮读一轮（JSON）
static func round_trip(cfg: Mod193Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))))
