## MOD-433：达标监听的实战扣账。按响应顺序逐笔对照探针账本与内部日志：
## 检查时的现有层（宿主读数 / 日志还原两份）、门槛、命中、结果（发动 / 频率挡 / 消耗挡）、消耗方、实付与剩余。
## 不重做订阅与增删事件；命中但没扣到的单列，不算已扣。
class_name Mod433Ledger
extends RefCounted

const K := preload("res://core/run/mod_433/mod433_keys.gd")


## 日志里 [param before] 之前 [param side] 身上 [param buff] 的最后一笔层数（没有 = 0）
static func trace_have(trace: BattleTrace, side: int, buff: String, before: int) -> int:
	var i := mini(before, trace.entries.size()) - 1
	while i >= 0:
		var e: Dictionary = trace.entries[i]
		if String(e["kind"]) == BattleTrace.BUFF and int(e["side"]) == side:
			var d: Dictionary = e["data"]
			if String(d.get("buff", "")) == buff and String(d.get("reason", "")) != "immune":
				return int(d.get("stacks", 0))
		i -= 1
	return 0


## 从 [param from] 起，这条规则（主人 + 顺序）的第一笔发动或跳过
static func outcome_at(trace: BattleTrace, side: int, order: int, from: int) -> int:
	for i in range(maxi(0, from), trace.entries.size()):
		var e: Dictionary = trace.entries[i]
		var k := String(e["kind"])
		if (k == BattleTrace.RULE_FIRE or k == BattleTrace.RULE_SKIP) and int(e["side"]) == side and int((e["data"] as Dictionary).get("order", -1)) == order:
			return i
	return -1


## [from, to) 之间扣在 [param payer] 身上 [param buff] 的层：{paid, left（无扣 = null）}
static func taken(trace: BattleTrace, payer: int, buff: String, from: int, to: int) -> Dictionary:
	var paid := 0
	var left: Variant = null
	for i in range(maxi(0, from), mini(to, trace.entries.size())):
		var e: Dictionary = trace.entries[i]
		if String(e["kind"]) != BattleTrace.BUFF or int(e["side"]) != payer:
			continue
		var d: Dictionary = e["data"]
		if String(d.get("buff", "")) == buff and String(d.get("reason", "")) == "remove":
			paid += -int(d.get("delta", 0))
			left = int(d.get("stacks", 0))
	return {"paid": paid, "left": left}


static func row(trace: BattleTrace, c: Dictionary) -> Dictionary:
	var mark := int(c["mark"])
	var th := trace_have(trace, int(c["holder"]), String(c["buff"]), mark)
	var r := {"seq": c["seq"], "t": c["t"], "event": c["event"], "side": c["side"], "uid": c["uid"], "order": c["order"], "buff": c["buff"],
		"holder": c["holder"], "need": c["need"], "have": c["have"], "trace_have": th, "payload": c["payload"], "hit": c["hit"],
		"expect": th >= int(c["need"]), "outcome": "none", "pays": [], "bad": []}
	var bad: Array = r["bad"]
	if int(c["have"]) != th:
		bad.append("have")
	if bool(r["hit"]) != bool(r["expect"]):
		bad.append("hit")
	if not bool(c["hit"]):
		return r
	var at := outcome_at(trace, int(c["side"]), int(c["order"]), mark)
	if at < 0:
		bad.append("no_outcome")
		return r
	var e: Dictionary = trace.entries[at]
	var d: Dictionary = e["data"]
	if String(e["kind"]) == BattleTrace.RULE_FIRE:
		r["outcome"] = "fire"
	else:
		r["outcome"] = String(d.get("reason", "skip"))
	if d.has("parent") and int(d["parent"]) != int(c["seq"]):
		bad.append("parent")
	for cost in c["costs"]:
		var before := trace_have(trace, int(cost["payer"]), String(cost["buff"]), mark)
		var tk := taken(trace, int(cost["payer"]), String(cost["buff"]), mark, at)
		var left: int = before if tk["left"] == null else int(tk["left"])
		(r["pays"] as Array).append({"buff": cost["buff"], "payer": cost["payer"], "n": cost["n"], "implied": cost["implied"],
			"before": before, "paid": tk["paid"], "left": left})
		if r["outcome"] == "fire" and (int(tk["paid"]) != int(cost["n"]) or left != before - int(cost["n"])):
			bad.append("pay")
		if r["outcome"] != "fire" and int(tk["paid"]) != 0:
			bad.append("paid_on_skip")
	return r


## 整场：{rows, bad（有异常的行）, unpaid（命中却没付成的行）, stale（载荷层与检查时现有层不同的行，只记）}
static func table(trace: BattleTrace, book: Array) -> Dictionary:
	var rows: Array = []
	for c in book:
		rows.append(row(trace, c))
	return {"rows": rows,
		"bad": rows.filter(func(r: Dictionary) -> bool: return not (r["bad"] as Array).is_empty()),
		"unpaid": rows.filter(func(r: Dictionary) -> bool: return bool(r["hit"]) and r["outcome"] != "fire"),
		"stale": rows.filter(func(r: Dictionary) -> bool: return r["payload"] != null and int(r["payload"]) != int(r["have"]))}


## 明细：开关关了只给开关结果
static func detail(trace: BattleTrace, book: Array, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := table(trace, book)
	out.merge(k)
	return out
