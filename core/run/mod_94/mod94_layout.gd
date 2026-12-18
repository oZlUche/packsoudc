## MOD-94：借包准备页开页与自有装备直接摆放（L2-18 原布局副本 [P07LoanLayout] 与账户模拟 [P07LoanLayoutTrip]，MOD-32 之上）。
##
## [method open]（新的一趟）：
## - 新借开 + 推荐初摆开 = 原 open（三只借包在推荐位）；
## - 新借开 + 推荐初摆关 = 原 open 造出这一趟的三只借包，但都放在「卸下」栏（不上板），玩家可按原 put_back 放回；
## - 新借关 = 空布局：不调原 fresh，一只借包也不造（[member loan_builds] 记 0）；固定物照原规则、照原 UID 摆在自己的底座上，
##   自有包与仓库副本照原样列出。同一趟重开 = 原副本；路上开页照原规则拒。
## [method place]：按自有 UID 与位置 / 朝向直接摆：货架上的自有包上板（原手查 + 真实棋盘核对，原物品库与占位规则），
## 仓库副本里的自有物进包（原 add_kit，带原 UID，不取新号）。拒绝不动副本、不取号；同号重发 = 原回执；已摆过的 UID = placed。
## [method depart] 交 MOD-32（新借关着先卸残留借包，再原 depart）；离场、存读、下一趟全是原服务。
class_name Mod94Layout
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")

const WHY_PLACED := "placed"

const BLOCKED := [
	{"at": "P07LoanLayoutTrip.open always calls P07LoanLayout.fresh, which builds the trip's three loans (core/run/faith/p07_loan_layout*.gd)",
		"need": "fresh(ch, trip, owned, lend, plan): lend = false builds no loan and starts the uid counter after the planned loans; plan = false puts the loans in \"off\"; until then Mod94Layout builds the empty copy itself"},
	{"at": "P07LoanLayoutTrip.carry places an own item at the first free spot only; own bags only enter by swap_own over a loan",
		"need": "a place(acc, db, uid, at, rot) step on the trip; until then Mod94Layout.place does it on the copy with the original checks"},
]


static func new_book() -> Dictionary:
	return {"reqs": {}, "loan_builds": 0}


static func _refuse(acc: Dictionary, why: String, note: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "acc": acc, "note": note}


static func _ch(acc: Dictionary) -> CharacterDef:
	return load("res://data/characters/%s.tres" % String(acc["ch"])) as CharacterDef


## 空布局：原 fresh 的样子去掉三只借包；号码从推荐借包之后起，固定物的 UID 与原 fresh 一样
static func empty_lay(ch: CharacterDef, trip: int, owned: Array) -> Dictionary:
	if ch == null or not L.PLANS.has(String(ch.id)):
		return {}
	var s := {"v": 1, "ch": String(ch.id), "trip": trip, "phase": L.PREP, "size": ch.board_size,
		"mask": ch.board_mask.duplicate(), "bags": [], "off": [], "own": [], "items": [], "hist": [],
		"next": L.LOAN_UID + 1 + maxi(0, trip - 1) * L.TRIP_SPAN + (L.PLANS[String(ch.id)]["bags"] as Array).size()}
	for f in ch.fixed_items:
		if f == null:
			continue
		(s["items"] as Array).append({"uid": L._take_uid(s), "id": f.id, "at": f.origin, "rot": f.rot, "src": L.PIN,
			"movable": f.movable, "home": f.origin})
	for o in owned:
		(s["own"] as Array).append({"uid": int(o["uid"]), "id": StringName(o["id"]), "kind": L.OWN})
	return s


static func open(acc: Dictionary, cfg: Mod94Config, book: Dictionary) -> Dictionary:
	var p := T.phase(acc)
	var fresh := not (p == T.RUN or p == T.PREP)
	if not fresh or (cfg.on(Mod32Keys.NEW) and cfg.on(Mod94Keys.PLAN)):
		var r0 := T.open(acc)
		if bool(r0["ok"]) and fresh:
			book["loan_builds"] = int(book["loan_builds"]) + 1
		return r0
	if not cfg.on(Mod32Keys.NEW):
		var out := acc.duplicate(true)
		var n := int(out["trips"]) + 1
		var owned: Array = []
		for e in out["rack"]:
			owned.append({"uid": e["uid"], "id": e["id"]})
		out["trip"] = {"n": n, "phase": T.PREP, "lay": empty_lay(_ch(out), n, owned), "map": 1, "legacy": false, "outcome": ""}
		return {"ok": true, "why": "", "acc": out, "note": {"trip": n, "empty": true}}
	var r := T.open(acc)
	if not bool(r["ok"]):
		return r
	book["loan_builds"] = int(book["loan_builds"]) + 1
	var a: Dictionary = r["acc"]
	var lay: Dictionary = a["trip"]["lay"]
	for e in lay["bags"]:
		var b: Dictionary = e
		(lay["off"] as Array).append({"uid": b["uid"], "id": b["id"], "slot": b["slot"], "kind": L.LOAN, "loan": b["loan"]})
	lay["bags"] = []
	return {"ok": true, "why": "", "acc": a, "note": {"trip": r["note"].get("trip", 0), "plan": false}}


static func _find(list: Array, uid: int) -> Dictionary:
	for e in list:
		if int((e as Dictionary)["uid"]) == uid:
			return e
	return {}


## 按自有 UID 直接摆：{ok, why, acc, note}；opts.rid = 请求号
static func place(acc: Dictionary, db: ItemDatabase, book: Dictionary, uid: int, at: Vector2i, rot: int = 0, opts: Dictionary = {}) -> Dictionary:
	var rid := String(opts.get("rid", ""))
	if rid != "" and (book["reqs"] as Dictionary).has(rid):
		var old: Dictionary = (book["reqs"][rid] as Dictionary).duplicate(true)
		old["replay"] = true
		old["acc"] = acc
		return old
	if T.phase(acc) != T.PREP:
		return _refuse(acc, T.WHY_NOT_PREP)
	var s: Dictionary = acc["trip"]["lay"]
	if not _find(s["bags"], uid).is_empty() or L._item_at(s, uid) >= 0:
		return _refuse(acc, WHY_PLACED)
	var r: Dictionary
	var own := _find(s["own"], uid)
	if not own.is_empty():
		var after := L.core_of(s)
		(after["own"] as Array).erase(_find(after["own"], uid))
		var seen: Array = after.get("own_seen", [])
		seen.append(uid)
		after["own_seen"] = seen
		(after["bags"] as Array).append({"uid": uid, "id": own["id"], "at": at, "rot": rot, "slot": _free_slot(after), "kind": L.OWN, "loan": ""})
		r = L._check_step(s, after, db, {"uid": uid, "at": at, "bag": true})
	else:
		var item := _find(acc["store"], uid)
		if item.is_empty():
			return _refuse(acc, T.WHY_NO_THING)
		var next0 := int(s["next"])
		r = L.add_kit(s, db, StringName(item["id"]), at, rot, L.SRC_OWN, uid)
		if bool(r["ok"]) and int(r["state"]["next"]) != next0:
			return _refuse(acc, "uid_taken")
	if not bool(r["ok"]):
		return _refuse(acc, String(r["why"]), r["note"])
	var out := acc.duplicate(true)
	out["trip"]["lay"] = r["state"]
	var res := {"ok": true, "why": "", "acc": out, "note": r["note"]}
	if rid != "":
		var keep := res.duplicate(true)
		keep.erase("acc")
		(book["reqs"] as Dictionary)[rid] = keep
	return res


## 自有包占的位名：推荐位 A / B / C 之后的第一个空字母（示意图一格一个字母）
static func _free_slot(s: Dictionary) -> String:
	var used := {}
	for list in ["bags", "off"]:
		for e in s[list]:
			used[String(e["slot"])] = true
	for row in L.plan_of(String(s["ch"])).get("bags", []):
		used[String(row[0])] = true
	for c in "DEFGHIJKLMNOPQRSTUVWXYZ":
		if not used.has(c):
			return c
	return "Z"


static func depart(acc: Dictionary, cfg: Mod94Config, db: ItemDatabase) -> Dictionary:
	return Mod32Loan.depart(acc, cfg.c32, db)


static func lay_step(acc: Dictionary, cfg: Mod94Config, db: ItemDatabase, step: String, args: Array = []) -> Dictionary:
	return Mod32Loan.lay_step(acc, cfg.c32, db, step, args)


## 出发清单（只读）：板上的包 {uid, id, kind}、包里的自有物 uid、固定物 uid、货架 uid、仓库 uid、这一趟有没有借件
static func manifest(acc: Dictionary) -> Dictionary:
	var out := {"bags": [], "own_items": [], "pins": [], "rack": [], "store": [], "loans_any": false}
	if not acc["trip"].is_empty():
		var s: Dictionary = acc["trip"]["lay"]
		for e in s["bags"]:
			(out["bags"] as Array).append([int(e["uid"]), String(e["id"]), String(e["kind"])])
		for e in s["items"]:
			if String(e["src"]) == L.PIN:
				(out["pins"] as Array).append(int(e["uid"]))
			else:
				(out["own_items"] as Array).append(int(e["uid"]))
		for list in ["bags", "off"]:
			for e in s[list]:
				out["loans_any"] = bool(out["loans_any"]) or String(e["kind"]) == L.LOAN
	for e in acc["rack"]:
		(out["rack"] as Array).append(int(e["uid"]))
	for e in acc["store"]:
		(out["store"] as Array).append(int(e["uid"]))
	return out


## 自有物守恒：每个自有 UID 在板上（包 / 物，准备中也算；出发前仓库、货架里同号的一条不另算）、货架、仓库、丢失里各出现几次
## （守恒 = 恰好一次；送回记录 home 是流水，不算位置；一趟结束后板上的副本不算）
static func whereabouts(acc: Dictionary, uids: Array) -> Dictionary:
	var out := {}
	for u in uids:
		out[int(u)] = []
	var put := func(u: int, where: String) -> void:
		if out.has(u):
			(out[u] as Array).append(where)
	var board := {}
	if not acc["trip"].is_empty() and String(acc["trip"]["phase"]) != T.OVER:
		var s: Dictionary = acc["trip"]["lay"]
		for e in s["bags"]:
			put.call(int(e["uid"]), "bag")
			board[int(e["uid"])] = true
		for e in s["items"]:
			put.call(int(e["uid"]), "item")
			board[int(e["uid"])] = true
	for e in acc["rack"]:
		if not board.has(int(e["uid"])):
			put.call(int(e["uid"]), "rack")
	for e in acc["store"]:
		if not board.has(int(e["uid"])):
			put.call(int(e["uid"]), "store")
	for e in acc["lost"]:
		put.call(int(e["uid"]), "lost")
	return out
