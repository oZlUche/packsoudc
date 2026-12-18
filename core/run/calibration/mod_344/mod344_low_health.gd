## MOD-344：战斗低血持续时间与首个资源不足时刻 —— 从逐条日志独立重建，和 [method BattleMetrics.of] 对账。
## 每方：低血时间段（进 / 出 / 是否到终局还开着）、累计低血时间、最低生命比例、首次低血、首次造成伤害、
## 首次跳过出手（任何原因）与首次因资源不足跳过（带缺的资源）。止于逐场统计，不改阈值、回复、实战或回放。
##
## 量不出来和量出来是 0 分开写：没有生命事件 → 最低比例、首次低血、低血时间都是 [constant UNKNOWN]（BattleMetrics 那边低血时间写 0）；
## 有生命事件但一直没低过 → 低血时间 0.0、首次低血 [constant NONE]。生命上限是 0 算 0 比例（倒下），和 BattleMetrics 一致
class_name Mod344LowHealth
extends RefCounted

const UNKNOWN := "unknown"
const NONE := "none"
## 阈值照搬，不另设
const LOW_HP := BattleMetrics.LOW_HP


## 一场 → 双方各一份
static func rebuild(result: BattleResult) -> Array[Dictionary]:
	var out: Array[Dictionary] = [_blank(), _blank()]
	var dur := result.duration_sec()
	var open: Array = [null, null]
	for e in result.log:
		if e.side != 0 and e.side != 1:
			if e.name == BattleEvent.DAMAGE:
				_damage(out, e)
			continue
		var t := StatMath.to_float(e.time)
		var me := out[e.side]
		match e.name:
			BattleEvent.ITEM_SKIPPED:
				me["skips"] = int(me["skips"]) + 1
				if me["first_skip"] is String:
					me["first_skip"] = t
				var short := String(e.payload.get(RuleEngine.SHORT, ""))
				if short != "":
					me["short_skips"] = int(me["short_skips"]) + 1
					if me["first_short"] is String:
						me["first_short"] = t
						me["first_short_key"] = short
			BattleEvent.DAMAGE:
				_damage(out, e)
			BattleEvent.RESOURCE_CHANGED:
				if String(e.payload.get("key", "")) != "hp":
					continue
				me["hp_events"] = int(me["hp_events"]) + 1
				var mx := float(e.payload.get("max", 0))
				var r := float(e.payload.get("current", 0)) / mx if mx > 0.0 else 0.0
				if mx <= 0.0:
					me["zero_max"] = int(me["zero_max"]) + 1
				me["min_hp"] = r if me["min_hp"] is String else minf(float(me["min_hp"]), r)
				if r < LOW_HP:
					if me["first_low"] is String:
						me["first_low"] = t
					if open[e.side] == null:
						open[e.side] = t
				elif open[e.side] != null:
					(me["segments"] as Array).append({"from": float(open[e.side]), "to": t, "open": false})
					open[e.side] = null
	for s in 2:
		var me := out[s]
		if open[s] != null:
			(me["segments"] as Array).append({"from": float(open[s]), "to": dur, "open": true})
		if int(me["hp_events"]) == 0:
			continue
		var total := 0.0
		for seg in me["segments"]:
			total += float(seg["to"]) - float(seg["from"])
		me["low_time"] = total
		if me["first_low"] is String:
			me["first_low"] = NONE
		me["low_at_end"] = open[s] != null
	for s in 2:
		var end: Variant = BattleMetrics.hp_ratio(result, s)
		out[s]["hp_end"] = UNKNOWN if end == null else end
		if out[s]["first_damage"] is String and out[s]["first_damage"] == UNKNOWN:
			out[s]["first_damage"] = NONE
		if out[s]["first_skip"] is String and out[s]["first_skip"] == UNKNOWN:
			out[s]["first_skip"] = NONE
		if out[s]["first_short"] is String and out[s]["first_short"] == UNKNOWN:
			out[s]["first_short"] = NONE
	return out


## 和 BattleMetrics 同名几项逐项比：返回不一致的 ["side:键 我的 / 它的"]（[param tol] 秒或比例的容差）。
## 量不出来的低血时间：我写 unknown，它写 0 —— 记成已知差别 `low_time_unknown`，不算不一致
static func compare(mine: Array[Dictionary], metrics: Dictionary, tol := 0.0005) -> Dictionary:
	var diffs: Array[String] = []
	var known: Array[String] = []
	for s in 2:
		var me := mine[s]
		_cmp(diffs, s, "first_low_hp", _plain(me["first_low"]), (metrics["first_low_hp"] as Array)[s], tol)
		_cmp(diffs, s, "min_hp", _plain(me["min_hp"]), (metrics["min_hp"] as Array)[s], tol)
		_cmp(diffs, s, "first_damage", _plain(me["first_damage"]), (metrics["first_damage"] as Array)[s], tol)
		_cmp(diffs, s, "first_skip", _plain(me["first_skip"]), (metrics["first_skip"] as Array)[s], tol)
		_cmp(diffs, s, "skipped", me["skips"], (metrics["skipped"] as Array)[s], 0.0)
		_cmp(diffs, s, "hp_end", _plain(me["hp_end"]), (metrics["hp_end"] as Array)[s], tol)
		var theirs := float((metrics["low_hp_time"] as Array)[s])
		if me["low_time"] is String:
			if absf(theirs) > tol:
				diffs.append("%d:low_hp_time %s / %s" % [s, me["low_time"], theirs])
			else:
				known.append("%d:low_time_unknown" % s)
		else:
			_cmp(diffs, s, "low_hp_time", me["low_time"], theirs, tol)
	return {"same": diffs.is_empty(), "diffs": diffs, "known": known}


## 终局快照和最后一段对得上没有：快照低于阈值，当且仅当最后一段到终局还开着（量不出来的跳过）
static func end_agrees(side: Dictionary) -> Variant:
	if side["hp_end"] is String or side["low_time"] is String:
		return null
	return (float(side["hp_end"]) < LOW_HP) == bool(side["low_at_end"])


static func _blank() -> Dictionary:
	return {"segments": [], "low_time": UNKNOWN, "first_low": UNKNOWN, "min_hp": UNKNOWN, "low_at_end": false,
		"hp_events": 0, "zero_max": 0, "first_damage": UNKNOWN, "first_skip": UNKNOWN, "skips": 0,
		"first_short": UNKNOWN, "first_short_key": "", "short_skips": 0, "hp_end": UNKNOWN}


## 真扣了血的那条才算「造成伤害」：没被取消、数额大于 0、来源是 0 / 1
static func _damage(out: Array[Dictionary], e: BattleEvent) -> void:
	if e.payload.get("cancelled", false) or absi(e.get_int(&"amount")) <= 0:
		return
	var src := int(e.payload.get("source_side", -1))
	if src != 0 and src != 1:
		return
	if out[src]["first_damage"] is String:
		out[src]["first_damage"] = StatMath.to_float(e.time)


## 我这边的「量不出来 / 没发生」都对应 BattleMetrics 的 null
static func _plain(v: Variant) -> Variant:
	return null if v is String else v


static func _cmp(diffs: Array[String], s: int, key: String, a: Variant, b: Variant, tol: float) -> void:
	if a == null and b == null:
		return
	if a == null or b == null or absf(float(a) - float(b)) > tol:
		diffs.append("%d:%s %s / %s" % [s, key, a, b])
