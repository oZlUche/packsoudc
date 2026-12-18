## MOD-156：核心战首胜、存盘与下一张地图解锁的一套接口（不改 GameFlow、MetaState、RunSave、MetaSave）。
##
## 宿主三处：[method GameFlow._needs_core_clear]（资格）、[method GameFlow._checkpoint_core_clear]（局内档先存 → 记首胜 →
## 局外档存，失败撤本次）、局终 [method GameFlow._record_core_clear]（与结算同一次提交）。这里：
## - [method status]：只读。资格与原因、本章与原后继、已通关、实际会新增的解锁（`main:<后继>` 还没有才算）、会不会提示、
##   待提示队列与下一张要提示的；并把「核心战首胜就给」与「撤离才给」的权益分开列出。成就、图鉴、日志开关一律不参与；
## - [method commit]：一次提交。用宿主同样的三步（[method GameFlow.save] → [method GameFlow._record_core_clear] →
##   [method GameFlow.save_meta]），失败只撤本次变化，并分清是局内档还是局外档没写成；
## - [method ack]：一次确认提示（[method GameFlow.acknowledge_map]），写失败原位放回。
## 同号请求返回第一次结果，戳对不上拒绝。
class_name Mod156Clear
extends RefCounted

const WHY_NO_RUN := "no_run"
const WHY_NOT_CLEARED := "not_cleared"
const WHY_NO_ROLE := "no_main_role"
const WHY_ALREADY := "already_cleared"
const WHY_OVER := "run_over"
const WHY_SETTLED := "settled"

var _done: Dictionary = {}


static func _names(a: Array) -> Array:
	var out: Array = []
	for x in a:
		out.append(String(x))
	return out


## 只读状态
static func status(flow: GameFlow) -> Dictionary:
	var meta := flow.meta
	var run := flow.run
	var ch: ChapterDef = run.chapter if run != null else null
	var why := ""
	if run == null or ch == null or meta == null:
		why = WHY_NO_RUN
	elif not run.boss_cleared:
		why = WHY_NOT_CLEARED
	elif ch.main_role == &"":
		why = WHY_NO_ROLE
	elif meta.core_clears.has(ch.id):
		why = WHY_ALREADY
	var next := ch.main_successor if ch != null else &""
	var key := StringName("main:" + String(next)) if next != &"" else &""
	var will_unlock := why == "" and key != &"" and not meta.has_unlock(key)
	var out := {
		"eligible": why == "",
		"host_eligible": flow._needs_core_clear(),
		"why": why,
		"chapter": String(ch.id) if ch != null else "",
		"successor": String(next),
		"unlock_key": String(key),
		"will_unlock": will_unlock,
		"will_prompt": will_unlock,
		"cleared": _names(meta.core_clears) if meta != null else [],
		"pending": _names(meta.pending_maps) if meta != null else [],
		"prompt_next": String(flow.pending_map().id) if meta != null and flow.pending_map() != null else "",
		"commit_now": why == "" and run != null and not run.is_over() and not meta.settled_runs.has(run.run_id),
		"rights": rights(flow),
	}
	out["stamp"] = "%08x" % (hash(str([out["why"], out["cleared"], out["pending"], _names(meta.unlocks) if meta != null else [],
		run.run_id if run != null else "", run.is_over() if run != null else false])) & 0xffffffff)
	return out


## 两类权益：首胜就给（不管之后撤离还是战败）/ 撤离才给（原规则），各自现在的状态
static func rights(flow: GameFlow) -> Dictionary:
	var meta := flow.meta
	var run := flow.run
	var ch: ChapterDef = run.chapter if run != null else null
	var first := {"core_clear": ch != null and meta != null and meta.core_clears.has(ch.id)}
	if ch != null and ch.main_successor != &"" and meta != null:
		first["main_unlock"] = meta.has_unlock(StringName("main:" + String(ch.main_successor)))
	var extract := {}
	if meta != null and run != null:
		if run.difficulty != null and run.difficulty.grants_unlock != &"":
			extract["difficulty_unlock:" + String(run.difficulty.grants_unlock)] = meta.has_unlock(run.difficulty.grants_unlock)
		if ch != null and ch.grants_unlock != &"":
			extract["chapter_unlock:" + String(ch.grants_unlock)] = meta.has_unlock(ch.grants_unlock)
		extract["formal_extractions"] = meta.commissions.formal_extractions
	return {"first_win": first, "extract_only": extract}


## 一次提交。[param req]：{id, stamp}
func commit(flow: GameFlow, req: Dictionary) -> Dictionary:
	var pre := _pre(flow, req)
	if not pre.is_empty():
		return pre
	var rid := String(req["id"])
	var before := status(flow)
	if not bool(before["eligible"]):
		return _finish(rid, {"ok": false, "why": before["why"], "before": before, "after": before})
	if flow.run.is_over():
		return _finish(rid, {"ok": false, "why": WHY_OVER, "before": before, "after": before})
	if flow.meta.settled_runs.has(flow.run.run_id):
		return _finish(rid, {"ok": false, "why": WHY_SETTLED, "before": before, "after": before})
	if not flow.save():
		return _finish(rid, {"ok": false, "why": "run_write_failed", "before": before, "after": status(flow)})
	var n_clear := flow.meta.core_clears.size()
	var n_unlock := flow.meta.unlocks.size()
	var n_pending := flow.meta.pending_maps.size()
	flow._record_core_clear()
	var added := {"cleared": _names(flow.meta.core_clears.slice(n_clear)), "unlocks": _names(flow.meta.unlocks.slice(n_unlock)),
		"pending": _names(flow.meta.pending_maps.slice(n_pending))}
	if not flow.save_meta():
		flow.meta.core_clears.resize(n_clear)     # 只撤本次
		flow.meta.unlocks.resize(n_unlock)
		flow.meta.pending_maps.resize(n_pending)
		return _finish(rid, {"ok": false, "why": "meta_write_failed", "undone": added, "before": before, "after": status(flow)})
	return _finish(rid, {"ok": true, "why": "", "added": added, "before": before, "after": status(flow)})


## 一次确认提示。[param req]：{id, stamp, map}
func ack(flow: GameFlow, req: Dictionary) -> Dictionary:
	var pre := _pre(flow, req)
	if not pre.is_empty():
		return pre
	var rid := String(req["id"])
	var map := StringName(String(req.get("map", "")))
	var before := status(flow)
	if not flow.meta.pending_maps.has(map):
		return _finish(rid, {"ok": false, "why": "not_pending", "before": before, "after": before})
	var ok := flow.acknowledge_map(map)
	return _finish(rid, {"ok": ok, "why": "" if ok else "meta_write_failed", "before": before, "after": status(flow)})


func _pre(flow: GameFlow, req: Dictionary) -> Dictionary:
	var rid := String(req.get("id", ""))
	if rid == "":
		return {"ok": false, "why": "no_id"}
	if _done.has(rid):
		var again: Dictionary = (_done[rid] as Dictionary).duplicate(true)
		again["reused"] = true
		return again
	if flow == null or flow.meta == null:
		return _finish(rid, {"ok": false, "why": WHY_NO_RUN})
	if String(req.get("stamp", "")) != String(status(flow)["stamp"]):
		return _finish(rid, {"ok": false, "why": "stale"})
	return {}


func _finish(rid: String, res: Dictionary) -> Dictionary:
	res["reused"] = false
	_done[rid] = res.duplicate(true)
	return res
