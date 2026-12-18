## MOD-155：局终日志与正式存档的失败恢复。站在 [GameFlow] 外面，以原 _settle_run 里的三步为界：
## recorder.record_run（对局日志 runs.jsonl 追加一行）→ MetaSave.write（正式存档）→ RunSave.remove（删这一局的档）。
## judge 只读盘上的三样（局档在不在、正式存档的 settled_runs 有没有这一局、日志里这一局几行）给出恢复判断：
##   clean        局档删了、正式存档记着这一局 —— 什么都不用做
##   before_write 局档在、正式存档没记、日志没写 —— 原样重新结算一次（absorb 只发一次）
##   log_only     局档在、正式存档没记、日志已有这一局 —— 重新结算发权益，但不再写日志
##   written_kept 局档在、正式存档已记 —— 只删局档，不再结算、不写日志
##   none         局档不在、正式存档没记 —— 没有可恢复的局
## settle / recover 都走原服务（_settle_run、continue_run）；settle 时日志已有这一局就把记录器先拿开，结算完放回，
## 不靠重复吸收去重写日志。retry_write 只重写正式存档并删局档，不再吸收、不写日志。日志写不成不挡权益（原服务就不看它的返回）。
class_name Mod155SettleOrder
extends RefCounted

const CLEAN := "clean"
const BEFORE_WRITE := "before_write"
const LOG_ONLY := "log_only"
const WRITTEN_KEPT := "written_kept"
const NONE := "none"

var flow: GameFlow = null


func _init(p_flow: GameFlow) -> void:
	flow = p_flow


## 日志里这一局有几行（日志文件不在 = 0）
static func log_rows(runs_path: String, run_id: String) -> int:
	if run_id == "" or not FileAccess.file_exists(runs_path):
		return 0
	var n := 0
	for line in FileAccess.get_file_as_string(runs_path).split("\n", false):
		var row: Variant = JSON.parse_string(line)
		if row is Dictionary and String((row as Dictionary).get("run_id", "")) == run_id:
			n += 1
	return n


## 局档里记的是哪一局（局档不在或读不出 = 空）
static func run_id_of(save_path: String) -> String:
	if not FileAccess.file_exists(save_path):
		return ""
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	return String((d as Dictionary).get("run_id", "")) if d is Dictionary else ""


func _runs_path() -> String:
	return flow.recorder.runs_path if flow.recorder != null else ""


## 只读：盘上的局档、正式存档、日志 → 恢复判断。[param run_id] 空 = 用局档里的
func judge(run_id: String = "") -> Dictionary:
	var id := run_id if run_id != "" else run_id_of(flow.save_path)
	var kept := RunSave.exists(flow.save_path)
	var disk := MetaSave.read(flow.items, flow.meta_path, flow.meta_rules) if MetaSave.exists(flow.meta_path) else null
	var settled := disk != null and id != "" and disk.settled_runs.has(id)
	var logged := log_rows(_runs_path(), id)
	var stage := NONE
	if kept and settled:
		stage = WRITTEN_KEPT
	elif kept:
		stage = LOG_ONLY if logged > 0 else BEFORE_WRITE
	elif settled:
		stage = CLEAN
	return {"stage": stage, "run_id": id, "run_save": kept, "settled": settled, "logged": logged}


## 这一局（已结束、还在内存里）走原 _settle_run；日志已有这一局就不再写
func settle() -> Dictionary:
	if flow.run == null:
		return {"ok": false, "why": "no_run"}
	var id := flow.run.run_id
	var before := log_rows(_runs_path(), id)
	_guarded(before > 0, func() -> void: flow._settle_run())
	return {"ok": true, "why": "", "run_id": id, "logged_before": before, "logged": log_rows(_runs_path(), id),
		"stage": String(judge(id)["stage"])}


## 正式存档没写成（局档留着）、还在同一次登录：只重写正式存档，写成了再删局档。不再吸收、不写日志
func retry_write() -> Dictionary:
	var id := flow.run.run_id if flow.run != null else run_id_of(flow.save_path)
	if id == "" or not flow.meta.settled_runs.has(id):
		return {"ok": false, "why": "not_settled", "stage": String(judge(id)["stage"])}
	if not flow.writable() or MetaSave.write(flow.meta, flow.meta_path) != OK:
		return {"ok": false, "why": "write_failed", "stage": String(judge(id)["stage"])}
	RunSave.remove(flow.save_path)
	return {"ok": true, "why": "", "stage": String(judge(id)["stage"])}


## 重启后（flow 已从盘上读回正式存档）：按判断恢复。已写未删只删局档（不再结算、不写日志）；
## 没写成的走原 continue_run 从局档接着玩（局档存的是结束前最后一次进点），这一局再结束时由 [method settle] 结算：
## 正式存档没记过这一局 = 权益照发一次；日志已有这一局 = 不再写
func recover() -> Dictionary:
	var j := judge()
	var stage := String(j["stage"])
	var id := String(j["run_id"])
	var res := {"ok": true, "why": "", "stage": stage, "run_id": id, "logged_before": int(j["logged"]), "resumed": false}
	match stage:
		WRITTEN_KEPT:
			RunSave.remove(flow.save_path)
		BEFORE_WRITE, LOG_ONLY:
			res["resumed"] = flow.continue_run()
			res["ok"] = bool(res["resumed"])
			res["why"] = "" if bool(res["resumed"]) else "continue_failed"
	res["logged"] = log_rows(_runs_path(), id)
	res["after"] = String(judge(id)["stage"])
	return res


## 日志已有这一局：记录器先拿开，做完放回
func _guarded(hold_log: bool, work: Callable) -> void:
	var rec := flow.recorder
	if hold_log:
		flow.recorder = null
	work.call()
	flow.recorder = rec
