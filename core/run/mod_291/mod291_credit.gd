## MOD-291 行为经验与实际升级进账：沿原 [method FaithPower.credit] → [method FaithPower._add] → [method LevelModule.gain]，
## 记同一件事的有效信仰、各条 deed 原值、合计、实际进账（乘难度系数）、跨级与两份历史；没装成长模块时走每位神一池的后备点数。
## 献祭（offering，神坛另算上限，见 MOD-283）与升级选牌不在这里。不改经验曲线。
## [method explain] 只问不记（deed 无状态，可重复问）；[method credit] 调原 credit 一次再对账；[method read] 只读历史，不授予。
class_name Mod291Credit
extends RefCounted

const EXCLUDED := [&"offering"]


static func _def(run: RunState, faith_id: StringName) -> FaithDef:
	return run.active_faith() if faith_id == &"?" else run.faith_defs.get(faith_id, null)


static func explain(run: RunState, event: StringName, payload: Dictionary = {}, faith_id: StringName = &"?") -> Dictionary:
	if run == null or run.faith_power == null:
		return {"ok": false, "why": "no_run", "gained": 0, "deeds": []}
	if EXCLUDED.has(event):
		return {"ok": false, "why": "excluded", "gained": 0, "deeds": []}
	var def := _def(run, faith_id)
	var lv := LevelModule.of(run)
	var base := {"ok": true, "event": String(event), "faith": String(def.id) if def != null else "", "snapshot": faith_id != &"?",
		"mode": "level" if lv != null else "fallback"}
	if def == null:
		base.merge({"why": "no_faith", "gained": 0, "deeds": [], "xp_expect": 0.0, "records": false})
		return base
	var deeds: Array = []
	var raw_sum := 0
	var gained := 0
	for i in def.deeds.size():
		var deed := def.deeds[i] as FaithDeed
		if deed == null:
			continue
		var raw := deed.gain(event, payload)
		raw_sum += raw
		gained += maxi(0, raw)
		deeds.append({"i": i, "kind": String(deed.get_script().get_global_name()), "key": String(deed.get("key")) if "key" in deed else "",
			"raw": raw, "counted": maxi(0, raw), "hit": raw > 0})
	base["deeds"] = deeds
	base["raw_sum"] = raw_sum
	base["gained"] = gained
	base["hits"] = deeds.filter(func(d): return bool(d["hit"])).size()
	base["records"] = gained > 0
	if gained <= 0:
		base["why"] = "nothing"
		base["xp_expect"] = 0.0
		return base
	base["why"] = ""
	if lv == null:
		base["xp_expect"] = 0.0
		base["points_before"] = int(run.faith_power.points.get(String(def.id), 0))
		base["points_after"] = int(base["points_before"]) + gained
		return base
	var stop := lv.paused or not run.xp_allowed(LevelModule.SRC_FAITH)
	var mult := lv.mult()
	var got := 0.0 if stop else float(gained) * mult
	base["paused"] = lv.paused
	base["mult"] = mult
	base["xp_before"] = lv.xp
	base["xp_expect"] = got
	base["level_before"] = lv.level()
	base["level_after"] = lv.rules().level_of(lv.xp + got)
	if stop:
		base["why"] = "level_paused"     # 原样：credit 仍返回点数、仍记信仰历史并发 changed，经验池不动
	return base


## 原 credit 一次 + 对账：返回值、经验增量、两份历史各几行、changed 几次、升了哪几级、后备点数
static func credit(run: RunState, event: StringName, payload: Dictionary = {}, faith_id: StringName = &"?", cfg: Mod291Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": true, "why": "plain:" + cw, "ret": run.faith_power.credit(event, payload, faith_id) if run != null and run.faith_power != null else 0}
	var ex := explain(run, event, payload, faith_id)
	if String(ex["why"]) in ["no_run", "excluded"]:
		return {"ok": false, "why": ex["why"], "explain": ex}
	var fp := run.faith_power
	var lv := LevelModule.of(run)
	var xp0 := lv.xp if lv != null else 0.0
	var lv_rows0 := lv.history.size() if lv != null else 0
	var fp_rows0 := fp.history.size()
	var pts0: Dictionary = fp.points.duplicate()
	var box := {"changed": 0, "leveled": []}
	var on_changed := func(_id: StringName, _p: int) -> void: box["changed"] = int(box["changed"]) + 1
	var on_level := func(n: int) -> void: (box["leveled"] as Array).append(n)
	fp.changed.connect(on_changed)
	if lv != null:
		lv.leveled.connect(on_level)
	var ret := fp.credit(event, payload, faith_id)
	fp.changed.disconnect(on_changed)
	if lv != null:
		lv.leveled.disconnect(on_level)
	var gained := int(ex["gained"])
	var xp_delta := (lv.xp - xp0) if lv != null else 0.0
	var fp_rows := fp.history.size() - fp_rows0
	var lv_rows := (lv.history.size() - lv_rows0) if lv != null else 0
	var diff: Array = []
	if ret != gained:
		diff.append({"what": "ret", "want": gained, "got": ret})
	if not is_equal_approx(xp_delta, float(ex.get("xp_expect", 0.0))):
		diff.append({"what": "xp", "want": ex.get("xp_expect", 0.0), "got": xp_delta})
	if fp_rows != (1 if gained > 0 else 0):
		diff.append({"what": "faith_rows", "got": fp_rows})
	if lv != null and lv_rows != (1 if float(ex.get("xp_expect", 0.0)) > 0.0 else 0):
		diff.append({"what": "level_rows", "got": lv_rows})
	if int(box["changed"]) != (1 if gained > 0 else 0):
		diff.append({"what": "changed", "got": box["changed"]})
	var row: Dictionary = fp.history[-1] if fp_rows > 0 else {}
	if fp_rows > 0 and (int(row.get("gained", -1)) != gained or String(row.get("event", "")) != String(event) or String(row.get("faith", "")) != String(ex["faith"])):
		diff.append({"what": "faith_row", "row": row})
	if lv != null and lv_rows > 0:
		var lrow: Dictionary = lv.history[-1]
		if String(lrow.get("source", "")) != "%s:%s:%s" % [LevelModule.SRC_FAITH, ex["faith"], event]:
			diff.append({"what": "level_source", "row": lrow})
	if lv != null and lv.level() != int(ex.get("level_after", lv.level())):
		diff.append({"what": "level", "want": ex.get("level_after"), "got": lv.level()})
	var pts_delta := 0
	if lv == null and gained > 0:
		pts_delta = int(fp.points.get(String(ex["faith"]), 0)) - int(pts0.get(String(ex["faith"]), 0))
		if pts_delta != gained:
			diff.append({"what": "points", "want": gained, "got": pts_delta})
	return {"ok": diff.is_empty(), "why": ex["why"], "explain": ex, "ret": ret, "xp_delta": xp_delta, "faith_rows": fp_rows, "level_rows": lv_rows,
		"changed": box["changed"], "leveled": box["leveled"], "points_delta": pts_delta, "diff": diff}


## 读回：信仰历史逐行，配上经验历史里同一笔（source = faith:神:事，按先后对上）。只读，不授予、不发信号
static func read(run: RunState) -> Dictionary:
	if run == null or run.faith_power == null:
		return {"rows": [], "xp": 0.0}
	var lv := LevelModule.of(run)
	var pool: Array = []
	if lv != null:
		for i in lv.history.size():
			var src := String(lv.history[i].get("source", ""))
			if src.begins_with(String(LevelModule.SRC_FAITH) + ":"):
				pool.append(i)
	var rows: Array = []
	var at := 0
	for r in run.faith_power.history:
		var ev := String(r.get("event", ""))
		if EXCLUDED.has(StringName(ev)):
			continue
		var row := {"step": int(r.get("step", 0)), "faith": String(r.get("faith", "")), "event": ev, "raw": int(r.get("gained", 0))}
		var want := "%s:%s:%s" % [LevelModule.SRC_FAITH, row["faith"], ev]
		row["xp"] = null
		while at < pool.size():
			var lr: Dictionary = lv.history[pool[at]]
			at += 1
			if String(lr.get("source", "")) == want:
				row["xp"] = float(lr.get("gained", 0.0))
				row["level"] = int(lr.get("level", 0))
				break
		rows.append(row)
	return {"rows": rows, "xp": lv.xp if lv != null else 0.0, "points": run.faith_power.points.duplicate()}
