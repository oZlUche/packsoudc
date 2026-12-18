## MOD-258：额外行动与原定出手的区分（只读）。
##
## 宿主：[method RuleEngine.fire_scheduled] 是自主出手（kind auto），先提交冷却、重排、再付消耗；
## [method RuleEngine.fire_free] 是额外行动（kind extra）：不付消耗、不动冷却，出手事件带 free，父事件是当时的因果栈顶。
## 这里按装备 UID、父事件和时刻把原版留下的出手事件分开，逐次列出消耗（出手事件紧前的 cost 变动）、
## 效果造成的伤害与资源变化（因果挂在这一下下面的事件），并核对额外行动前后该件的自主出手时刻没被挪动。
## 不调用规则、不重放，旧存档没有派发序号时只列能从事件本身读到的部分。
class_name Mod258Actions
extends RefCounted

const K := preload("res://core/run/mod_258/mod258_keys.gd")


## [param meta]：[member BattleContext.event_meta]（派发序号 → 父事件）；旧存档没有就给空
static func read(res: BattleResult, meta: Dictionary = {}, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var linked := not meta.is_empty()
	var rows: Array = []
	var by_seq := {}
	var lg := res.log
	for i in lg.size():
		var e := lg[i]
		if e.name != BattleEvent.ITEM_FIRED:
			continue
		var p := e.payload
		var kind := String(p.get("kind", ""))
		var row := {
			"time": e.time, "side": e.side, "uid": int(p.get("uid", 0)), "kind": kind,
			"extra": kind == String(RuleEngine.KIND_EXTRA), "free": bool(p.get("free", false)),
			"parent": int(p.get("parent", -1)), "parent_name": "", "ready_at": int(p["ready_at"]) if p.has("ready_at") else -1,
			"cost": _cost_before(lg, i), "damage": 0, "own_res": {}, "foe_res": {}, "linked": linked,
		}
		if linked and row["parent"] >= 0:
			row["parent_name"] = String((meta.get(row["parent"], {}) as Dictionary).get("name", ""))
		if not linked:
			row["damage"] = null
			row["own_res"] = null
			row["foe_res"] = null
		rows.append(row)
		if linked and e.seq != BattleEvent.NO_SEQ:
			by_seq[e.seq] = row
	if linked:
		for e in lg:
			var m: Variant = meta.get(e.seq, null)
			if not (m is Dictionary):
				continue
			var row: Variant = by_seq.get(int((m as Dictionary).get("parent", -1)), null)
			if row == null or e.name == BattleEvent.ITEM_FIRED:
				continue
			if e.name == BattleEvent.DAMAGE and e.side == 1 - int(row["side"]):
				row["damage"] += maxi(0, e.get_int(&"amount"))
			elif e.name == BattleEvent.RESOURCE_CHANGED:
				var bucket: Dictionary = row["own_res"] if e.side == int(row["side"]) else row["foe_res"]
				var k := String(e.payload.get("key", ""))
				bucket[k] = int(bucket.get(k, 0)) + e.get_int(&"delta")
	out["rows"] = rows
	out["schedule_kept"] = _schedule_kept(rows)
	out["totals"] = _totals(rows)
	return out


## 出手事件紧前、同一刻同一方的 cost 变动（多条消耗连在一起）：key → 扣了多少（正数）
static func _cost_before(lg: Array[BattleEvent], i: int) -> Dictionary:
	var fire := lg[i]
	var out := {}
	var j := i - 1
	while j >= 0:
		var e := lg[j]
		if e.name != BattleEvent.RESOURCE_CHANGED or e.side != fire.side or e.time != fire.time or String(e.payload.get("reason", "")) != String(BattleEvent.REASON_COST):
			break
		var k := String(e.payload.get("key", ""))
		out[k] = int(out.get(k, 0)) - e.get_int(&"delta")
		j -= 1
	return out


## 每次额外行动：同件上一次自主出手报的 ready_at 与下一次自主出手的时刻（null = 之后没再自主出手）
static func _schedule_kept(rows: Array) -> Array:
	var out: Array = []
	for i in rows.size():
		var r: Dictionary = rows[i]
		if not r["extra"]:
			continue
		var prev_ready: Variant = null
		var next_auto: Variant = null
		for j in range(i - 1, -1, -1):
			var q: Dictionary = rows[j]
			if q["uid"] == r["uid"] and q["side"] == r["side"] and q["kind"] == String(RuleEngine.KIND_AUTO):
				prev_ready = q["ready_at"] if int(q["ready_at"]) >= 0 else null
				break
		for j in range(i + 1, rows.size()):
			var q: Dictionary = rows[j]
			if q["uid"] == r["uid"] and q["side"] == r["side"] and q["kind"] == String(RuleEngine.KIND_AUTO):
				next_auto = q["time"]
				break
		out.append({"time": r["time"], "uid": r["uid"], "prev_ready": prev_ready, "next_auto": next_auto})
	return out


## 每件（side:uid）按发动类型的次数、消耗与伤害合计
static func _totals(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		var k := "%d:%d" % [r["side"], r["uid"]]
		if not out.has(k):
			out[k] = {}
		var t: Dictionary = out[k]
		var kind: String = r["kind"]
		if not t.has(kind):
			t[kind] = {"n": 0, "stamina": 0, "damage": 0}
		var s: Dictionary = t[kind]
		s["n"] += 1
		s["stamina"] += int((r["cost"] as Dictionary).get(String(BattleStats.RES_STAMINA), 0))
		if r["damage"] == null:
			s["damage"] = null
		elif s["damage"] != null:
			s["damage"] += int(r["damage"])
	return out
