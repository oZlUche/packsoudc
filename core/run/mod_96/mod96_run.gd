## MOD-96 存读："mod96" = {cfg（开关原样）, book（回执 + 通知）}；MOD-08 原事件账 applied 与棋盘是宿主的存档，本层不另存。
## 旧档没有 mod96：开关全开、空回执本（原事件账照旧挡同一场重发）。
class_name Mod96Run
extends RefCounted

const KEY := "mod96"

const HOST_POINTS := [
	{"at": "battle starts (after compile)", "use": "Mod96Commit.open(board, battle, spec, type) — keep it with the battle until the result"},
	{"at": "battle result (instead of apply_battle)", "use": "Mod96Commit.commit(board, db, cfg, book, opening, f, applied, send, {ground})"},
	{"at": "after load / on a timer", "use": "Mod96Commit.notify(book, send) — resends only unsent break notices"},
	{"at": "save / load", "use": "Mod96Run.save / restore (+ Mod96Commit.opening_dict while a battle is open)"},
]


static func save(cfg: Mod96Config, book: Dictionary) -> Dictionary:
	var b := book.duplicate(true)
	b["busy"] = ""
	b["sending"] = false
	return {KEY: {"cfg": cfg.to_dict(), "book": b}}


static func restore(d: Dictionary, legacy: Variant = {}) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod96Config.from({}, null, legacy), Mod96Commit.new_book()]
	var cfg := Mod96Config.from_dict(m["cfg"], legacy) if (m as Dictionary).get("cfg") is Dictionary else Mod96Config.from({}, null, legacy)
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	b["busy"] = ""
	b["sending"] = false
	for ev in b.get("done", {}):
		var r: Dictionary = b["done"][ev]
		for u in r["honor"]:
			r["honor"][u] = int(r["honor"][u])
		for u in r["wear"]:
			r["wear"][u] = [int(r["wear"][u][0]), int(r["wear"][u][1])]
		for row in r["broken"]:
			row["uid"] = int(row["uid"])
			row["into_uid"] = int(row["into_uid"])
			row["at"] = [int(row["at"][0]), int(row["at"][1])]
	for nk in b.get("notices", {}):
		var n: Dictionary = b["notices"][nk]
		n["uid"] = int(n["uid"])
		n["tries"] = int(n["tries"])
	return [cfg, b]


## 开战快照读回（编译结果要宿主重编）
static func restore_opening(d: Dictionary, spec: CombatantSpec = null) -> Dictionary:
	var o := d.duplicate(true)
	for row in o.get("rows", []):
		row["uid"] = int(row["uid"])
		if row.has("honor_pts"):
			row["honor_pts"] = int(row["honor_pts"])
	for u in o.get("items", {}):
		o["items"][u]["charges"] = int(o["items"][u]["charges"])
		o["items"][u]["honor"] = int(o["items"][u]["honor"])
	o["spec"] = spec
	return o


static func round_trip(cfg: Mod96Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))) as Dictionary)
