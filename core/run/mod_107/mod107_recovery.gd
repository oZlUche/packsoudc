## MOD-107 集市刷新中断后的账实核对（真实 GameFlow / Market 经 MOD-05 宿主；开关、报价沿用 MOD-99，不改 MOD-99、Market 与 GameFlow）。
## MOD-99 的 settle_pending 只看种子前进，认不出「免费补货先发生」「同种子不同货列」「余额另变」。本层给付费换货与返营补货各一条独立恢复路：
## 提交前按 {存档, 种类, 请求号 | 趟号} 记一条账，带费用、报价时的摊位版本、提交前摘要，和在副本上照原规则算出的提交后摘要（预期）。
## 摘要 = {种子, 付费次数, 货列（每格 id / 卖没卖 / 锁没锁）, 锁位, 余额}。恢复 recover 拿真实集市对账：
## - 全等于预期 = 已落账（补回执，不再扣）；
## - 种子、次数、货列、余额都等于提交前 = 明确没写（丢掉这条，可重试）；付费换货货列没动但余额另变 = 排除不了扣费，待核（dispatch116）；
## - 其余（别的换货先发生、同种子不同货列、货列对上但余额另变）= 待核（check），以后同号一律拒，不再扣款、不再抽；
##   同一存档有任何待核（付费换货或返营补货）时，新的付费换货换号也拦下（[constant X_HELD]），直到开发工具 [method resolve] 裁决；
##   返营免费补货按趟号去重，独立进行，不被待核拦、也不冲销旧待核。
## 账本 book = {v, ops: {"存档|种类|号": 条目}}；条目 state ∈ pending | done | skipped | check。
class_name Mod107Recovery
extends RefCounted

const PREFIX := "mod107:"
const X_DONE := "done"
const X_SKIPPED := "skipped"
const X_MISMATCH := "mismatch"
const X_CHECK := "check"             # 待核：不扣、不抽
const X_PENDING := "pending"         # 测试注入的中断
const X_NO_ID := "no_id"
const X_NO_SAVE := "no_save"
const X_PREDICT := "predict"         # 副本算不出（级数对不上），不提交
const X_HELD := "held"               # 同存档有待核：新的付费换货换号也拦，不扣不抽
const X_VERDICT := "verdict"         # resolve 的裁决不认识 / 那条不是待核

const LANDED := "landed"
const UNWRITTEN := "unwritten"
const CHECK := "check"
const NONE := "none"

const BLOCKED := [
	{"at": "Mod99Market.settle_pending", "need": "treats any seed advance as landed; the host must call Mod107Recovery.recover / recover_all instead"},
	{"at": "GameFlow.refresh_market / after_run_market", "need": "leave no transaction record; Mod107 writes the op (with the predicted digest) before calling them, and the host must save mod107 first"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "ops": {}}


static func key(save: String, kind: String, id: String) -> String:
	return "%s|%s|%s" % [save, kind, id]


## 摘要：货列逐格、锁位、种子、次数、余额
static func digest(meta: MetaState) -> Dictionary:
	var locks: Array = []
	for i in meta.market_stock.size():
		if bool(meta.market_stock[i].get("locked", false)):
			locks.append(i)
	return {"seed": meta.market_seed, "refreshes": meta.market_refreshes, "stock": JSON.stringify(meta.market_stock), "locks": locks, "funds": meta.funds}


static func _market_eq(a: Dictionary, b: Dictionary) -> bool:
	return int(a["seed"]) == int(b["seed"]) and int(a["refreshes"]) == int(b["refreshes"]) and String(a["stock"]) == String(b["stock"])


## 照原规则在副本上算提交后的摘要（不碰真实存档）。kind = paid | run。算不出 = {}
static func predict(flow: GameFlow, kind: String) -> Dictionary:
	var m := MetaState.new()
	m.facility_levels = flow.meta.facility_levels.duplicate(true)
	m.market_stock = flow.meta.market_stock.duplicate(true)
	m.market_seed = flow.meta.market_seed
	m.market_refreshes = flow.meta.market_refreshes
	m.funds = flow.meta.funds
	if Market.level(m) != Market.level(flow.meta):
		return {}
	if kind == "paid":
		if not Market.refresh(m, flow.market(), flow.items, BagPool.standard()):
			return {}
	else:
		m.market_refreshes = 0
		Market.restock(m, flow.market(), flow.items, BagPool.standard())
	return digest(m)


## 拿真实集市对账一条（不扣、不抽）。返回 landed | unwritten | check | none（没有这条 / 不是 pending）
static func classify(meta: MetaState, op: Dictionary) -> String:
	if String(op.get("state", "")) != "pending":
		return NONE
	if not (op.get("before") is Dictionary) or not (op.get("expect") is Dictionary) or (op["expect"] as Dictionary).is_empty():
		return CHECK     # 旧记录信息不足：不误补成功
	var now := digest(meta)
	if _market_eq(now, op["expect"]):
		return LANDED if int(now["funds"]) == int(op["expect"]["funds"]) else CHECK
	if _market_eq(now, op["before"]):
		# 付费换货：货列没动不足以证明没扣（dispatch116），余额也得等于提交前
		if int(op.get("cost", 0)) > 0 and int(now["funds"]) != int((op["before"] as Dictionary).get("funds", now["funds"])):
			return CHECK
		return UNWRITTEN
	return CHECK


## 独立恢复接口：对账一条并落结论。landed → done（recovered）；unwritten → 删掉（可重试）；check → 待核
static func recover(flow: GameFlow, book: Dictionary, save: String, kind: String, id: String) -> String:
	var k := key(save, kind, id)
	var ops: Dictionary = book["ops"]
	if not ops.has(k):
		return NONE
	var op: Dictionary = ops[k]
	var c := classify(flow.meta, op)
	match c:
		LANDED:
			op["state"] = "done"
			op["after"] = digest(flow.meta)
			op["recovered"] = true
		UNWRITTEN:
			ops.erase(k)
		CHECK:
			op["state"] = "check"
			op["seen"] = digest(flow.meta)
	return c


## 这份存档所有 pending 一起对账。返回 {键: 结论}
static func recover_all(flow: GameFlow, book: Dictionary, save: String) -> Dictionary:
	var out := {}
	for k in (book["ops"] as Dictionary).keys():
		var op: Dictionary = book["ops"][k]
		if String(op.get("save", "")) == save and String(op.get("state", "")) == "pending":
			out[k] = recover(flow, book, save, String(op["kind"]), String(op["id"]))
	return out


static func _replay(op: Dictionary, same: bool) -> Dictionary:
	var st := String(op["state"])
	if not same:
		return {"why": PREFIX + X_MISMATCH, "op": op.duplicate(true)}
	if st == "check":
		return {"why": PREFIX + X_CHECK, "op": op.duplicate(true)}
	return {"why": PREFIX + (X_SKIPPED if st == "skipped" else X_DONE), "op": op.duplicate(true)}


## 付费换货。[param ticket] = Mod99Market.quote 给的 {ver, cost}。opts：{stop: before | after}（测试：调原服务前 / 后、写结论前断）
static func pay(flow: GameFlow, cfg: Mod99Config, book: Dictionary, save: String, ticket: Dictionary, rid: String, opts: Dictionary = {}) -> Dictionary:
	if save == "":
		return {"why": PREFIX + X_NO_SAVE}
	if rid == "":
		return {"why": PREFIX + X_NO_ID}
	var k := key(save, "paid", rid)
	var ops: Dictionary = book["ops"]
	if ops.has(k):
		var was: Dictionary = ops[k]
		var same := String(was["ver"]) == String(ticket.get("ver", "")) and int(was["cost"]) == int(ticket.get("cost", -1))
		if same and String(was["state"]) == "pending":
			var c := recover(flow, book, save, "paid", rid)
			if c != UNWRITTEN:
				return _replay(ops[k], true)
		else:
			return _replay(was, same)
	var held := held_by(flow, book, save, rid)
	if not held.is_empty():
		return {"why": PREFIX + X_HELD, "op": held.duplicate(true)}
	var q := Mod99Market.quote(flow, cfg)
	var why := String(q["why"]).replace(Mod99Market.PREFIX, PREFIX)
	if why == "" and String(ticket.get("ver", "")) != String(q["ver"]):
		why = PREFIX + Mod99Market.X_STALE
	if why == "" and int(ticket.get("cost", -1)) != int(q["cost"]):
		why = PREFIX + Mod99Market.X_PRICE
	if why != "":
		return {"why": why, "quote": q}
	var expect := predict(flow, "paid")
	if expect.is_empty():
		return {"why": PREFIX + X_PREDICT}
	var op := {"save": save, "kind": "paid", "id": rid, "state": "pending", "cost": int(q["cost"]), "ver": String(q["ver"]), "before": digest(flow.meta), "expect": expect}
	ops[k] = op
	if String(opts.get("stop", "")) == "before":
		return {"why": PREFIX + X_PENDING, "op": op.duplicate(true)}
	var got := Mod05CampHost.new(flow, cfg.s05).refresh_market()
	if String(opts.get("stop", "")) == "after":
		return {"why": PREFIX + X_PENDING, "op": op.duplicate(true)}
	if got != "":
		var c2 := recover(flow, book, save, "paid", rid)     # 原服务拒了：多半没写；对不上就待核
		return {"why": got if c2 == UNWRITTEN else PREFIX + X_CHECK, "op": (ops.get(k, {}) as Dictionary).duplicate(true)}
	return _finish(flow, book, k)


## 同存档别的条目里有没有待核（付费换货或返营补货都算；pending 先对账）。有 = 那一条；没有 = {}
## 补件（acceptance 四线 #1979）：同档待核期间一律拦新的付费刷新，换号、换种类都绕不过
static func held_by(flow: GameFlow, book: Dictionary, save: String, rid: String) -> Dictionary:
	var ops: Dictionary = book["ops"]
	var own := key(save, "paid", rid)
	for k in ops.keys():
		var op: Dictionary = ops[k]
		if String(op.get("save", "")) != save or k == own:
			continue
		if String(op.get("state", "")) == "pending":
			recover(flow, book, save, String(op.get("kind", "")), String(op["id"]))
		if ops.has(k) and String((ops[k] as Dictionary).get("state", "")) == "check":
			return ops[k]
	return {}


## 同存档现有的待核键（只读，不对账、不改）
static func checks(book: Dictionary, save: String) -> Array:
	var out: Array = []
	for k in (book["ops"] as Dictionary).keys():
		var op: Dictionary = book["ops"][k]
		if String(op.get("save", "")) == save and String(op.get("state", "")) == "check":
			out.append(k)
	out.sort()
	return out


## 开发工具裁决一条待核（玩家端不给选择）：landed → done；unwritten → 删掉（可重报）。返回 "" 或 [constant X_VERDICT]
static func resolve(book: Dictionary, save: String, kind: String, id: String, verdict: String, note: String = "") -> String:
	var k := key(save, kind, id)
	var ops: Dictionary = book["ops"]
	if not ops.has(k) or String((ops[k] as Dictionary).get("state", "")) != "check":
		return PREFIX + X_VERDICT
	match verdict:
		LANDED:
			ops[k]["state"] = "done"
			ops[k]["resolved"] = note if note != "" else "dev"
		UNWRITTEN:
			ops.erase(k)
		_:
			return PREFIX + X_VERDICT
	return ""


static func _finish(flow: GameFlow, book: Dictionary, k: String) -> Dictionary:
	var op: Dictionary = book["ops"][k]
	var now := digest(flow.meta)
	if _market_eq(now, op["expect"]) and int(now["funds"]) == int(op["expect"]["funds"]):
		op["state"] = "done"
		op["after"] = now
		op["recovered"] = false
		return {"why": "", "op": op.duplicate(true)}
	op["state"] = "check"
	op["seen"] = now
	return {"why": PREFIX + X_CHECK, "op": op.duplicate(true)}


## 返营免费补货（按实际趟号一次）。关项那一趟记 skipped，以后开回来也不追抽。opts 同 pay
static func after_run(flow: GameFlow, cfg: Mod99Config, book: Dictionary, save: String, run_id: String, opts: Dictionary = {}) -> Dictionary:
	if save == "":
		return {"why": PREFIX + X_NO_SAVE}
	if run_id == "":
		return {"why": PREFIX + X_NO_ID}
	var k := key(save, "run", run_id)
	var ops: Dictionary = book["ops"]
	# 补件（#1979）：返营免费补货独立于付费待核 —— 不被它拦、也不冲销它（待核条目一字不动）；
	# 补货会改货列，所以先把同档别的 pending 对上账，免得已落账的付费换货被补货盖成待核
	for k2 in ops.keys():
		var o2: Dictionary = ops[k2]
		if k2 != k and String(o2.get("save", "")) == save and String(o2.get("state", "")) == "pending":
			recover(flow, book, save, String(o2.get("kind", "")), String(o2["id"]))
	if ops.has(k):
		if String(ops[k]["state"]) == "pending":
			if recover(flow, book, save, "run", run_id) != UNWRITTEN:
				return _replay(ops[k], true)
		else:
			return _replay(ops[k], true)
	var off := "" if cfg.on(Mod99Keys.RESTOCK) else PREFIX + Mod99Market.X_OFF + ":" + cfg.why_off(Mod99Keys.RESTOCK)
	if off == "":
		var r := Mod05CampRules.allow(cfg.s05, "barter.after_run", {"facility_open": flow.facility_open(&"market")})
		if not bool(r["ok"]):
			off = Mod05CampHost.refused(r)
	if off != "":
		ops[k] = {"save": save, "kind": "run", "id": run_id, "state": "skipped", "why": off, "cost": 0, "ver": "", "before": digest(flow.meta)}
		return {"why": "", "ran": false, "op": (ops[k] as Dictionary).duplicate(true)}
	var expect := predict(flow, "run")
	if expect.is_empty():
		return {"why": PREFIX + X_PREDICT}
	var op := {"save": save, "kind": "run", "id": run_id, "state": "pending", "cost": 0, "ver": Mod99Market.ver(flow.meta), "before": digest(flow.meta), "expect": expect}
	ops[k] = op
	if String(opts.get("stop", "")) == "before":
		return {"why": PREFIX + X_PENDING, "op": op.duplicate(true)}
	var ran := Mod05CampHost.new(flow, cfg.s05).after_run_market()
	if String(opts.get("stop", "")) == "after":
		return {"why": PREFIX + X_PENDING, "op": op.duplicate(true)}
	if not ran:
		var c := recover(flow, book, save, "run", run_id)
		return {"why": PREFIX + (X_CHECK if c != UNWRITTEN else Mod99Market.X_OFF), "ran": false}
	var out := _finish(flow, book, k)
	out["ran"] = out["why"] == ""
	return out


## 把 MOD-99 的回执本读进来（旧记录）：付费、补过的趟 = done（legacy，没有摘要）；跳过的趟 = skipped；
## 未结清的 pending 没有预期摘要 = 待核（不误补成功）
static func import_mod99(book99: Dictionary, save: String) -> Dictionary:
	var b := new_book()
	for rid in book99.get("paid", {}):
		var r: Dictionary = book99["paid"][rid]
		b["ops"][key(save, "paid", String(rid))] = {"save": save, "kind": "paid", "id": String(rid), "state": "done", "cost": int(r.get("cost", 0)), "ver": String(r.get("ver_before", "")), "legacy": true}
	for run in book99.get("runs", {}):
		var r: Dictionary = book99["runs"][run]
		var ran := bool(r.get("ran", false))
		b["ops"][key(save, "run", String(run))] = {"save": save, "kind": "run", "id": String(run), "state": "done" if ran else "skipped", "why": String(r.get("why", "")), "cost": 0, "ver": "", "legacy": true}
	var p: Dictionary = book99.get("pending", {})
	if not p.is_empty():
		var kind := "paid" if String(p.get("kind", "")) == "paid" else "run"
		var id := String(p.get("rid", "")) if kind == "paid" else String(p.get("run", ""))
		b["ops"][key(save, kind, id)] = {"save": save, "kind": kind, "id": id, "state": "check", "cost": int(p.get("cost", 0)), "ver": String(p.get("ver", "")), "legacy": true, "why": "legacy_pending"}
	return b
