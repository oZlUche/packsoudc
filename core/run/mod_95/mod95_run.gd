## MOD-95 存读：原 MOD-09 事件账（[Mod09Ledger]，仍裁到 512）+ "mod95" = {cfg（开关原样）, book（回执，不裁剪）}。
## 旧档没有 mod95：开关全开，回执本按旧事件账与 settled_runs 迁入（[method Mod95Receipts.migrate]），旧事件一律 legacy。
## 进度本身（MetaState、回放簿、统计）是宿主的存档，本层不另存。
class_name Mod95Run
extends RefCounted

const KEY := "mod95"

const HOST_POINTS := [
	{"at": "a battle is won (replay / stats / xp written once)", "use": "Mod95Receipts.commit_battle(book, ledger, cfg, save_id, run_id, index, payload, writers, {ver})"},
	{"at": "a run is settled (extract / defeat)", "use": "Mod95Receipts.settle(book, ledger, cfg, meta, result, ach, save_id, chapter, refund, {ver})"},
	{"at": "save / load (the host saves meta itself)", "use": "Mod95Run.save / restore (restore needs meta for an old save's migration)"},
]


static func save(ledger: Mod09Ledger, cfg: Mod95Config, book: Dictionary) -> Dictionary:
	return {"ledger": ledger.to_dict(), KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


## [账本, 配置, 回执本]；[param save_id] / [param meta] 只在旧档迁入时用
static func restore(d: Dictionary, save_id: String, meta: MetaState) -> Array:
	var ledger := Mod09Ledger.from_dict(d.get("ledger", {}) if d.get("ledger") is Dictionary else {})
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [ledger, Mod95Config.from({}), Mod95Receipts.migrate(save_id, ledger, meta)]
	var cfg := Mod95Config.from_dict(m["cfg"]) if (m as Dictionary).get("cfg") is Dictionary else Mod95Config.from({})
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	b["ver"] = int(b.get("ver", 0))
	for k in b.get("rows", {}):
		var row: Dictionary = b["rows"][k]
		row["ver"] = int(row["ver"])
		row["n"] = int(row["n"])
		if row.get("wrote") is Dictionary:
			var wd: Dictionary = row["wrote"]
			for f in wd:
				if wd[f] is float:
					wd[f] = int(wd[f])
	var lg: Dictionary = b.get("legacy", {})
	if lg.has("floor"):
		for r in lg["floor"]:
			lg["floor"][r] = int(lg["floor"][r])
	return [ledger, cfg, b]


static func round_trip(ledger: Mod09Ledger, cfg: Mod95Config, book: Dictionary, meta: MetaState) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(ledger, cfg, book)))
	return restore(back as Dictionary, String(book["save"]), meta)
