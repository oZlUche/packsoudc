## MOD-254：攻击改型与元素加成顺序的只读追踪，照 DamageResolver.resolve 的步骤：
## 1a 出手方改型（converting 那一遍受伤前派发，只放行攻方的改型规则）→ 1b 攻方类型乘区（按改型后的类型取一条轴，乘原值）
## → 2 常规受伤前（守方也能改型）→ 通知用最后的类型。中间态只在内部日志（BattleTrace）里：每次受伤前派发记当时的类型，
## 管线记录给进管线前的原值与乘区后的原值；没有内部日志就只剩通知类型，其余标 unknown。不重派、不改出手次序。
class_name Mod254Types
extends RefCounted

const K := preload("res://core/run/mod_254/mod254_keys.gd")


static func _key(victim: int, source: int, uid: int) -> String:
	return "%d|%d|%d" % [victim, source, uid]


## 从内部日志拼出每包：{dispatch_types, final, raw_in, raw}，按管线记录的顺序
static func packets_of(trace: BattleTrace) -> Array:
	var open: Array = []     # [{key, types}]
	var out: Array = []
	for t in trace.entries:
		var kind := String(t["kind"])
		var d: Dictionary = t["data"]
		if kind == BattleTrace.EVENT and String(d.get("name", "")) == String(BattleEvent.BEFORE_DAMAGE):
			var p: Dictionary = d.get("payload", {})
			var k := _key(int(t["side"]), int(p.get("source_side", -1)), int(p.get("uid", 0)))
			var hit := -1
			for i in range(open.size() - 1, -1, -1):
				if open[i]["key"] == k:
					hit = i
					break
			if hit < 0:
				open.append({"key": k, "types": []})
				hit = open.size() - 1
			(open[hit]["types"] as Array).append(String(p.get("type", "")))
		elif kind == BattleTrace.DAMAGE:
			var k2 := _key(int(d.get("victim", -1)), int(d.get("source_side", -1)), int(d.get("uid", 0)))
			var types: Array = []
			for i in range(open.size() - 1, -1, -1):
				if open[i]["key"] == k2:
					types = open[i]["types"]
					open.remove_at(i)
					break
			out.append({"dispatch_types": types, "final": String(d.get("type", "")), "raw_in": int(d.get("raw_in", 0)),
				"raw": int(d.get("raw", 0)), "route": int(d.get("route", -1)), "source": int(d.get("source_side", -1)), "victim": int(d.get("victim", -1))})
	return out


## 每包伤害（原日志 damage 事件）一行；[param trace] 为空时中间态全标 unknown
static func read(r: BattleResult, trace: BattleTrace = null, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out := {"on": k["on"], "why": k["why"]}
	if not bool(k["on"]):
		return out
	var steps: Array = packets_of(trace) if trace != null else []
	var rows: Array = []
	var n := 0
	for i in r.log.size():
		var e := r.log[i]
		if e.name != BattleEvent.DAMAGE:
			continue
		var row := {"event": i, "at": e.time, "victim": e.side, "source": e.get_int(&"source_side", -1), "uid": e.get_int(&"uid"),
			"notify": String(e.payload.get("type", "")), "pure": e.get_bool(&"pure"), "amount": e.get_int(&"amount"),
			"orig": "unknown", "attacker_type": "unknown", "boost_axis": "unknown", "boosts": "unknown", "why": "no_trace"}
		if trace != null:
			row["why"] = "unmatched"
			if n < steps.size():
				var s: Dictionary = steps[n]
				var types: Array = s["dispatch_types"]
				if s["final"] == row["notify"] and int(s["victim"]) == e.side and not types.is_empty():
					var two := types.size() >= 2
					row["orig"] = types[0]
					row["attacker_type"] = types[1] if two else types[0]
					row["converted_by_attacker"] = two and types[1] != types[0]
					row["converted_after"] = s["final"] != row["attacker_type"] and not row["pure"]
					row["passes"] = types.size()
					var axis: StringName = StatAxes.TYPE_AXIS.get(StringName(row["attacker_type"]), &"")
					row["boost_axis"] = String(axis)
					row["boosts"] = 1 if int(s["raw"]) != int(s["raw_in"]) else 0
					row["raw_in"] = s["raw_in"]
					row["raw"] = s["raw"]
					row["why"] = ""
			n += 1
		rows.append(row)
	out["rows"] = rows
	return out
