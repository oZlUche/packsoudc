## MOD-158：局内委托进度带回营地（不改 GameFlow、CommissionModule、Commissions、MetaState）。
##
## 宿主：局终 [method GameFlow._settle_run] 里，[constant Mod10Settle.COMMISSION_MERGE] 开着就 [method GameFlow._merge_commissions]：
## 模块不在 / 没带委托不汇入；模块没暂停、奉着神、正式局先补「奉神出征」；再 [method Commissions.merge_run] 按撤离与托付记账，
## 本趟条目与追踪顺序抄进 last_commissions。正式撤离总数（formal_extractions）在汇入之外照记。
## 这里：
## - [method status]：只读。阶段、模块（在 / 带着委托 / 暂停）、汇入与告示栏开关、本趟条目与追踪顺序、正式撤离数；
## - [method preview]：只读预演这一局汇入后的差量（在局外副本上跑原 merge_run，含会补的「奉神出征」），真实局外不动；
## - [method settle]：一次结算。一个请求只调一次宿主 _settle_run（汇入、告示栏、其余结算原样），返回实际差量与预演是否一致。
## 模块暂停 不等于 局终禁止汇入：暂停只是不再记新进度、不补奉神，已记的照汇；汇入关则整局不汇、之后开回来也不补。
class_name Mod158Return
extends RefCounted

const M := preload("res://core/run/mod_10/mod10_settle.gd")

var _done: Dictionary = {}


static func _mod(flow: GameFlow) -> CommissionModule:
	return flow.run.modules.get(CommissionModule.ID) as CommissionModule if flow != null and flow.run != null else null


static func status(flow: GameFlow) -> Dictionary:
	var mod := _mod(flow)
	var phase := "no_run"
	if flow != null and flow.run != null:
		phase = "settled" if flow.result != null else ("over" if flow.run.is_over() else "in_run")
	return {
		"phase": phase,
		"module": mod != null,
		"active": mod != null and mod.is_active(),
		"paused": mod != null and mod.paused,
		"merge_on": flow != null and flow.settle_runs(M.COMMISSION_MERGE),
		"board_on": flow != null and flow.settle_runs(M.COMMISSION_BOARD),
		"rows": mod.rows.duplicate(true) if mod != null else [],
		"tracked": mod.tracked.duplicate(true) if mod != null else [],
		"formal_extractions": flow.meta.commissions.formal_extractions if flow != null and flow.meta != null else 0,
	}


## 这一局按 [param extracted] 结算会不会算正式局（同宿主 formal_run：委托簿露着、不是教学章、走过步）
static func formal(flow: GameFlow, extracted: bool) -> bool:
	if flow == null or flow.run == null or not flow.commissions_visible() or flow.tutorial_chapters().has(flow.run.chapter):
		return false
	var r := RunResult.estimate(flow.run, extracted)
	return r != null and r.steps > 0


## 预演：{why, credited, redo, delta: {委托 id: {before, after}}, receipts, faith_rows, formal, formal_extractions_after}
static func preview(flow: GameFlow, extracted: Variant = null) -> Dictionary:
	var ext: bool = flow.run.phase == RunState.Phase.EXTRACTED if extracted == null else bool(extracted)
	var is_formal := formal(flow, ext)
	var fx := flow.meta.commissions.formal_extractions + (1 if is_formal and ext else 0)
	var out := {"why": "", "credited": 0, "redo": 0, "delta": {}, "receipts": 0, "faith_rows": [], "formal": is_formal,
		"formal_extractions_after": fx}
	var mod := _mod(flow)
	if not flow.settle_runs(M.COMMISSION_MERGE):
		out["why"] = "merge_off"
		return out
	if mod == null:
		out["why"] = "no_module"
		return out
	if not mod.is_active():
		out["why"] = "not_active"
		return out
	var rows: Array = mod.rows.duplicate(true)
	if not mod.paused and flow.run.selected_faith != &"" and is_formal:
		for pair in mod.waiting(&"faith_runs"):
			var d := pair[0] as CommissionDef
			var s := int(pair[1])
			var key := "%s/%s" % [flow.run.run_id, "run"]
			if not mod._has_row(d.id, s, key):
				var row := {"id": String(d.id), "stage": s, "key": key, "via": "self"}
				rows.append(row)
				(out["faith_rows"] as Array).append(row)
	var safe := flow.run.modules.get(SafeModule.ID) as SafeModule
	var entrusted := safe != null and not safe.sealed.is_empty()
	var copy := MetaState.from_dict(flow.meta.to_dict(), flow.items)
	var got := Commissions.merge_run(copy, rows, ext, entrusted, flow.items)
	out["credited"] = int(got["credited"])
	out["redo"] = int(got["redo"])
	out["delta"] = diff(flow.meta.commissions, copy.commissions)
	out["receipts"] = copy.commissions.receipts.size() - flow.meta.commissions.receipts.size()
	return out


## 两本委托簿的条目差（只列变了的）
static func diff(a: CommissionBook, b: CommissionBook) -> Dictionary:
	var out := {}
	var keys: Array = a.entries.keys()
	for k in b.entries:
		if not keys.has(k):
			keys.append(k)
	keys.sort()
	for k in keys:
		var x: Variant = a.entries.get(k, {})
		var y: Variant = b.entries.get(k, {})
		if JSON.stringify(x) != JSON.stringify(y):
			out[String(k)] = {"before": (x as Dictionary).duplicate(true) if x is Dictionary else x,
				"after": (y as Dictionary).duplicate(true) if y is Dictionary else y}     # 拷下来：宿主之后还会改原条目
	return out


## 一次结算。[param req]：{id}；局得已经结束、还没结算
func settle(flow: GameFlow, req: Dictionary) -> Dictionary:
	var rid := String(req.get("id", ""))
	if rid == "":
		return {"ok": false, "why": "no_id"}
	if _done.has(rid):
		var again: Dictionary = (_done[rid] as Dictionary).duplicate(true)
		again["reused"] = true
		return again
	if flow == null or flow.run == null:
		return _finish(rid, {"ok": false, "why": "no_run"})
	if flow.result != null:
		return _finish(rid, {"ok": false, "why": "already_settled"})
	if not flow.run.is_over():
		return _finish(rid, {"ok": false, "why": "not_over"})
	var pre := preview(flow)
	var before := CommissionBook.from_dict(flow.meta.commissions.to_dict())
	var receipts0 := flow.meta.commissions.receipts.size()
	flow._settle_run()
	var delta := diff(before, flow.meta.commissions)
	var res := {"ok": true, "why": "", "preview": pre, "delta": delta,
		"receipts": flow.meta.commissions.receipts.size() - receipts0,
		"match": JSON.stringify(delta) == JSON.stringify(pre["delta"]),
		"merged": not flow.last_commissions.is_empty(),
		"formal_extractions": flow.meta.commissions.formal_extractions,
		"last_commissions": flow.last_commissions.duplicate(true)}
	return _finish(rid, res)


func _finish(rid: String, res: Dictionary) -> Dictionary:
	res["reused"] = false
	_done[rid] = res.duplicate(true)
	return res
