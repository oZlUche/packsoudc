## MOD-560：同一通用地点、同一状态的两份副本上，分别走 RunState.step_to(to) 与 RunState.relocate(合法意图)，逐项记准入与结果：
## 是否放行、旅程拒绝码、离点次数、stepped 的原因、moved 次数、行动点、技能步进（冷却 / 躲避）、阶段、位置、挂起、待战、待付。
## 副本由调用方造（同种子同准备），意图由调用方构造；这里只读，不放宽、不改任何门槛。
class_name Mod560Gate
extends RefCounted


## 局面摘要（比较用）
static func state(run: RunState) -> Dictionary:
	return {"phase": int(run.phase), "at": run.travel.current_id, "clock": run.travel.clock.total,
		"holding": run.travel.is_holding(), "battle": not run.events.pending_battle.is_empty(),
		"ransom": not run.events.pending_ransom.is_empty(), "skills": var_to_str(run.skills.to_dict()) if run.skills != null else "",
		"visited_here": run.map.get_node(run.travel.current_id).is_visited() if run.map.has_node(run.travel.current_id) else false}


## 跑一次 [param act]（无参、返回 bool 的调用），挂上信号记过程
static func observe(run: RunState, act: Callable) -> Dictionary:
	var box := {"leaving": 0, "stepped": [], "moved": 0, "refused": [], "arrived": []}
	var on_leave := func(_id: int) -> void: box.leaving = int(box.leaving) + 1
	var on_step := func(_id: int, reason: StringName) -> void: (box.stepped as Array).append(String(reason))
	var on_move := func(_i: MoveIntent, _f: bool) -> void: box.moved = int(box.moved) + 1
	var on_ref := func(_i: MoveIntent, _w: String, code: StringName) -> void: (box.refused as Array).append(String(code))
	var on_arr := func(id: int, first: bool) -> void: (box.arrived as Array).append([id, first])
	run.leaving.connect(on_leave)
	run.stepped.connect(on_step)
	run.travel.moved.connect(on_move)
	run.travel.refused.connect(on_ref)
	run.arrived.connect(on_arr)
	var before := state(run)
	var ok := bool(act.call())
	var after := state(run)
	run.leaving.disconnect(on_leave)
	run.stepped.disconnect(on_step)
	run.travel.moved.disconnect(on_move)
	run.travel.refused.disconnect(on_ref)
	run.arrived.disconnect(on_arr)
	return {"ok": ok, "leaving": box.leaving, "stepped": box.stepped, "moved": box.moved, "refused": box.refused,
		"arrived": box.arrived, "spent": after.clock - before.clock, "skills_ticked": after.skills != before.skills,
		"before": before, "after": after}


## 两份副本：A 走 step_to(to)，B 走 relocate(intent)。返回两行与不同的键
static func pair(run_a: RunState, run_b: RunState, to_id: int, intent: MoveIntent, raw: Variant = {}) -> Dictionary:
	var cfg := Mod560Keys.resolve(raw)
	if not cfg.on:
		return {"own": "off", "why": cfg.why, "step_ok": run_a.step_to(to_id), "relocate_ok": run_b.relocate(intent)}
	var a := observe(run_a, func() -> bool: return run_a.step_to(to_id))
	var b := observe(run_b, func() -> bool: return run_b.relocate(intent))
	var diff: Array = []
	for k in ["ok", "leaving", "stepped", "moved", "refused", "arrived", "spent", "skills_ticked"]:
		if var_to_str(a[k]) != var_to_str(b[k]):
			diff.append(k)
	for k in a.after:
		if var_to_str(a.after[k]) != var_to_str(b.after[k]):
			diff.append("after." + k)
	return {"own": "on", "to": to_id, "intent": intent.to_dict() if intent != null else {}, "step": a, "relocate": b, "diff": diff}


## 准入分类：[param row] 是 observe 的一行。entry = 宿主入口直接拒（没离点、没发 refused）；travel = 旅程拒（发了 refused）；
## moved = 动了；held = 动了但进点挂起
static func verdict(row: Dictionary) -> String:
	if not bool(row.ok):
		return "travel" if not (row.refused as Array).is_empty() else "entry"
	return "held" if bool(row.after.holding) else "moved"
