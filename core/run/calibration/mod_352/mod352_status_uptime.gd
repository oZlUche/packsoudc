## MOD-352：战斗状态的层数均值与持续占比 —— 沿 [method AssumptionStats.of] 和 [method AssumptionStats._spans] 的口径独立重建，
## 从开战快照的层数、逐条增减层事件到终局，按状态逐段记下 [起, 止, 层数]，求在场秒与层数 × 秒，
## 分开核对：对手（1 号）身上可叠层状态的平均层数（`assumed_stacks`）、我方（0 号）身上不可叠层状态的平均在场占比（`persist_share`）。
## 只读日志：不改效果或权重，结果不写回原日志。
##
## 分类依据逐个记下：有定义按 [method BuffDef.is_stackable]（`def`）；没定义（回放存档读回来的）层数到过 2 算可叠层（`peak`）。
## 缺测与有效零值分开：一种合格的状态都没有 → [constant UNKNOWN]（AssumptionStats 那边是不写这个键）；
## 状态上过但没有一段有效时段（同刻上下、层数一直 0）→ 记在 `empty` 里、不进分母
class_name Mod352StatusUptime
extends RefCounted

const UNKNOWN := "unknown"
const BY_DEF := "def"
const BY_PEAK := "peak"


## [param side] 身上每种状态一份：{id: {"segments": [{from, to, stacks}], "present", "area", "peak", "start", "stackable", "by"}}
static func spans(result: BattleResult, side: int) -> Dictionary:
	var dur := result.duration_sec()
	var out := {}
	var start: Dictionary = {}
	var sides: Array = result.initial.get("sides", [])
	if side < sides.size():
		start = (sides[side] as Dictionary).get("buffs", {})
	var cur := {}
	var since := {}
	for id in start:
		var k := String(id)
		_ensure(out, k)
		out[k]["start"] = int(start[id])
		out[k]["peak"] = int(start[id])
		cur[k] = int(start[id])
		since[k] = 0.0
	for e in result.log:
		if e.side != side or (e.name != BattleEvent.STATUS_STACKED and e.name != BattleEvent.STATUS_UNSTACKED):
			continue
		var k := String(e.payload.get("buff", ""))
		if k == "":
			continue
		var t := StatMath.to_float(e.time)
		_ensure(out, k)
		if cur.has(k):
			_seg(out[k], float(since[k]), t, int(cur[k]))
		cur[k] = maxi(0, int(e.payload.get("stacks", 0)))
		since[k] = t
		out[k]["peak"] = maxi(int(out[k]["peak"]), int(cur[k]))
	for k in cur:
		_seg(out[k], float(since[k]), dur, int(cur[k]))
	for k in out:
		var def: BuffDef = result.buffs.get(StringName(k), null)
		out[k]["by"] = BY_DEF if def != null else BY_PEAK
		out[k]["stackable"] = def.is_stackable() if def != null else int(out[k]["peak"]) > 1
		var present := 0.0
		var area := 0.0
		for s in out[k]["segments"]:
			var span := float(s["to"]) - float(s["from"])
			present += span
			area += span * float(s["stacks"])
		out[k]["present"] = present
		out[k]["area"] = area
	return out


## 一场 → 两个口径的重建结果
static func rebuild(result: BattleResult) -> Dictionary:
	var dur := result.duration_sec()
	var foe := spans(result, 1)
	var mine := spans(result, 0)
	var out := {"duration": dur, "assumed_stacks": UNKNOWN, "persist_share": UNKNOWN,
		"stacks_used": [], "persist_used": [], "empty": [], "area": 0.0, "present": 0.0}
	if dur <= 0.0:
		return out
	var area := 0.0
	var present := 0.0
	for k in foe:
		var s: Dictionary = foe[k]
		if not bool(s["stackable"]):
			continue
		if float(s["present"]) <= 0.0:
			(out["empty"] as Array).append("1:%s" % k)
			continue
		area += float(s["area"])
		present += float(s["present"])
		(out["stacks_used"] as Array).append(k)
	out["area"] = area
	out["present"] = present
	if present > 0.0:
		out["assumed_stacks"] = area / present
	var shares := 0.0
	for k in mine:
		var s: Dictionary = mine[k]
		if bool(s["stackable"]):
			continue
		if float(s["present"]) <= 0.0:
			(out["empty"] as Array).append("0:%s" % k)
			continue
		shares += float(s["present"]) / dur
		(out["persist_used"] as Array).append(k)
	if not (out["persist_used"] as Array).is_empty():
		out["persist_share"] = clampf(shares / float((out["persist_used"] as Array).size()), 0.0, 1.0)
	return out


## 和 AssumptionStats 逐项比：两个均值（缺测 = 对面不写键），再逐个状态比在场秒和面积（对 _spans）。返回 {"same", "diffs"}
static func compare(result: BattleResult, tol := 0.0005) -> Dictionary:
	var mine := rebuild(result)
	var row := AssumptionStats.of(result)
	var diffs: Array[String] = []
	for key in ["assumed_stacks", "persist_share"]:
		var a: Variant = mine[key]
		if a is String:
			if row.has(key):
				diffs.append("%s %s / %s" % [key, a, row[key]])
		elif not row.has(key) or absf(float(a) - float(row[key])) > tol:
			diffs.append("%s %s / %s" % [key, a, row.get(key, "-")])
	var dur := result.duration_sec()
	for pair in [[1, true], [0, false]]:
		var theirs := AssumptionStats._spans(result, int(pair[0]), dur, bool(pair[1]))
		var ours := spans(result, int(pair[0]))
		for k in ours:
			var s: Dictionary = ours[k]
			if bool(s["stackable"]) != bool(pair[1]) or float(s["present"]) <= 0.0:
				continue
			if not theirs.has(k):
				diffs.append("%d:%s 只在我这边" % [pair[0], k])
				continue
			if absf(float(s["present"]) - float(theirs[k]["present"])) > tol or absf(float(s["area"]) - float(theirs[k]["area"])) > tol:
				diffs.append("%d:%s present/area %s,%s / %s,%s" % [pair[0], k, s["present"], s["area"], theirs[k]["present"], theirs[k]["area"]])
		for k in theirs:
			if not ours.has(k) or float(ours[k]["present"]) <= 0.0:
				diffs.append("%d:%s 只在 AssumptionStats" % [pair[0], k])
	return {"same": diffs.is_empty(), "diffs": diffs, "mine": mine}


## 日志的指纹（核「结果不写回原日志」）
static func log_print(result: BattleResult) -> String:
	var rows: Array = []
	for e in result.log:
		rows.append([String(e.name), e.time, e.side, e.payload])
	return var_to_str(rows).md5_text()


static func _ensure(out: Dictionary, k: String) -> void:
	if not out.has(k):
		out[k] = {"segments": [], "present": 0.0, "area": 0.0, "peak": 0, "start": 0, "stackable": false, "by": ""}


## 一段：层数大于 0、长度大于 0 才算
static func _seg(row: Dictionary, from: float, to: float, n: int) -> void:
	if n <= 0 or to <= from:
		return
	(row["segments"] as Array).append({"from": from, "to": to, "stacks": n})
