## MOD-159：局中切换模块与设置保存（候选，不改 GameFlow / RunState / 各模块 / 设置存档）。
##
## 原链路：[method GameFlow.set_module_enabled]（设置面板唯一入口）先判已知（注册表或标准清单，或本局装着），
## 再写共享设置 `module_switches` 并落盘；写失败回滚设置、返回 false、不碰当局。写成且有没结束的局时调
## [method RunState.set_module_enabled]，但**不看它的返回**：本局没装、章节与难度清单也给不出这一项时，当局什么都没变，
## 原入口仍回报 true。当局生效时：暂停记步数（恢复时补算跳过的步）、模块 paused、猎手让出 / 接回事件槽、重算负重、
## 发 module_enabled_changed；GameFlow 再按屏收猎手提示或关保险箱 / 祭坛叠层。冻结子项（items.* / progress.* 等带点的键）
## 不是模块，原入口不认，开局时已拍快照（MOD-10），局中不动。
## 这里在外面加：
## - [method look]：只读资格与预计结果 —— refuse（空 / 未知 / 冻结子项）、noop（设置与当局都已是目标）、save_only（无局 / 已结束）、
##   live（当局装着或清单能装）、pending（设置会写，但本局装不上：等下一局 / 续玩按设置）；附凭据；
## - [method apply]：凭据复核后调原入口一次，按四种状态如实回报（写失败 = write_failed、设置与当局都不变；
##   本局装不上 = pending，不报已生效），并核信号次数、别项暂停与猎手待办没被清、界面叠层变化。
class_name Mod159Switch
extends RefCounted

const ST_REFUSE := "refuse"
const ST_NOOP := "noop"
const ST_SAVE_ONLY := "save_only"
const ST_LIVE := "live"
const ST_PENDING := "pending"
## pending 的说明键：已保存，待适用局生效
const WAIT_RUN := "saved_wait_run"
const ST_WRITE_FAILED := "write_failed"

const WHY_EMPTY := "empty"
const WHY_UNKNOWN := "unknown"
const WHY_FROZEN := "frozen"
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"


## 原入口认不认这个键（与 GameFlow 同一判断）
static func known(flow: GameFlow, mid: StringName) -> bool:
	if mid == &"":
		return false
	if RunRegistry.has_type(&"run_module", mid) or not RunModules.standard({}, mid).is_empty():
		return true
	return flow != null and flow.run != null and flow.run.modules.has(mid)


static func look(flow: GameFlow, mid: StringName, enabled: bool) -> Dictionary:
	if flow == null:
		return {"why": WHY_BAD, "ticket": {}}
	var key := String(mid)
	var out := {"why": "", "id": key, "want": enabled, "setting": flow.module_switches.get(key, null),
		"bad": flow.settings != null and flow.settings.module_switch_bad.has(key), "frozen": key.contains(".")}
	var run := flow.run
	var live_run := run != null and not run.is_over()
	var rs := {"present": run != null, "over": run != null and run.is_over()}
	if run != null:
		rs["status"] = run.module_status(mid)
		rs["installed"] = run._installed_ids.has(mid)
		rs["can_install"] = bool(rs["installed"]) or run._candidate(mid) != null
	out["run"] = rs
	var state := ""
	var why := ""
	if mid == &"":
		state = ST_REFUSE
		why = WHY_EMPTY
	elif bool(out["frozen"]) and not known(flow, mid):
		state = ST_REFUSE
		why = WHY_FROZEN
	elif not known(flow, mid):
		state = ST_REFUSE
		why = WHY_UNKNOWN
	elif not live_run:
		state = ST_SAVE_ONLY
	elif bool(rs["can_install"]):
		var now_on := bool((rs["status"] as Dictionary)["enabled"])
		state = ST_NOOP if now_on == enabled and out["setting"] is bool and bool(out["setting"]) == enabled and not bool(out["bad"]) else ST_LIVE
	else:
		state = ST_PENDING
	out["predict"] = state
	out["refuse_why"] = why
	out["ticket"] = {"stamp": str(hash(JSON.stringify([key, enabled, out["setting"], out["bad"], rs.get("status", {}), rs["present"], rs["over"],
		flow.run.run_id if run != null else ""])))}
	return out


## 局中别项的待办与计时（切一项不得清别项）
static func others(run: RunState, mid: StringName) -> Dictionary:
	if run == null:
		return {}
	var paused := run._paused.duplicate()
	var skipped := run._skipped.duplicate()
	paused.erase(String(mid))
	skipped.erase(String(mid))
	return {"paused": paused, "skipped": skipped, "held_hunter": run._held_hunter.duplicate(true) if mid != &"hunters" else {}}


static func apply(flow: GameFlow, mid: StringName, enabled: bool, ticket: Dictionary) -> Dictionary:
	if flow == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "state": ST_REFUSE, "why": WHY_BAD}
	var now := look(flow, mid, enabled)
	if String((now["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "state": ST_REFUSE, "why": WHY_STALE, "look": now}
	if String(now["predict"]) == ST_REFUSE:
		return {"ok": false, "state": ST_REFUSE, "why": now["refuse_why"]}
	var run := flow.run
	var key := String(mid)
	if String(now["predict"]) == ST_NOOP:
		# 同值且当局已生效：不调原入口、不重写设置文件
		return {"ok": true, "state": ST_NOOP, "returned": null, "wrote": false, "saved": true, "effective": true, "signals": 0, "load_signals": 0,
			"setting": flow.module_switches.get(key, null), "status": run.module_status(mid) if run != null else {}, "why": ""}
	var setting_before: Variant = flow.module_switches.get(key, null)
	var status_before: Dictionary = run.module_status(mid) if run != null else {}
	var other_before := others(run, mid)
	var mod08_before := JSON.stringify(run.mod08) if run != null else ""
	var box := {"changed": 0, "load": 0, "screens": []}
	var on_changed := func(m: StringName, _e: bool) -> void:
		if m == mid:
			box["changed"] = int(box["changed"]) + 1
	var on_load := func(_lv: int) -> void:
		box["load"] = int(box["load"]) + 1
	var on_screen := func(s: int, _p: Dictionary) -> void:
		(box["screens"] as Array).append(s)
	if run != null:
		run.module_enabled_changed.connect(on_changed)
		run.encumbrance_changed.connect(on_load)
	flow.screen_changed.connect(on_screen)
	var screen_before := flow.screen
	var steps_before := run._clock_total() if run != null else 0
	var ret := flow.set_module_enabled(mid, enabled)
	flow.screen_changed.disconnect(on_screen)
	if run != null:
		run.module_enabled_changed.disconnect(on_changed)
		run.encumbrance_changed.disconnect(on_load)
	var res := {"ok": true, "returned": ret, "signals": int(box["changed"]), "load_signals": int(box["load"]),
		"screen": [screen_before, flow.screen], "screens": box["screens"], "setting": flow.module_switches.get(key, null)}
	var bad: Array = []
	if not ret:
		res["state"] = ST_WRITE_FAILED
		res["ok"] = false
		res["why"] = ST_WRITE_FAILED
		if flow.module_switches.get(key, null) != setting_before:
			bad.append("setting_changed")
		if run != null and JSON.stringify(run.module_status(mid)) != JSON.stringify(status_before):
			bad.append("run_changed")
	else:
		if not (flow.module_switches.get(key, null) is bool) or bool(flow.module_switches[key]) != enabled:
			bad.append("setting")
		var p := String(now["predict"])
		if p == ST_LIVE or p == ST_NOOP:
			var st := run.module_status(mid)
			res["status"] = st
			if bool(st["enabled"]) != enabled:
				bad.append("run_status")
			res["state"] = ST_LIVE if int(box["changed"]) > 0 or p == ST_LIVE else ST_NOOP
			if int(box["changed"]) > 1:
				bad.append("signals")
			if not enabled and run.module_paused(mid) and int(run._paused.get(key, -1)) != steps_before:
				bad.append("paused_at")
		elif p == ST_PENDING:
			res["state"] = ST_PENDING
			res["status"] = run.module_status(mid)
			if JSON.stringify(run.module_status(mid)) != JSON.stringify(status_before) or int(box["changed"]) != 0:
				bad.append("pending_changed_run")
		else:
			res["state"] = ST_SAVE_ONLY
		res["why"] = ""
	if run != null:
		if JSON.stringify(others(run, mid)) != JSON.stringify(other_before):
			bad.append("others")
		if JSON.stringify(run.mod08) != mod08_before:
			bad.append("frozen_changed")
	# 设置保存与当局生效分列：pending = 已保存、待适用局生效（不承诺续玩立即装上）
	res["wrote"] = true
	res["saved"] = bool(ret)
	res["effective"] = String(res.get("state", "")) in [ST_LIVE, ST_NOOP]
	if String(res.get("state", "")) == ST_PENDING:
		res["wait"] = WAIT_RUN
	if not bad.is_empty():
		res["ok"] = false
		res["why"] = WHY_CHECK
		res["check"] = bad
	return res
