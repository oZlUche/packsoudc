## MOD-371：战斗内部记录与可见事件的顺序。内部记录里每条 event 行对应一次事件编号（广播与同步派发的「受伤前」都占号），
## 从中按序号取出回放要的那一类，逐条与同场 BattleResult.log 对齐（名、时刻、方、载荷；日志里带编号的再核编号），
## 定位首个缺失或乱序；日志里不经广播直接写入的（派发溢出）单列。调度、随机、快照等仅供诊断的记录分类计数。
## 不按时间戳去重：同刻多条按序号各自对齐。只在内存处理。
class_name Mod371Order
extends RefCounted

const K := preload("res://core/run/mod_371/mod371_keys.gd")
const DIAG: Array[String] = ["rule_fire", "rule_skip", "damage_pipeline", "rng", "buff", "schedule", "snapshot"]


## 载荷归一：经一次 JSON，整数与浮点、键的类型一致后再比
static func norm(v: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(v)), "", true)


## 内部记录里的事件行：{k（事件编号）, trace_seq, t, side, name, view, payload}
static func events_of(entries: Array) -> Array:
	var out: Array = []
	for e in entries:
		var d := e as Dictionary
		if String(d.get("kind", "")) != "event":
			continue
		var data: Dictionary = d.get("data", {})
		var name := String(data.get("name", ""))
		out.append({"k": out.size(), "trace_seq": int(d.get("seq", -1)), "t": int(d.get("t", 0)), "side": int(d.get("side", -1)), "name": name,
			"view": BattleEvent.is_view_event(StringName(name)), "payload": data.get("payload", {})})
	return out


## 仅供诊断的记录：每类条数，另核内部序号连续、时刻不倒退
static func diag_of(entries: Array) -> Dictionary:
	var counts := {}
	for k in DIAG:
		counts[k] = 0
	counts["event"] = 0
	counts["other"] = 0
	var seq_ok := true
	var t_ok := true
	var first_back: Variant = null
	var last_t: int = -9223372036854775807
	for i in entries.size():
		var d := entries[i] as Dictionary
		var kind := String(d.get("kind", ""))
		if counts.has(kind):
			counts[kind] = int(counts[kind]) + 1
		else:
			counts["other"] = int(counts["other"]) + 1
		if int(d.get("seq", -1)) != i:
			seq_ok = false
		var t := int(d.get("t", 0))
		if t < last_t:
			t_ok = false
			if first_back == null:
				first_back = {"i": i, "kind": kind, "t": t, "prev_t": last_t}
		last_t = maxi(last_t, t)
	var snaps: Array = []
	for d in entries:
		if String((d as Dictionary).get("kind", "")) == "snapshot":
			snaps.append([int(d["t"]), String(d["data"].get("label", ""))])
	return {"counts": counts, "seq_ok": seq_ok, "t_ok": t_ok, "first_back": first_back, "snapshots": snaps}


## 同刻多条：可见事件里同一时刻不止一条的时刻数与最多条数
static func same_instant(events: Array) -> Dictionary:
	var by := {}
	for e in events:
		if e["view"]:
			by[e["t"]] = int(by.get(e["t"], 0)) + 1
	var multi := 0
	var most := 0
	for t in by:
		if int(by[t]) > 1:
			multi += 1
		most = maxi(most, int(by[t]))
	return {"instants": by.size(), "multi": multi, "most": most}


## 日志一条 → 比较用的字典（BattleEvent 或读回的 dict 都行）
static func _log_row(e: Variant) -> Dictionary:
	if e is BattleEvent:
		var be := e as BattleEvent
		return {"name": String(be.name), "t": be.time, "side": be.side, "payload": be.payload, "seq": be.seq}
	var d := e as Dictionary
	return {"name": String(d.get("name", "")), "t": int(d.get("time", 0)), "side": int(d.get("side", -1)), "payload": d.get("payload", {}), "seq": int(d.get("seq", BattleEvent.NO_SEQ))}


## 对齐：日志逐条找内部记录里下一条可见事件。日志里的派发溢出（编号空）单列 log_only；
## 返回 {matched, log_only, first_bad: {log_i, why, field, want, got} | null, trace_extra}
static func align(entries: Array, rlog: Array) -> Dictionary:
	var ev := events_of(entries)
	var vis: Array = ev.filter(func(e: Dictionary) -> bool: return e["view"])
	var j := 0
	var matched := 0
	var log_only: Array = []
	var first_bad: Variant = null
	for i in rlog.size():
		var row := _log_row(rlog[i])
		if row["name"] == String(BattleEvent.DISPATCH_OVERFLOW) and int(row["seq"]) == BattleEvent.NO_SEQ:
			log_only.append(i)
			continue
		if j >= vis.size():
			first_bad = {"log_i": i, "why": "missing_in_trace", "field": "(row)", "want": row["name"], "got": ""}
			break
		var v: Dictionary = vis[j]
		var why := ""
		var field := ""
		if v["name"] != row["name"]:
			why = "order"
			field = "name"
		elif v["t"] != row["t"]:
			why = "order"
			field = "t"
		elif v["side"] != row["side"]:
			why = "field"
			field = "side"
		elif norm(v["payload"]) != norm(row["payload"]):
			why = "field"
			field = "payload"
		elif int(row["seq"]) != BattleEvent.NO_SEQ and int(row["seq"]) != int(v["k"]):
			why = "field"
			field = "seq"
		if why != "":
			var later := -1
			for x in range(j + 1, vis.size()):
				if vis[x]["name"] == row["name"] and vis[x]["t"] == row["t"] and norm(vis[x]["payload"]) == norm(row["payload"]):
					later = x
					break
			if later >= 0 and why == "order":
				why = "out_of_order" if later > j else why
			elif why == "order":
				why = "missing_in_trace"
			first_bad = {"log_i": i, "why": why, "field": field, "want": row.get(field, row["name"]), "got": v.get(field, v["name"]), "trace_k": v["k"]}
			break
		matched += 1
		j += 1
	var extra: Array = []
	if first_bad == null:
		for x in range(j, vis.size()):
			extra.append(vis[x]["k"])
	return {"matched": matched, "visible": vis.size(), "events": ev.size(), "log": rlog.size(), "log_only": log_only, "first_bad": first_bad, "trace_extra": extra}


## 一场：开记录跑一次、不开跑一次，比胜方、时长、双方最终资源与回放日志；再对齐、序列化读回再对齐
static func run_pair(a: CombatantSpec, b: CombatantSpec, seed_v: int, limit: float, raw: Variant = null) -> Dictionary:
	var key := K.resolve(raw)
	if not key["on"]:
		return key
	var r1 := RandomNumberGenerator.new()
	r1.seed = seed_v
	var tr_on := BattleTrace.new()
	var on := BattleSim.run(a, b, r1, limit, null, tr_on)
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_v
	var off := BattleSim.run(a, b, r2, limit, null, null)
	var same_log := on.log.size() == off.log.size()
	if same_log:
		for i in on.log.size():
			var x := _log_row(on.log[i])
			var y := _log_row(off.log[i])
			if x["name"] != y["name"] or x["t"] != y["t"] or x["side"] != y["side"] or norm(x["payload"]) != norm(y["payload"]):
				same_log = false
				break
	var back := BattleTrace.parse_jsonl(tr_on.to_jsonl())
	var text := JSON.stringify(JSON.from_native(on.to_dict()))
	var log_back: Array = BattleResult.from_dict(JSON.to_native(JSON.parse_string(text)), on.buffs).log
	return {
		"on": true, "trace": tr_on, "result": on,
		"same": {"winner": on.winner == off.winner, "duration": on.duration == off.duration, "final": norm(on.final) == norm(off.final), "log": same_log},
		"align": align(tr_on.entries, on.log), "align_back": align(back["entries"], log_back), "back_bad": back["bad"],
		"diag": diag_of(tr_on.entries), "instant": same_instant(events_of(tr_on.entries)),
	}
