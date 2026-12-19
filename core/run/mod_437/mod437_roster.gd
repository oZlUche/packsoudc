## MOD-437：状态规则增删与当次事件订阅者。逐事件对照：
## 起始名单（宿主索引 / 独立展开）、独立预期响应（起始名单里出生序号不大于本序号的，按名单次序）、实际被求值的探针（次序与次数）。
## 同一轮里已被移除仍被求值的（ghost）单列；起始名单只从派发开始时取，不随同一轮里的增删变化。
class_name Mod437Roster
extends RefCounted

const K := preload("res://core/run/mod_437/mod437_keys.gd")


## {rows: [{seq, name, t, uid, roster, expect, actual, bad}], bad, ghosts, dup}
static func table(book: Dictionary) -> Dictionary:
	var calls: Array = book.get("calls", [])
	var rosters: Dictionary = book.get("rosters", {})
	var by_seq := {}
	for c in calls:
		(by_seq.get_or_add(int(c["seq"]), []) as Array).append(c)
	var rows: Array = []
	var seqs := rosters.keys()
	seqs.sort()
	for s in seqs:
		var r: Dictionary = rosters[s]
		var roster: Array = (r["index"] as Array).map(func(x: Array) -> String: return String(x[0]))
		var expect: Array = []
		for x in r["expand"]:
			if int(x[1]) <= int(s):
				expect.append(String(x[0]))
		var actual: Array = (by_seq.get(s, []) as Array).map(func(c: Dictionary) -> String: return String(c["tag"]))
		var bad: Array = []
		if r["index"] != r["expand"]:
			bad.append("index")
		if actual != expect:
			bad.append("order")
		rows.append({"seq": s, "name": r["name"], "t": r["t"], "uid": r["uid"], "roster": roster, "expect": expect, "actual": actual, "bad": bad})
	var dup: Array = []
	for s in by_seq:
		var seen := {}
		for c in by_seq[s]:
			var key := "%d:%d:%s" % [int(c["side"]), int(c["order"]), String(c["tag"])]
			if seen.has(key):
				dup.append([s, c["tag"]])
			seen[key] = true
	return {"rows": rows, "bad": rows.filter(func(x: Dictionary) -> bool: return not (x["bad"] as Array).is_empty()),
		"ghosts": calls.filter(func(c: Dictionary) -> bool: return bool(c["ghost"])).map(func(c: Dictionary) -> Array: return [c["seq"], c["tag"]]),
		"dup": dup}


## 明细：开关关了只给开关结果
static func detail(book: Dictionary, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := table(book)
	out.merge(k)
	return out
