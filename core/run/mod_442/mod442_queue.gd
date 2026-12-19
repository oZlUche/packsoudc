## MOD-442：连锁事件排空上限与下一轮恢复。
## 独立模型：先进先出，处理数到上限且队列非空 → 余下全部丢弃、记一次溢出；恰好处理完不算溢出。
## 实际：探针账本（真的被派发的）+ 回放日志里的溢出标记 + 排空后的队列状态。两边逐项对照。
class_name Mod442Queue
extends RefCounted

const K := preload("res://core/run/mod_442/mod442_keys.gd")


## 独立模型：{order（处理顺序编号）, dropped（丢弃编号，按队列顺序）, overflow}
static func model(roots: Array, fan: int, depth: int, limit: int) -> Dictionary:
	var queue: Array = []
	for r in roots:
		queue.append([String(r), 0])
	var order: Array = []
	var dropped: Array = []
	var overflow := false
	while not queue.is_empty():
		if order.size() >= limit:
			overflow = true
			for q in queue:
				dropped.append(q[0])
			break
		var e: Array = queue.pop_front()
		order.append(e[0])
		if int(e[1]) < depth:
			for i in fan:
				queue.append(["%s.%d" % [e[0], i], int(e[1]) + 1])
	return {"order": order, "dropped": dropped, "overflow": overflow}


static func overflows(ctx: BattleContext) -> Array:
	return ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DISPATCH_OVERFLOW).map(
		func(e: BattleEvent) -> int: return int(e.payload.get("limit", -1)))


## 实跑一轮：发出 [param roots]（深度 [param d0]）后排空。返回 {order, processed, overflow（本轮新增溢出标记的上限值）, pending, draining_free}
static func round_of(ctx: BattleContext, book: Array, roots: Array, d0: int = 0) -> Dictionary:
	var start := book.size()
	var before := overflows(ctx).size()
	for r in roots:
		ctx.emit(Mod442Probe.PING, 0, {"id": String(r), "d": d0})
	ctx.drain()
	var mine: Array = book.slice(start)
	return {"order": mine.map(func(b: Dictionary) -> String: return b["id"]), "processed": mine.size(),
		"overflow": overflows(ctx).slice(before), "pending": ctx.pending(), "cascade": ctx.cascade.size()}


## 对照：{same, first（首个差异下标，-1 = 无）, ran_dropped（丢弃项里却被执行的）}
static func compare(m: Dictionary, got: Dictionary, all_ids: Array) -> Dictionary:
	var a: Array = m["order"]
	var b: Array = got["order"]
	var first := -1
	for i in maxi(a.size(), b.size()):
		if i >= a.size() or i >= b.size() or a[i] != b[i]:
			first = i
			break
	var ran: Array = (m["dropped"] as Array).filter(func(x: String) -> bool: return all_ids.has(x))
	return {"same": first < 0 and bool(m["overflow"]) == not (got["overflow"] as Array).is_empty(), "first": first, "ran_dropped": ran}


## 明细：开关关了只给开关结果
static func detail(ctx: BattleContext, book: Array, roots: Array, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := round_of(ctx, book, roots)
	out.merge(k)
	return out
