## MOD-204：结算得分、最佳一局与见识入账，从 [method MetaState.absorb] 里分出来的一段账。
## 接收已算好分的结果（[method RunResult.compute_score] 之后），先出预览（plan，只读），再按凭据提交（commit）。
## 规则照原版：局序 +1；积分累计；见识按阶梯（[method ScoreRules.insight_for]），只在 grant_insight 时发；
## 最佳一局：分数 > 0 且严格高于旧最佳（旧最佳没记分就比价值）；对局记录压到最前再裁剪；同一 run_id 结算过就什么也不发。
## 提交先改再存，存不下整段退回原样，同一份预览可以重试；存成了再交一次是 changed / duplicate，不会二次加分或发见识。
class_name Mod204Ledger
extends RefCounted

const FIELDS := ["settled_runs", "runs", "score", "insight", "insight_earned", "best_run", "history"]


static func _snap(meta: MetaState) -> Dictionary:
	return {
		"settled_runs": meta.settled_runs.duplicate(), "runs": meta.runs, "score": meta.score, "insight": meta.insight,
		"insight_earned": meta.insight_earned, "best_run": meta.best_run.duplicate(true), "history": meta.history.duplicate(true),
	}


static func _restore(meta: MetaState, s: Dictionary) -> void:
	meta.settled_runs.assign(s["settled_runs"])
	meta.runs = int(s["runs"])
	meta.score = int(s["score"])
	meta.insight = int(s["insight"])
	meta.insight_earned = int(s["insight_earned"])
	meta.best_run = (s["best_run"] as Dictionary).duplicate(true)
	meta.history.assign((s["history"] as Array).duplicate(true))


## 凭据：这段账用到的局外字段
static func stamp(meta: MetaState) -> String:
	var s := _snap(meta)
	return JSON.stringify([s["settled_runs"], s["runs"], s["score"], s["insight"], s["insight_earned"], s["best_run"], s["history"].size()]).md5_text()


static func _best_key(best: Dictionary) -> int:
	return int(best.get("score", best.get("value", 0)))


## 预览（只读）：这一局入账后各项是多少
static func plan(meta: MetaState, result: RunResult, grant_insight: bool = true, cfg: Variant = {}, rules: ScoreRules = null) -> Dictionary:
	var key := Mod204Keys.resolve(cfg)
	if rules == null:
		rules = ScoreRules.load_rules()
	var out := {"run_id": result.run_id, "duplicate": result.run_id != "" and meta.settled_runs.has(result.run_id),
		"stamp": stamp(meta), "run_no": meta.runs + 1, "score": result.score, "score_after": meta.score + result.score,
		"grant": grant_insight, "insight": 0, "insight_after": meta.insight, "earned_after": meta.insight_earned,
		"best_before": _best_key(meta.best_run), "best_replace": false, "best": {}, "notice": [],
		"assist": bool(key["on"]), "assist_why": String(key["why"])}
	if bool(out["duplicate"]):
		out["score"] = 0
		out["score_after"] = meta.score
		return out
	if grant_insight:
		out["insight"] = rules.insight_for(result.score)
		out["insight_after"] = meta.insight + int(out["insight"])
		out["earned_after"] = meta.insight_earned + int(out["insight"])
	if result.score > 0 and result.score > int(out["best_before"]):
		out["best_replace"] = true
		out["best"] = MetaState.best_run_of(result, int(out["run_no"]))
	if bool(key["on"]) and grant_insight:
		out["notice"].append({"kind": "insight", "n": int(out["insight"]), "gap": rules.insight_gap(result.score)})
	if bool(key["on"]) and bool(out["best_replace"]):
		out["notice"].append({"kind": "best", "score": result.score})
	return out


## 提交：凭据对不上 changed；结算过 duplicate；写盘失败 save_failed（整段退回，可用同一份预览重试）
static func commit(meta: MetaState, result: RunResult, p: Dictionary, writer: Callable = Callable()) -> Dictionary:
	var out := {"ok": false, "why": "", "score": 0, "insight": 0, "best": false}
	if String(p.get("stamp", "")) != stamp(meta):
		out["why"] = "changed"
		return out
	if bool(p.get("duplicate", false)) or (result.run_id != "" and meta.settled_runs.has(result.run_id)):
		out["why"] = "duplicate"
		return out
	var before := _snap(meta)
	if result.run_id != "":
		meta.settled_runs.append(result.run_id)
		while meta.settled_runs.size() > MetaState.SETTLED_MAX:
			meta.settled_runs.remove_at(0)
	meta.runs += 1
	meta.score += result.score
	if bool(p["grant"]):
		result.insight = int(p["insight"])
		meta.insight += result.insight
		meta.insight_earned += result.insight
	if bool(p["best_replace"]):
		meta.best_run = (p["best"] as Dictionary).duplicate(true)
	var row := result.to_dict()
	row["run_no"] = meta.runs
	row["pinned"] = false
	meta.history.push_front(row)
	meta._trim_history()
	if writer.is_valid() and not bool(writer.call(meta)):
		_restore(meta, before)
		out["why"] = "save_failed"
		return out
	out["ok"] = true
	out["score"] = result.score
	out["insight"] = int(p["insight"])
	out["best"] = bool(p["best_replace"])
	return out
