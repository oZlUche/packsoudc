## MOD-283 单座神坛献祭的点数与实际经验：沿原 [method AltarModule.offer] 与 [method LevelModule.offer_at]。
##
## [method preview] 只读：有效件数（献祭值 > 0 的）、逐件点数、原始点数、这一座剩多少额度（上限 − 已献）、这次进得了几点、难度系数、
## 预计实际经验（四舍五入同原）、超出照献不涨的点数、信仰记录会记多少（原样记原始点数）、会给几条委托通知、等级会到几。
## 不调任何会触发回调的函数（不发信号、不记委托、不写节点）。
## [method offer] 调原 offer 一次，前后对账：返回的经验 = 预计；经验池增量 = 进得了的点 × 系数；这一座已献增加 = 进得了的点；
## 信仰记录多一条且 = 原始点数（有效件时）；委托通知条数 = 预计；件数与点数相符。已达上限照原样献（不涨经验、仍记信仰、仍关神坛）。
## 不重做物品销毁（原 offer 也不销毁，由调用方拿走）与特殊仪式。
class_name Mod283Offer
extends RefCounted


static func _cap(run: RunState) -> int:
	var lv := LevelModule.of(run)
	return lv.rules().offering_cap if lv != null else -1


## 原 offer 用哪个点：给了就用给的，没给用神坛开着的那个点
static func _at(run: RunState, at_node: MapNode) -> MapNode:
	if at_node != null:
		return at_node
	var altar := AltarModule.of(run)
	if altar == null or run.map == null or altar.node < 0 or not run.map.has_node(altar.node):
		return null
	return run.map.get_node(altar.node)


static func _notify_rows(run: RunState, at: MapNode) -> int:
	var cm := CommissionModule.of(run)
	if cm == null or cm.paused:
		return 0
	var n := 0
	var key := "%s/altar:%d" % [run.run_id, at.id if at != null else -1]
	for pair in cm.waiting(&"altar_offer"):
		if not cm._has_row((pair[0] as CommissionDef).id, int(pair[1]), key):
			n += 1
	return n


## 只读预览：{ok, why, count, items（[id, 点数]）, raw, cap, offered, room, got, over, mult, xp, faith_note, notify, level_before, level_after, closes}
static func preview(run: RunState, insts: Array, at_node: MapNode = null) -> Dictionary:
	var out := {"ok": false, "why": "", "count": 0, "items": [], "raw": 0, "cap": -1, "offered": 0, "room": 0, "got": 0, "over": 0, "mult": 1.0,
		"xp": 0, "faith_note": 0, "notify": 0, "level_before": 0, "level_after": 0, "closes": false}
	var altar := AltarModule.of(run)
	if run == null or altar == null:
		out["why"] = "no_altar"
		return out
	var def := run.active_faith()
	if altar.paused or def == null:
		out["why"] = "paused" if altar.paused else "no_faith"
		return out
	for inst in insts:
		var it := inst as ItemInstance
		if it == null or it.def == null:
			continue
		var v := def.offering_value(it.def)
		(out["items"] as Array).append([String(it.def.id), v])
		if v <= 0:
			continue
		out["raw"] = int(out["raw"]) + v
		out["count"] = int(out["count"]) + 1
	if int(out["raw"]) <= 0:
		out["why"] = "nothing"
		return out
	var at := _at(run, at_node)
	var lv := LevelModule.of(run)
	out["closes"] = true
	out["notify"] = _notify_rows(run, at)
	if lv == null:
		out["xp"] = int(out["raw"])
		out["faith_note"] = int(out["raw"])
		out["ok"] = true
		return out
	out["cap"] = _cap(run)
	out["offered"] = int(at.content.get("altar_offered", 0)) if at != null else 0
	out["room"] = maxi(0, int(out["cap"]) - int(out["offered"]))
	out["level_before"] = lv.level()
	if lv.paused:
		out["why"] = "level_paused"
		out["faith_note"] = int(out["raw"])
		out["ok"] = true
		out["level_after"] = lv.level()
		return out
	out["got"] = mini(int(out["raw"]), int(out["room"]))
	out["over"] = int(out["raw"]) - int(out["got"])
	out["mult"] = lv.mult()
	var gained := float(out["got"]) * lv.mult() if int(out["got"]) > 0 else 0.0
	out["xp"] = roundi(gained)
	out["faith_note"] = int(out["raw"])
	var save_xp := lv.xp
	lv.xp = save_xp + gained
	out["level_after"] = lv.level()
	lv.xp = save_xp
	out["why"] = "full" if int(out["room"]) <= 0 else ("capped" if int(out["over"]) > 0 else "")
	out["ok"] = true
	return out


## 真献：{ok, why, preview, out（原 offer 的返回）, xp_delta, offered_delta, faith_rows, notify, diff}
static func offer(run: RunState, insts: Array, at_node: MapNode = null, cfg: Mod283Config = null) -> Dictionary:
	var altar := AltarModule.of(run)
	if altar == null:
		return {"ok": false, "why": "no_altar", "preview": {}, "out": {}, "diff": []}
	if cfg != null and cfg.why() != "":
		return {"ok": true, "why": "plain:" + cfg.why(), "preview": {}, "out": altar.offer(insts, at_node), "diff": []}
	var pv := preview(run, insts, at_node)
	var at := _at(run, at_node)
	var lv := LevelModule.of(run)
	var xp0 := lv.xp if lv != null else 0.0
	var hist0 := lv.history.size() if lv != null else 0
	var off0 := int(at.content.get("altar_offered", 0)) if at != null else 0
	var faith0 := run.faith_power.history.size() if run.faith_power != null else 0
	var cm := CommissionModule.of(run)
	var rows0 := cm.rows.size() if cm != null else 0
	var out := altar.offer(insts, at_node)
	var xp_delta := (lv.xp - xp0) if lv != null else 0.0
	var off_delta := (int(at.content.get("altar_offered", 0)) if at != null else 0) - off0
	var faith_rows := (run.faith_power.history.size() if run.faith_power != null else 0) - faith0
	var notify := (cm.rows.size() if cm != null else 0) - rows0
	var diff: Array = []
	if int(out["count"]) != int(pv["count"]) or int(out["points"]) != int(pv["raw"]):
		diff.append("count_points")
	if int(out["xp"]) != int(pv["xp"]):
		diff.append("xp:%d!=%d" % [int(out["xp"]), int(pv["xp"])])
	if lv != null and absf(xp_delta - float(pv["got"]) * float(pv["mult"])) > 0.001 and String(pv["why"]) != "level_paused":
		diff.append("pool:%s" % str(xp_delta))
	if lv != null and off_delta != int(pv["got"]):
		diff.append("offered:%d!=%d" % [off_delta, int(pv["got"])])
	if lv != null and int(pv["got"]) > 0 and lv.history.size() - hist0 != 1:
		diff.append("level_history")
	var want_faith := 1 if int(pv["faith_note"]) > 0 and lv != null else 0
	if lv != null and faith_rows != want_faith:
		diff.append("faith_rows:%d" % faith_rows)
	if lv != null and want_faith == 1 and int(run.faith_power.history[-1].get("gained", -1)) != int(pv["faith_note"]):
		diff.append("faith_note")
	if notify != int(pv["notify"]):
		diff.append("notify:%d!=%d" % [notify, int(pv["notify"])])
	return {"ok": diff.is_empty(), "why": String(pv["why"]) if diff.is_empty() else "verify_failed", "preview": pv, "out": out, "xp_delta": xp_delta,
		"offered_delta": off_delta, "faith_rows": faith_rows, "notify": notify, "diff": diff}
