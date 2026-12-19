## MOD-389：委托托盘排序与回执留存（只读核查）。
## 从原 CommissionBook.taken / ready / in_hand 拆出在办与待结案的展示次序；逐条列接单序号、ID、状态、已办次数、在各列表的位置。
## 并列（同序号）只报出来、看反转插入顺序后实际次序变不变，不擅定并列规则。回执按原 add_receipt 在副本上加，记顺序、被挤掉的那条与存读后数量。
## 建账（CommissionBook._init）与读档（from_dict）都会改 Commissions.active：本卡建副本、读回都在 [method guarded] 里做，前后核对并复原。不发奖、不推进委托。
class_name Mod389Order
extends RefCounted


## 跑 [param job]，前后 Commissions.active 必须是同一个对象；返回 {value, active_same}
static func guarded(job: Callable) -> Dictionary:
	var keep: CommissionBook = Commissions.active
	var v: Variant = job.call()
	var same := Commissions.active == keep
	Commissions.active = keep
	return {"value": v, "active_same": same}


static func _names(a: Array) -> Array:
	return a.map(func(x) -> String: return String(x))


## 三个列表（原实现）
static func views(book: CommissionBook) -> Dictionary:
	return {"taken": _names(book.taken()), "ready": _names(book.ready()), "in_hand": _names(book.in_hand())}


## 逐条明细（按 ID 文本排）
static func columns(book: CommissionBook) -> Array:
	var v := views(book)
	var ids: Array = _names(book.entries.keys())
	ids.sort()
	var out: Array = []
	for id in ids:
		var e: Dictionary = book.entries[id]
		out.append({"id": id, "state": String(e.get("state", "")), "seq": int(e.get("seq", 0)), "has_seq": e.has("seq"),
			"times": int(e.get("times", 0)), "taken_at": (v["taken"] as Array).find(id), "ready_at": (v["ready"] as Array).find(id),
			"hand_at": (v["in_hand"] as Array).find(id)})
	return out


## 一个列表里同序号的组（只报，不定次序）
static func ties(book: CommissionBook, list: Array) -> Array:
	var by := {}
	for id in list:
		var s := int(book.entry(StringName(id)).get("seq", 0))
		if not by.has(s):
			by[s] = []
		(by[s] as Array).append(id)
	var out: Array = []
	var seqs: Array = by.keys()
	seqs.sort()
	for s in seqs:
		if (by[s] as Array).size() > 1:
			out.append({"seq": s, "ids": by[s]})
	return out


## 同一批条目分别按给定次序与反转次序插进两本新账，比三个列表的实际次序
static func insert_orders(rows: Array) -> Dictionary:
	var g := guarded(func() -> Dictionary: return _insert_orders(rows))
	var v: Dictionary = g["value"]
	v["active_same"] = g["active_same"]
	return v


static func _insert_orders(rows: Array) -> Dictionary:
	var a := CommissionBook.new()
	var b := CommissionBook.new()
	for r in rows:
		a.entries[String(r["id"])] = (r["entry"] as Dictionary).duplicate(true)
	for k in range(rows.size() - 1, -1, -1):
		b.entries[String(rows[k]["id"])] = (rows[k]["entry"] as Dictionary).duplicate(true)
	var va := views(a)
	var vb := views(b)
	var moved: Array = []
	for key in ["taken", "ready", "in_hand"]:
		if va[key] != vb[key]:
			moved.append(key)
	return {"forward": va, "reverse": vb, "moved": moved,
		"ties": {"taken": ties(a, va["taken"]), "ready": ties(a, va["ready"]), "in_hand": ties(a, va["in_hand"])}}


## 存成 JSON 文本再读回（在 [method guarded] 里），连做 [param rounds] 轮
static func roundtrip(book: CommissionBook, rounds: int = 2) -> Dictionary:
	var r := guarded(func() -> Dictionary:
		var cur := book
		var texts: Array = []
		var trail: Array = []
		for _i in rounds:
			var text := JSON.stringify(cur.to_dict())
			texts.append(text)
			cur = CommissionBook.from_dict(JSON.parse_string(text))
			trail.append({"views": views(cur), "receipts": cur.receipts.size()})
		return {"trail": trail, "stable": texts.size() < 2 or texts[0] == texts[texts.size() - 1]})
	var v: Dictionary = r["value"]
	v["active_same"] = r["active_same"]
	v["before"] = views(book)
	return v


## 回执：在副本上按原 add_receipt 依次加 [param n] 条（每条带 {"n": k}），记每次加完的数量、头、尾和被挤掉的那条
static func receipts_run(start: Array, n: int) -> Array:
	return guarded(func() -> Array: return _receipts_run(start, n))["value"]


static func _receipts_run(start: Array, n: int) -> Array:
	var b := CommissionBook.new()
	for row in start:
		b.receipts.append((row as Dictionary).duplicate(true))
	var out: Array = []
	for k in range(1, n + 1):
		var before: Array = b.receipts.duplicate(true)
		b.add_receipt({"n": k})
		var dropped: Array = before.filter(func(x: Dictionary) -> bool: return not b.receipts.has(x))
		out.append({"added": k, "size": b.receipts.size(), "head": b.receipts.front(), "tail": b.receipts.back(), "dropped": dropped})
	return out


## 开关入口：关了（或值不对）只给开关结果
static func detail(book: CommissionBook, raw: Variant = {}) -> Dictionary:
	var k := Mod389Keys.resolve(raw)
	if not bool(k["on"]):
		return k
	var v := views(book)
	return {"on": true, "views": v, "columns": columns(book), "ties": {"taken": ties(book, v["taken"]), "ready": ties(book, v["ready"]), "in_hand": ties(book, v["in_hand"])},
		"receipts": book.receipts.size()}
