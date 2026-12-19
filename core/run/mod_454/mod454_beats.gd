## MOD-454：战斗节拍快照的标记时间与状态时间。
## 独立重建：从入场值（定点）按回放日志重放资源，只取时间严格早于节拍的变化（节拍在同刻行动之前记），
## 状态时间 = 早于节拍的最后一个已结算时刻；应有的节拍 = 每 5 秒一拍、直到最后一个被推进到的时刻为止。
class_name Mod454Beats
extends RefCounted

const K := preload("res://core/run/mod_454/mod454_keys.gd")
const EVERY := BattleTrace.SNAPSHOT_EVERY


## 内部日志里的快照：[{t, label, time, res: [{key: [cur, max]}, {..}]}]（res 为取整值，同宿主快照）
static func snaps(trace: BattleTrace) -> Array:
	var out: Array = []
	for e in trace.entries:
		if e["kind"] != BattleTrace.SNAPSHOT:
			continue
		var st: Dictionary = e["data"]["state"]
		var res: Array = []
		for s in st["sides"]:
			var d := {}
			for k in s["resources"]:
				d[String(k)] = s["resources"][k]
			res.append(d)
		out.append({"t": int(e["t"]), "label": String(e["data"]["label"]), "time": int(st["time"]), "res": res})
	return out


static func beats(trace: BattleTrace) -> Array:
	return snaps(trace).filter(func(s: Dictionary) -> bool: return s["label"] == "节拍")


## 回放日志里被推进到的时刻（不含开战 0 与收尾）
static func instants(events: Array) -> Array:
	var out: Array = []
	for e in events:
		var be := e as BattleEvent
		if be.name == BattleEvent.BATTLE_END or be.time <= 0:
			continue
		if not out.has(be.time):
			out.append(be.time)
	out.sort()
	return out


## 收尾前最后一次推进到的时刻（loop 里的 next）。限时 / 击倒后不再推进
static func expected_beats(events: Array) -> Array:
	var ins := instants(events)
	var out: Array = []
	if ins.is_empty():
		return out
	var t: int = EVERY
	while t <= int(ins.back()):
		out.append(t)
		t += EVERY
	return out


## 重建一拍：入场值 + 早于 [param t] 的资源变化。返回 {time, res（取整）, exact（定点）}
static func rebuild(entry: Array, events: Array, t: int) -> Dictionary:
	var cur: Array = [(entry[0] as Dictionary).duplicate(true), (entry[1] as Dictionary).duplicate(true)]
	var last := 0
	for e in events:
		var be := e as BattleEvent
		if be.time >= t:
			continue
		if be.time > 0 and be.name != BattleEvent.BATTLE_END:
			last = maxi(last, be.time)
		if be.name == BattleEvent.RESOURCE_CHANGED and (be.side == 0 or be.side == 1):
			var k := String(be.payload.get("key", ""))
			if cur[be.side].has(k):
				cur[be.side][k] = [int(be.payload["current"]), int(be.payload["max"])]
	var res: Array = []
	for d in cur:
		var r := {}
		for k in d:
			r[k] = [StatMath.to_int(int(d[k][0])), StatMath.to_int(int(d[k][1]))]
		res.append(r)
	return {"time": last, "res": res, "exact": cur}


## 一方的资源原值（定点）：{key: [cur, max]}
static func raw(rt: CombatantRuntime) -> Dictionary:
	var out := {}
	for k in rt.resources.keys():
		out[String(k)] = [rt.resources.current(k), rt.resources.maximum(k)]
	return out


## 逐拍对照：记录时刻、状态时刻、时间差、首个不一致
static func table(entry: Array, events: Array, trace: BattleTrace) -> Dictionary:
	var got := beats(trace)
	var want := expected_beats(events)
	var rows: Array = []
	var first_diff := ""
	for g in got:
		var m := rebuild(entry, events, int(g["t"]))
		var ok: bool = g["time"] == m["time"] and g["res"] == m["res"]
		rows.append({"t": g["t"], "time": g["time"], "gap": int(g["t"]) - int(g["time"]), "ok": ok})
		if not ok and first_diff == "":
			first_diff = "t=%d" % int(g["t"])
	var times: Array = got.map(func(g: Dictionary) -> int: return int(g["t"]))
	if times != want and first_diff == "":
		first_diff = "beats"
	return {"rows": rows, "times": times, "want": want, "first_diff": first_diff}


static func detail(entry: Array, events: Array, trace: BattleTrace, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var out := table(entry, events, trace)
	out.merge(k)
	return out
