## MOD-84：返程一批落地前的整批换（07S1）与单件拆（07S3）分开管（套在 L2-08 原演练 + MOD-69 上）。
##
## [method eff]（只读）：两项各自 {held, on, why, use}；use = 持牌且本键开。
## [method quote]（只读，不动任何随机流）：等选的那一批的报价 {n, ver（批次版本）, uids（原 UID 集）, swap {id, why},
## split {uid: {id, pair, price, sum}}, keep}；战中暂存的批 = why held，不报价。
## 提交（[method swap] / [method split] / [method keep]）带报价回执：批号、版本、原 UID 集与目标（换来的那件 / 拆的那件与两件白）；
## 依次核：同号重发 → 原回执；这批不在等选（已结清 = settled，别的批 = no_pending）；版本或 UID 集变了 = stale；本项没开 = 本键原因；
## 目标与此刻的原报价不一致 = target。都过了才调原 swap_batch / split_item / keep_batch：换、拆、留三者互斥，结清后共用一次落地。
## 关一项：这一项不报价、不能提交，另一项照常；两项都关时旧的待选仍能 keep。
## 会生出待选的动作（[method step] / [method walk_to] / [method walk_on] / [method again] / [method end_encounter]）：原 _hit / end_encounter
## 用持牌决定要不要停下等选；本层在一次调用期间把没开的那张牌从持牌里暂时拿出、调用一结束放回原位（[constant BLOCKED]），
## 所以关掉的牌不会让一批停下等选；战中暂存的批仍等遭遇结束再看。
class_name Mod84Exchange
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")

const X_STALE := "stale"
const X_SETTLED := "settled"
const X_TARGET := "target"
const X_HELD := "held"

const BLOCKED := [
	{"at": "P07ScavengerReturnPractice._can_choose / swap_batch / split_item check holds(07S1 / 07S3) directly (core/run/faith/p07_scavenger_return_practice.gd)",
		"need": "a choice gate: _can_choose, swap_offer and split_offers ask Mod84Exchange.eff(p, cfg) per card; until then Mod84Exchange takes the card that is off out of picks for the one call and puts it back at the same index"},
]


static func new_book() -> Dictionary:
	return {"reqs": {}}


static func eff(p: P07ScavengerReturnPractice, cfg: Mod84Config) -> Dictionary:
	var out := {}
	for key in Mod84Keys.ORDER:
		var held := p.holds(Mod84Keys.card(key))
		var why := ""
		if not held:
			why = "not_held"
		elif not cfg.on(key):
			why = cfg.why_off(key)
		out[String(key)] = {"held": held, "on": cfg.on(key), "why": why, "use": why == ""}
	return out


## 批次版本：章 : 批号 : 状态 : 选择 : UID 集
static func version(p: P07ScavengerReturnPractice, n: int) -> String:
	var b := p.batch(n)
	if b.is_empty():
		return ""
	var us: Array = []
	for u in b["uids"]:
		us.append(str(int(u)))
	return "%d:%d:%s:%s:%s" % [int(b["chapter"]), n, String(b["state"]), String(b.get("choice", "")), ",".join(us)]


static func _uids(p: P07ScavengerReturnPractice, n: int) -> Array:
	var out: Array = []
	for u in p.batch(n).get("uids", []):
		out.append(int(u))
	return out


static func _waiting(p: P07ScavengerReturnPractice) -> int:
	var w := p.pending()
	return int(w["batch"]) if String(w.get("kind", "")) == "batch" else -1


static func _sell(id: String) -> int:
	return R.sell_of(M.items().get_def(StringName(id)), M.econ())


## 报价（[param n] 缺省 = 正在等选的批）
static func quote(p: P07ScavengerReturnPractice, cfg: Mod84Config, n: int = -1) -> Dictionary:
	var e := eff(p, cfg)
	var w := _waiting(p)
	if n < 0:
		n = w
	var b := p.batch(n)
	if b.is_empty():
		return {"why": P07ScavengerReturnPractice.X_NO_PENDING, "eff": e}
	if n != w:
		var held := String(b["state"]) == "held"
		return {"why": X_HELD if held else (X_SETTLED if String(b.get("choice", "")) != "" or String(b["state"]) == "landed" else P07ScavengerReturnPractice.X_NO_PENDING), "n": n, "eff": e}
	var sw := {"id": "", "why": String(e[String(Mod84Keys.SWAP)]["why"])}
	if bool(e[String(Mod84Keys.SWAP)]["use"]):
		sw["id"] = p.swap_offer(n)
		sw["why"] = "" if sw["id"] != "" else P07ScavengerReturnPractice.X_NO_SWAP
	var sp := {}
	var sp_why := String(e[String(Mod84Keys.SPLIT)]["why"])
	if bool(e[String(Mod84Keys.SPLIT)]["use"]):
		var offers := p.split_offers(n)
		for u in offers:
			var row: Dictionary = p.record["trace"][str(int(u))]
			var pair: Array = offers[u]
			sp[int(u)] = {"id": String(row["id"]), "pair": pair.duplicate(), "price": _sell(String(row["id"])), "sum": _sell(String(pair[0])) + _sell(String(pair[1]))}
		sp_why = "" if not sp.is_empty() else P07ScavengerReturnPractice.X_NO_SPLIT
	return {"why": "", "n": n, "ver": version(p, n), "uids": _uids(p, n), "swap": sw, "split": sp, "split_why": sp_why, "keep": true, "eff": e}


## 回执的共同检查；"" = 可以提交
static func _check(p: P07ScavengerReturnPractice, ticket: Dictionary) -> String:
	var n := int(ticket.get("n", -1))
	var b := p.batch(n)
	if b.is_empty():
		return P07ScavengerReturnPractice.X_NO_PENDING
	if _waiting(p) != n:
		return X_SETTLED if String(b.get("choice", "")) != "" else P07ScavengerReturnPractice.X_NO_PENDING
	if String(ticket.get("ver", "")) != version(p, n):
		return X_STALE
	var want: Array = []
	for u in ticket.get("uids", []):
		want.append(int(u))
	if want != _uids(p, n):
		return X_STALE
	return ""


static func _done(book: Dictionary, ticket: Dictionary, out: Dictionary) -> Dictionary:
	var rid := String(ticket.get("rid", ""))
	if rid != "":
		(book["reqs"] as Dictionary)[rid] = out.duplicate(true)
	return out


static func _replay(book: Dictionary, ticket: Dictionary) -> Dictionary:
	var rid := String(ticket.get("rid", ""))
	if rid != "" and (book["reqs"] as Dictionary).has(rid):
		var old: Dictionary = (book["reqs"][rid] as Dictionary).duplicate(true)
		old["replay"] = true
		return old
	return {}


## 整批换：回执 {n, ver, uids, id（报价里换来的那件）, rid?}
static func swap(p: P07ScavengerReturnPractice, cfg: Mod84Config, book: Dictionary, ticket: Dictionary) -> Dictionary:
	var old := _replay(book, ticket)
	if not old.is_empty():
		return old
	var why := _check(p, ticket)
	var e := eff(p, cfg)
	if why == "" and not bool(e[String(Mod84Keys.SWAP)]["use"]):
		why = String(e[String(Mod84Keys.SWAP)]["why"])
	if why == "" and String(ticket.get("id", "")) != p.swap_offer(int(ticket["n"])):
		why = X_TARGET
	if why != "":
		return {"why": why, "act": "swap"}
	var gave := _uids(p, int(ticket["n"]))
	var r := p.swap_batch()
	r["act"] = "swap"
	r["gave"] = gave
	return _done(book, ticket, r)


## 单件拆：回执 {n, ver, uids, uid（拆的那件）, pair（报价里的两件白）, rid?}
static func split(p: P07ScavengerReturnPractice, cfg: Mod84Config, book: Dictionary, ticket: Dictionary) -> Dictionary:
	var old := _replay(book, ticket)
	if not old.is_empty():
		return old
	var why := _check(p, ticket)
	var e := eff(p, cfg)
	if why == "" and not bool(e[String(Mod84Keys.SPLIT)]["use"]):
		why = String(e[String(Mod84Keys.SPLIT)]["why"])
	var u := int(ticket.get("uid", -1))
	if why == "":
		var offers := p.split_offers(int(ticket["n"]))
		if not offers.has(u) or (offers[u] as Array) != (ticket.get("pair", []) as Array):
			why = X_TARGET
	if why != "":
		return {"why": why, "act": "split"}
	var r := p.split_item(u)
	r["act"] = "split"
	r["gave"] = u
	return _done(book, ticket, r)


## 原样留下：回执 {n, ver, uids, rid?}；两项都关也能留
static func keep(p: P07ScavengerReturnPractice, _cfg: Mod84Config, book: Dictionary, ticket: Dictionary) -> Dictionary:
	var old := _replay(book, ticket)
	if not old.is_empty():
		return old
	var why := _check(p, ticket)
	if why != "":
		return {"why": why, "act": "keep"}
	var r := p.keep_batch()
	r["act"] = "keep"
	return _done(book, ticket, r)


## 报价直接转回执（宿主「按这个选」时用）
static func ticket_of(q: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var t := {"n": int(q.get("n", -1)), "ver": String(q.get("ver", "")), "uids": (q.get("uids", []) as Array).duplicate()}
	t.merge(extra, true)
	return t


static func _with(p: P07ScavengerReturnPractice, cfg: Mod84Config, act: Callable) -> Dictionary:
	var e := eff(p, cfg)
	var taken: Array = []
	for key in Mod84Keys.ORDER:
		var ek: Dictionary = e[String(key)]
		if bool(ek["held"]) and not bool(ek["use"]):
			for i in p.picks.size():
				if String((p.picks[i] as Dictionary).get("card", "")) == Mod84Keys.card(key):
					taken.append([i, p.picks[i]])
					break
	taken.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	for tk in taken:
		p.picks.remove_at(int(tk[0]))
	var out: Dictionary = act.call()
	taken.reverse()
	for tk in taken:
		p.picks.insert(int(tk[0]), tk[1])
	out["choice"] = quote(p, cfg)
	return out


static func step(p: P07ScavengerReturnPractice, cfg: Mod84Config, id: int, opts: Dictionary = {}) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return Mod69Gate.step(p, cfg.c19, id, opts))


static func walk_to(p: P07ScavengerReturnPractice, cfg: Mod84Config, to: int, stop: bool = true) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return Mod69Gate.walk_to(p, cfg.c19, to, stop))


static func walk_on(p: P07ScavengerReturnPractice, cfg: Mod84Config) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return Mod69Gate.walk_on(p, cfg.c19))


static func again(p: P07ScavengerReturnPractice, cfg: Mod84Config) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.again())


static func end_encounter(p: P07ScavengerReturnPractice, cfg: Mod84Config) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.end_encounter())
