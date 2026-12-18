## MOD-83：07P2 返程失手存份与命中兑现（套在 L2-08 原演练 + MOD-69 上），本层另记一本账。
##
## 资格（[method eff]，只读）：持 07P2 且本键开 = 照原规则存与兑；持牌而本键关 = 冻结：既存的存份原样留着，
## 这段时间的落空不累计、命中不兑现，重新打开后也不追补；未持 = 原规则本来就不管。
## 动作（[method step] / [method again] / [method pass_again] / [method end_encounter] / [method walk_to] / [method walk_on] /
## [method next_chapter]）走原演练真实路径（MOD-69 的 step、原 again / pass_again / end_encounter / next_chapter）。
## 本键关：原 _miss / _hit 直接看持牌，没有入口；本层在这一次调用期间把 07P2 那一行从持牌里暂时拿出、调用一结束放回原位
## （槽位、顺序、其它牌不变），判定流、批次流、存份流都是原演练自己的（[constant BLOCKED]）。
##
## 账（[method new_book]）：{trip, rows, keys, reqs}。每次动作后读原演练这一步新写的日志：miss / store / store_full /
## redeem / hit / empty，各记一行，键 = 趟@章@点@结果（最终判定才有 miss：07S2 再试之前的空不记）；同键再来记 dup、
## 不计。请求号 rid 重发 = 原回执，不再动；带戳 stamp 而戳已变 = stale，不动。
class_name Mod83Reserve
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")

const X_STALE := "stale"
const ACTS := ["miss", "store", "store_full", "redeem", "hit", "empty"]

const BLOCKED := [
	{"at": "P07ScavengerReturnPractice._miss / _hit check holds(07P2) directly (core/run/faith/p07_scavenger_return_practice.gd)",
		"need": "a reserve gate: _miss counts and _hit redeems only when Mod83Reserve.eff(p, cfg).on; until then Mod83Reserve takes the 07P2 row out of picks for the one call and puts it back at the same index"},
]


static func new_book(trip: String = "t1") -> Dictionary:
	return {"trip": trip, "rows": [], "keys": {}, "reqs": {}}


## {held, on（本键）, why（"" = 照原规则；not_held / 本键原因）, frozen（持牌而本键不开）}
static func eff(p: P07ScavengerReturnPractice, cfg: Mod83Config) -> Dictionary:
	var held := p.holds(K.P2)
	var why := ""
	if not held:
		why = "not_held"
	elif not cfg.on(Mod83Keys.RESERVE):
		why = cfg.why_off(Mod83Keys.RESERVE)
	return {"held": held, "on": cfg.on(Mod83Keys.RESERVE), "why": why, "frozen": held and why != ""}


## 页面戳：章 @ 日志条数（之后任何动作都让旧页 stale）
static func stamp(p: P07ScavengerReturnPractice) -> String:
	return "%d@%d" % [p.chapter(), (p.record["log"] as Array).size()]


## 只读视图：存份、本章计数与兑现、上限、账面合计、戳
static func look(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary) -> Dictionary:
	var p2: Dictionary = p.record["p2"]
	var c := str(p.chapter())
	var cnt := int((p2["count"] as Dictionary).get(c, 0))
	return {"eff": eff(p, cfg), "stored": int(p2["stored"]), "got": int(p2["got"]), "used": int(p2["used"]), "full": int(p2["full"]),
		"count": cnt, "to_next": int(R.NUMBERS["p2_misses"]) - cnt % int(R.NUMBERS["p2_misses"]),
		"redeemed": int((p2["redeemed"] as Dictionary).get(c, 0)), "cap_store": int(R.NUMBERS["p2_store"]), "cap_redeem": int(R.NUMBERS["p2_redeem"]),
		"whites": not ((p.pool.get(R.C_CRAFT, [[], []]) as Array)[0] as Array).is_empty(),
		"book": totals(book), "stamp": stamp(p)}


## 账面合计（只数 counted 行）：{miss, store, store_full, redeem, hit, empty, frozen_miss, frozen_hit, dup}
static func totals(book: Dictionary) -> Dictionary:
	var out := {"frozen_miss": 0, "frozen_hit": 0, "dup": 0}
	for a in ACTS:
		out[a] = 0
	for r in book["rows"]:
		var row: Dictionary = r
		if bool(row.get("dup", false)):
			out["dup"] = int(out["dup"]) + 1
		elif bool(row.get("frozen", false)):
			var fk := "frozen_" + String(row["act"])
			if out.has(fk):
				out[fk] = int(out[fk]) + 1
		else:
			out[String(row["act"])] = int(out[String(row["act"])]) + 1
	return out


## 账与原演练对得上：存 = got、满 = full、兑 = used；兑现的每个 UID 只在一批里出现一次、来路是 reserve
static func check(p: P07ScavengerReturnPractice, book: Dictionary) -> Dictionary:
	var tt := totals(book)
	var p2: Dictionary = p.record["p2"]
	var seen := {}
	var once := true
	for b in p.record["batches"]:
		for u in (b as Dictionary)["uids"]:
			var k := str(int(u))
			if seen.has(k):
				once = false
			seen[k] = true
	var origin_ok := true
	for r in book["rows"]:
		var row: Dictionary = r
		if String(row["act"]) == "redeem" and not bool(row.get("dup", false)):
			var tw: Dictionary = (p.record["trace"] as Dictionary).get(str(int(row["uid"])), {})
			origin_ok = origin_ok and String(tw.get("how", "")) == "reserve" and seen.has(str(int(row["uid"])))
	var ok := int(tt["store"]) == int(p2["got"]) and int(tt["store_full"]) == int(p2["full"]) and int(tt["redeem"]) == int(p2["used"]) and int(tt["dup"]) == 0
	return {"ok": ok and once and origin_ok, "book": tt, "once": once, "origin": origin_ok,
		"practice": {"got": int(p2["got"]), "full": int(p2["full"]), "used": int(p2["used"]), "stored": int(p2["stored"])}}


static func _run(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, opts: Dictionary, act: Callable) -> Dictionary:
	var rid := String(opts.get("rid", ""))
	if rid != "" and (book["reqs"] as Dictionary).has(rid):
		var old: Dictionary = (book["reqs"][rid] as Dictionary).duplicate(true)
		old["replay"] = true
		return old
	if opts.has("stamp") and String(opts["stamp"]) != stamp(p):
		return {"why": X_STALE, "stamp": stamp(p)}
	var e := eff(p, cfg)
	var at := -1
	var row: Dictionary = {}
	if bool(e["frozen"]):
		for i in p.picks.size():
			if String((p.picks[i] as Dictionary).get("card", "")) == K.P2:
				at = i
				row = p.picks[i]
				break
		if at >= 0:
			p.picks.remove_at(at)
	var n0 := (p.record["log"] as Array).size()
	var c0 := p.chapter()
	var out: Dictionary = act.call()
	if at >= 0:
		p.picks.insert(at, row)
	var rows: Array = []
	if bool(e["held"]):
		var lines: Array = p.record["log"]
		var ch := c0
		for i in range(n0, lines.size()):
			var line: Dictionary = lines[i]
			var a := String(line.get("act", ""))
			if a == "chapter":
				ch = int(line["chapter"])
				continue
			if not ACTS.has(a):
				continue
			if bool(e["frozen"]) and not (a == "miss" or a == "hit"):
				continue
			rows.append(_note(book, ch, int(line.get("id", -1)), a, line, bool(e["frozen"])))
	out["reserve"] = {"eff": e, "rows": rows}
	if rid != "":
		(book["reqs"] as Dictionary)[rid] = out.duplicate(true)
	return out


static func _note(book: Dictionary, ch: int, node: int, a: String, line: Dictionary, frozen: bool) -> Dictionary:
	var key := "%s@%d@%d@%s" % [String(book["trip"]), ch, node, a]
	var r := {"key": key, "act": a, "chapter": ch, "node": node, "frozen": frozen}
	if a == "redeem":
		r["uid"] = int(line["uid"])
	if (book["keys"] as Dictionary).has(key):
		r["dup"] = true
	else:
		(book["keys"] as Dictionary)[key] = true
	(book["rows"] as Array).append(r)
	return r


## 一步（MOD-69 的 step）
static func step(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, id: int, opts: Dictionary = {}) -> Dictionary:
	return _run(p, cfg, book, opts, func() -> Dictionary: return Mod69Gate.step(p, cfg.c19, id, opts))


static func walk_to(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, to: int, opts: Dictionary = {}) -> Dictionary:
	return _run(p, cfg, book, opts, func() -> Dictionary: return Mod69Gate.walk_to(p, cfg.c19, to, bool(opts.get("stop", true))))


static func walk_on(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, opts: Dictionary = {}) -> Dictionary:
	return _run(p, cfg, book, opts, func() -> Dictionary: return Mod69Gate.walk_on(p, cfg.c19))


## 07S2 再找一遍（原 again）
static func again(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, opts: Dictionary = {}) -> Dictionary:
	return _run(p, cfg, book, opts, func() -> Dictionary: return p.again())


## 07S2 不再找（原 pass_again：这时才算最终落空）
static func pass_again(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, opts: Dictionary = {}) -> Dictionary:
	return _run(p, cfg, book, opts, func() -> Dictionary: return p.pass_again())


static func end_encounter(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, opts: Dictionary = {}) -> Dictionary:
	return _run(p, cfg, book, opts, func() -> Dictionary: return p.end_encounter())


static func next_chapter(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, opts: Dictionary = {}) -> Dictionary:
	return _run(p, cfg, book, opts, func() -> Dictionary: return p.next_chapter())
