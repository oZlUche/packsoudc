## MOD-110 摊位购买与仓库入库：报价与确认分开（真实 GameFlow / Market / 仓库 / 包架，经 MOD-05 宿主问 camp.market；不改 Market、GameFlow 与 MOD-05）。
## 单子 line：{kind: "listed", stall, id, n（默认 1，按数量买走原 buy_listed_n）} | {kind: "loose", slot}（散货摊第几格）。
## quote 只读：在存档副本上调原购买逻辑（Market.buy_listed / buy_listed_n / buy），得出这次实际的货、价、件数、新 UID、入库位置与余额；
## 报价绑定 {摊位版本（固定摊 = 集市级数 + 本级货单；散货摊 = 那一格 id / 卖没卖 / 种子）, 仓库版本（仓库 + 包架 + 下一个 UID）, 余额}。
## confirm 重查开关与权限，再算一遍副本结果，与报价逐项一样才交原 GameFlow 一次；落完与副本结果对账。旧报价不能替代确认。
## 中断：落账前先记 pending（带副本预期）；同号重试先对账：全等于预期 = 已落账补回执；仓库、余额、货格都没动 = 没写、照常；其余 = 待核不再买。
## dispatch116：待核时同一单子（同摊同货 / 同一散货格）换号也不能重买（[constant X_HELD]），只由开发工具 [method resolve] 裁决。
## 补件（acceptance 四线 #1986）：别的货照现有资格重新报价照常买；但若某笔待核的扣款本身确认不了（余额既非买前也非买后），
## 共享余额不可确认，任何新单都不再扣（[constant X_FUNDS_HELD]），裁决后放开。
## 购买不问 camp.barter（付费换货），不碰仓库卖出与地图商店。
class_name Mod110Purchase
extends RefCounted

const PREFIX := "mod110:"
const X_OFF := "off"
const X_BAD := "bad_line"
const X_REFUSED := "refused"         # 原规则不让买（卖掉了 / 不在本级货单 / 钱不够 / 仓库放不下），后接原话
const X_STALE := "stale"
const X_DONE := "done"
const X_MISMATCH := "mismatch"
const X_NO_RID := "no_request"
const X_PENDING := "pending"
const X_CHECK := "check"
const X_HELD := "held"               # 同一单子有一笔待核：换号也拦
const X_FUNDS_HELD := "funds_held"   # 别的单子有一笔待核、且那笔的扣款本身确认不了：共享余额不可确认，任何新单都不再扣
const X_VERDICT := "verdict"

const BLOCKED := [
	{"at": "GameFlow.buy_listed / buy_listed_n / buy_market", "need": "buy at once with no quote, version or request id; the host must call Mod110Purchase.quote then confirm"},
	{"at": "Mod05CampHost", "need": "has buy_listed only (no buy_market / buy_listed_n); MOD-110 asks market.buy on the host then calls the GameFlow entry"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "buys": {}}


static func _copy(flow: GameFlow) -> MetaState:
	return MetaState.from_dict(flow.meta.to_dict(), flow.items, flow.meta.rules, flow.tech_defs)


## 仓库版本：仓库、包架与下一个 UID
static func store_ver(meta: MetaState) -> String:
	var d := meta.to_dict()
	return "%s:%s" % [hash(JSON.stringify(meta.warehouse.to_dict())), hash(JSON.stringify([meta.rack.to_save(), d.get("next_uid", 0)]))]


static func _stall_ver(flow: GameFlow, line: Dictionary) -> String:
	var meta := flow.meta
	if String(line.get("kind", "")) == "loose":
		var i := int(line.get("slot", -1))
		var cell: Variant = meta.market_stock[i] if i >= 0 and i < meta.market_stock.size() else {}
		return "loose:%d:%s" % [meta.market_seed, JSON.stringify(cell)]
	var st := Market.stall(StringName(String(line.get("stall", ""))))
	return "listed:%d:%s" % [Market.level(meta), hash(JSON.stringify(Market.catalogue(flow.market(), flow.items, st, Market.level(meta))))]


## 新进来的几件：{uid, def, where: warehouse|rack, page, at, rot | index}
static func _new_items(before: Dictionary, meta: MetaState) -> Array:
	var out: Array = []
	for raw in meta.warehouse.items():
		var inst := raw as ItemInstance
		if not before.has(inst.uid):
			out.append({"uid": inst.uid, "def": String(inst.def.id), "where": "warehouse", "page": meta.warehouse.page_of(inst.uid), "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation})
	for raw in meta.rack.items():
		var inst := raw as ItemInstance
		if not before.has(inst.uid):
			out.append({"uid": inst.uid, "def": String(inst.def.id), "where": "rack", "index": meta.rack.index_of(inst.uid)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	return out


static func _uids(meta: MetaState) -> Dictionary:
	var out := {}
	for raw in meta.warehouse.items():
		out[(raw as ItemInstance).uid] = true
	for raw in meta.rack.items():
		out[(raw as ItemInstance).uid] = true
	return out


## 原规则在 [param m] 上买一次。返回 {why（原话，空 = 买了）, got（件数）}
static func _buy(m: MetaState, flow: GameFlow, line: Dictionary) -> Dictionary:
	var rules := flow.market()
	if String(line["kind"]) == "loose":
		var i := int(line["slot"])
		var why := Market.can_buy(m, rules, flow.items, i)
		if why == "" and Market.buy(m, rules, flow.items, i) == null:
			why = UiText.t("market.full")
		return {"why": why, "got": 1 if why == "" else 0}
	var st := Market.stall(StringName(String(line["stall"])))
	var id := StringName(String(line["id"]))
	var n := int(line.get("n", 1))
	var why2 := Market.can_buy_listed(m, rules, flow.items, st, id)
	if why2 != "":
		return {"why": why2, "got": 0}
	if n <= 1:
		if Market.buy_listed(m, rules, flow.items, st, id) == null:
			return {"why": UiText.t("market.full"), "got": 0}
		return {"why": "", "got": 1}
	var got := Market.buy_listed_n(m, rules, flow.items, st, id, n)
	return {"why": "" if got > 0 else UiText.t("market.full"), "got": got}


static func _line_ok(line: Variant) -> bool:
	if not (line is Dictionary):
		return false
	match String((line as Dictionary).get("kind", "")):
		"loose":
			return (line as Dictionary).has("slot")
		"listed":
			return Market.stall(StringName(String(line.get("stall", "")))) != null and String(line.get("id", "")) != "" and int(line.get("n", 1)) >= 1
	return false


static func _gate(flow: GameFlow, cfg: Mod110Config) -> String:
	if not cfg.on():
		return PREFIX + X_OFF + ":" + cfg.why_off()
	var r := Mod05CampHost.new(flow, cfg.s05).ask("market.buy")
	return "" if bool(r["ok"]) else PREFIX + X_OFF + ":" + String(r["why"])


## 只读报价。返回 {ok, why, line, def, price, n, got, funds, funds_after, items（副本里新进来的）, stock_after, ticket}
static func quote(flow: GameFlow, cfg: Mod110Config, line: Variant) -> Dictionary:
	var out := {"ok": false, "why": "", "line": line, "ticket": {}}
	var g := _gate(flow, cfg)
	if g != "":
		out["why"] = g
		return out
	if not _line_ok(line):
		out["why"] = PREFIX + X_BAD
		return out
	var m := _copy(flow)
	var before := _uids(m)
	var r := _buy(m, flow, line)
	if String(r["why"]) != "":
		out["why"] = PREFIX + X_REFUSED + ":" + String(r["why"])
		return out
	var def := Market.def_at(flow.meta, flow.items, int(line["slot"])) if String(line["kind"]) == "loose" else flow.items.get_def(StringName(String(line["id"])))
	out["def"] = String(def.id)
	out["price"] = Market.price_of(flow.market(), def)
	out["got"] = int(r["got"])
	out["funds"] = flow.meta.funds
	out["funds_after"] = m.funds
	out["items"] = _new_items(before, m)
	out["stock_after"] = JSON.stringify(m.market_stock)
	out["ok"] = true
	out["ticket"] = {"line": (line as Dictionary).duplicate(true), "stall_ver": _stall_ver(flow, line), "store_ver": store_ver(flow.meta), "funds": flow.meta.funds,
		"def": out["def"], "price": out["price"], "got": out["got"], "funds_after": out["funds_after"], "items": out["items"], "stock_after": out["stock_after"]}
	return out


static func _same(a: Dictionary, b: Dictionary) -> bool:
	for k in ["stall_ver", "store_ver", "def", "stock_after"]:
		if String(a.get(k, "")) != String(b.get(k, "?")):
			return false
	for k in ["funds", "price", "got", "funds_after"]:
		if int(a.get(k, -1)) != int(b.get(k, -2)):
			return false
	return JSON.stringify(a.get("items", [])) == JSON.stringify(b.get("items", [])) and JSON.stringify(a.get("line", {})) == JSON.stringify(b.get("line", {}))


## 真实存档对上副本预期（新件、余额、货格）
static func _landed(meta: MetaState, job: Dictionary) -> bool:
	var now := _uids(meta)
	for it in job["items"]:
		if not now.has(int(it["uid"])):
			return false
	return meta.funds == int(job["funds_after"]) and JSON.stringify(meta.market_stock) == String(job["stock_after"])


static func _untouched(meta: MetaState, job: Dictionary) -> bool:
	return store_ver(meta) == String(job["store_ver"]) and meta.funds == int(job["funds"]) and JSON.stringify(meta.market_stock) == String(job["stock_before"])


## 对账一笔 pending：landed → done（recovered）；没动 → 删掉；其余 → check。返回新状态（删掉 = "gone"）
static func _settle(meta: MetaState, buys: Dictionary, rid: String) -> String:
	var was: Dictionary = buys[rid]
	if String(was["state"]) != "pending":
		return String(was["state"])
	if _landed(meta, was):
		was["state"] = "done"
		was["recovered"] = true
		return "done"
	if not _untouched(meta, was):
		was["state"] = "check"
		was["funds_doubt"] = funds_doubt(meta, was)
		return "check"
	buys.erase(rid)
	return "gone"


static func _same_line(a: Variant, b: Variant) -> bool:
	if not (a is Dictionary and b is Dictionary):
		return false
	var x: Dictionary = a
	var y: Dictionary = b
	if String(x.get("kind", "")) != String(y.get("kind", "")):
		return false
	if String(x.get("kind", "")) == "loose":
		return int(x.get("slot", -1)) == int(y.get("slot", -2))
	return String(x.get("stall", "")) == String(y.get("stall", "")) and String(x.get("id", "")) == String(y.get("id", ""))


## 待核这一刻扣没扣确认不了：余额既不是买前也不是预期买后（只看余额；货列不同不影响这一条）
static func funds_doubt(meta: MetaState, job: Dictionary) -> bool:
	return meta.funds != int(job.get("funds", -1)) and meta.funds != int(job.get("funds_after", -1))


## 别的号里有没有拦这一单的待核（pending 先对账）：同一单子（同摊同货 / 同一散货格）的待核 = held；
## 别的单子的待核且扣款确认不了 = funds_held（补件：共享余额不可确认，不能继续扣）。没有 = {}
static func held_by(meta: MetaState, book: Dictionary, rid: String, line: Variant) -> Dictionary:
	var buys: Dictionary = book["buys"]
	var funds_hold := {}
	for other in buys.keys():
		if String(other) == rid:
			continue
		var same := _same_line((buys[other] as Dictionary).get("line", {}), line)
		if _settle(meta, buys, String(other)) != "check":
			continue
		var job: Dictionary = buys[other]
		if same:
			var out := job.duplicate()
			out["hold"] = X_HELD
			return out
		if bool(job.get("funds_doubt", false)) and funds_hold.is_empty():
			funds_hold = job.duplicate()
			funds_hold["hold"] = X_FUNDS_HELD
	return funds_hold


## 开发工具裁决一笔待核（玩家端不给选择）：landed → done；unwritten → 删掉（可重报）
static func resolve(book: Dictionary, rid: String, verdict: String, note: String = "") -> String:
	var buys: Dictionary = book["buys"]
	if not buys.has(rid) or String((buys[rid] as Dictionary).get("state", "")) != "check":
		return PREFIX + X_VERDICT
	match verdict:
		"landed":
			buys[rid]["state"] = "done"
			buys[rid]["resolved"] = note if note != "" else "dev"
		"unwritten":
			buys.erase(rid)
		_:
			return PREFIX + X_VERDICT
	return ""


## 确认。opts：{stop: before | after}（测试：记了 pending 后、调原服务前 / 调了原服务、写结论前断）
static func confirm(flow: GameFlow, cfg: Mod110Config, book: Dictionary, ticket: Dictionary, rid: String, opts: Dictionary = {}) -> Dictionary:
	var meta := flow.meta
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var buys: Dictionary = book["buys"]
	if buys.has(rid):
		var was: Dictionary = buys[rid]
		if not _same(was, ticket):
			return {"why": PREFIX + X_MISMATCH, "receipt": was.duplicate(true)}
		match String(was["state"]):
			"done":
				return {"why": PREFIX + X_DONE, "receipt": was.duplicate(true)}
			"check":
				return {"why": PREFIX + X_CHECK, "receipt": was.duplicate(true)}
		match _settle(meta, buys, rid):
			"done":
				return {"why": "", "receipt": was.duplicate(true)}
			"check":
				return {"why": PREFIX + X_CHECK, "receipt": was.duplicate(true)}
		# 明确没写：照常确认
	var held := held_by(meta, book, rid, ticket.get("line", {}))
	if not held.is_empty():
		return {"why": PREFIX + String(held["hold"]), "receipt": held.duplicate(true)}
	var now := quote(flow, cfg, ticket.get("line", {}))
	if not bool(now["ok"]):
		return {"why": now["why"], "quote": now}
	if not _same(now["ticket"], ticket):
		return {"why": PREFIX + X_STALE, "quote": now}
	var job: Dictionary = (now["ticket"] as Dictionary).duplicate(true)
	job["state"] = "pending"
	job["stock_before"] = JSON.stringify(meta.market_stock)
	buys[rid] = job
	if String(opts.get("stop", "")) == "before":
		return {"why": PREFIX + X_PENDING, "receipt": job.duplicate(true)}
	var line: Dictionary = job["line"]
	var why := ""
	if String(line["kind"]) == "loose":
		why = flow.buy_market(int(line["slot"]))
	elif int(line.get("n", 1)) <= 1:
		why = Mod05CampHost.new(flow, cfg.s05).buy_listed(StringName(String(line["stall"])), StringName(String(line["id"])))
	else:
		why = "" if flow.buy_listed_n(StringName(String(line["stall"])), StringName(String(line["id"])), int(line["n"])) > 0 else UiText.t("market.full")
	if String(opts.get("stop", "")) == "after":
		return {"why": PREFIX + X_PENDING, "receipt": job.duplicate(true)}
	if why != "":
		if _untouched(meta, job):
			buys.erase(rid)
			return {"why": PREFIX + X_REFUSED + ":" + why}
		job["state"] = "check"
		job["funds_doubt"] = funds_doubt(meta, job)
		return {"why": PREFIX + X_CHECK, "receipt": job.duplicate(true)}
	if not _landed(meta, job):
		job["state"] = "check"
		job["funds_doubt"] = funds_doubt(meta, job)
		return {"why": PREFIX + X_CHECK, "receipt": job.duplicate(true)}
	job["state"] = "done"
	job["recovered"] = false
	return {"why": "", "receipt": job.duplicate(true)}


## 只读估价（关集市照算）
static func estimate(flow: GameFlow, def: ItemDef) -> int:
	return Market.price_of(flow.market(), def)
