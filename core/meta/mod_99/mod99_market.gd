## MOD-99 集市两种换货分开结算（真实 [GameFlow] 经 MOD-05 [Mod05CampHost]，不改 Market 与 GameFlow）。
## 付费 pay：报价 quote 只读不抽；提交按 {报价时摊位版本, 费用} 与请求号核对，过期 / 改价 / 余额不足 / 关项一律拒且零消耗；
## 同号同参重发 = 原回执，同号异参 = mismatch。免费 after_run：按实际趟号只补一次，不扣钱；关项那一趟记「跳过」，以后开回来也不补。
## 提交中断：先在回执本记 pending（种子与余额），下次任何提交先结清：种子已动 = 那次已落账，补记回执；没动 = 丢掉重来。
## 回执本 book = {v, paid: {rid: 回执}, runs: {趟号: 回执}, pending: {} 或 {kind, rid|run, ver, cost, seed, funds}}
class_name Mod99Market
extends RefCounted

const H05 := preload("res://core/meta/mod_05/mod05_camp_host.gd")

const PREFIX := "mod99:"
const X_OFF := "off"
const X_DONE := "done"
const X_MISMATCH := "mismatch"
const X_STALE := "stale_stall"          # 报价后摊位换过（别处换货 / 补货 / 买走 / 锁格）
const X_PRICE := "price_changed"        # 报价后换货价变了
const X_POOR := "poor"
const X_EMPTY := "empty"
const X_NO_RID := "no_request"
const X_NO_RUN := "no_run"

const BLOCKED := [
	{"at": "GameFlow.refresh_market", "need": "no quote / version / request id; the host must call Mod99Market.pay with the quote's ticket"},
	{"at": "GameFlow.after_run_market", "need": "no run id; called once per return by the host — MOD-99 dedupes by the run id the host passes"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "paid": {}, "runs": {}, "pending": {}}


## 摊位版本：种子、付费次数与货列（每格 id / 卖没卖 / 锁没锁）
static func ver(meta: MetaState) -> String:
	return "%d:%d:%d" % [meta.market_seed, meta.market_refreshes, hash(JSON.stringify(meta.market_stock))]


static func _host(flow: GameFlow, cfg: Mod99Config) -> Mod05CampHost:
	return H05.new(flow, cfg.s05)


static func _why_key(cfg: Mod99Config, key: StringName) -> String:
	return "" if cfg.on(key) else PREFIX + X_OFF + ":" + cfg.why_off(key)


## 只读报价：不扣不抽。返回 {ok, why, cost, ver, funds}
static func quote(flow: GameFlow, cfg: Mod99Config) -> Dictionary:
	var meta := flow.meta
	var out := {"ok": false, "why": "", "cost": Market.refresh_cost(meta, flow.market()), "ver": ver(meta), "funds": meta.funds}
	var why := _why_key(cfg, Mod99Keys.PAID)
	if why == "":
		var r := Mod05CampRules.allow(cfg.s05, "barter.paid", {"facility_open": flow.facility_open(&"market")})
		if not bool(r["ok"]):
			why = H05.refused(r)
	if why == "" and Market.level(meta) <= 0:
		why = PREFIX + X_EMPTY
	if why == "" and meta.funds < int(out["cost"]):
		why = PREFIX + X_POOR
	out["why"] = why
	out["ok"] = why == ""
	return out


## 结清上次中断的提交
static func settle_pending(flow: GameFlow, book: Dictionary) -> String:
	var p: Dictionary = book.get("pending", {})
	if p.is_empty():
		return ""
	var meta := flow.meta
	var landed := meta.market_seed > int(p["seed"])
	if landed:
		var rec := {"cost": int(p.get("cost", 0)), "ver_before": String(p.get("ver", "")), "ver_after": ver(meta), "funds_before": int(p["funds"]),
			"funds_after": meta.funds, "seed_after": meta.market_seed, "recovered": true}
		if String(p["kind"]) == "paid":
			book["paid"][String(p["rid"])] = rec
		else:
			rec["ran"] = true
			rec["why"] = ""
			book["runs"][String(p["run"])] = rec
	book["pending"] = {}
	return "landed" if landed else "dropped"


## 付费换货。[param ticket]：quote 给的 {ver, cost}；[param rid]：宿主给的请求号
static func pay(flow: GameFlow, cfg: Mod99Config, book: Dictionary, ticket: Dictionary, rid: String) -> Dictionary:
	settle_pending(flow, book)
	var meta := flow.meta
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	if (book["paid"] as Dictionary).has(rid):
		var old: Dictionary = book["paid"][rid]
		var same := String(old["ver_before"]) == String(ticket.get("ver", "")) and int(old["cost"]) == int(ticket.get("cost", -1))
		return {"why": PREFIX + (X_DONE if same else X_MISMATCH), "receipt": old.duplicate(true)}
	var q := quote(flow, cfg)
	var why := String(q["why"])
	if why == "" and String(ticket.get("ver", "")) != String(q["ver"]):
		why = PREFIX + X_STALE
	if why == "" and int(ticket.get("cost", -1)) != int(q["cost"]):
		why = PREFIX + X_PRICE
	if why != "":
		return {"why": why, "quote": q}
	book["pending"] = {"kind": "paid", "rid": rid, "ver": q["ver"], "cost": int(q["cost"]), "seed": meta.market_seed, "funds": meta.funds}
	var got := _host(flow, cfg).refresh_market()
	if got != "":
		book["pending"] = {}
		return {"why": got, "quote": q}
	var rec := {"cost": int(q["cost"]), "ver_before": String(q["ver"]), "ver_after": ver(meta), "funds_before": int(q["funds"]), "funds_after": meta.funds,
		"seed_after": meta.market_seed, "recovered": false}
	book["paid"][rid] = rec
	book["pending"] = {}
	return {"why": "", "receipt": rec.duplicate(true)}


## 一局后的免费补货。[param run_id]：实际趟号。返回 {why, ran, receipt}
static func after_run(flow: GameFlow, cfg: Mod99Config, book: Dictionary, run_id: String) -> Dictionary:
	settle_pending(flow, book)
	var meta := flow.meta
	if run_id == "":
		return {"why": PREFIX + X_NO_RUN, "ran": false}
	if (book["runs"] as Dictionary).has(run_id):
		var old: Dictionary = book["runs"][run_id]
		return {"why": PREFIX + X_DONE, "ran": false, "receipt": old.duplicate(true)}
	var rec := {"ran": false, "why": "", "funds_before": meta.funds, "seed_before": meta.market_seed}
	var why := _why_key(cfg, Mod99Keys.RESTOCK)
	if why != "":
		rec["why"] = why
	else:
		book["pending"] = {"kind": "run", "run": run_id, "seed": meta.market_seed, "funds": meta.funds}
		var host := _host(flow, cfg)
		rec["ran"] = host.after_run_market()
		if not bool(rec["ran"]):
			var r := host.ask("barter.after_run")
			rec["why"] = H05.refused(r)
		book["pending"] = {}
	rec["funds_after"] = meta.funds
	rec["seed_after"] = meta.market_seed
	rec["ver_after"] = ver(meta)
	book["runs"][run_id] = rec
	return {"why": "", "ran": rec["ran"], "receipt": rec.duplicate(true)}
