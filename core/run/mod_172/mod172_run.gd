## MOD-172：候选开局与存读。开局先做基础布点，开关开时出计划并提交一次；难度快照写回原定义（不改存档里的规则）。
class_name Mod172Run
extends RefCounted

const KEY := "mod172"


## 返回 {"run", "plan", "commit", "switch"}
static func start(chapter: ChapterDef, p_seed: int, items: ItemDatabase, enemies: EnemyDatabase, sets: SetDatabase,
		d: DifficultyDef, cfg: Variant, ledger: Dictionary) -> Dictionary:
	var sw := Mod172Keys.resolve(cfg)
	var run := RunState.start(chapter, p_seed, items, enemies, sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], Mod172Pool.base_of(d))
	if run == null:
		return {"run": null, "plan": {}, "commit": {"ok": false, "why": "no_run"}, "switch": sw}
	if d != null:
		run.difficulty = d
		run.difficulty_rules = JSON.stringify(ResourceSnapshot.dump(d))
	var p := {}
	var done := {"ok": false, "why": "off"}
	if bool(sw["on"]):
		p = Mod172Pool.plan(run, d)
		done = Mod172Pool.commit(run, d, p, ledger) if bool(p["ok"]) else {"ok": false, "why": String(p["why"])}
	return {"run": run, "plan": p, "commit": done, "switch": sw}


## 候选自带的存档段（原 RunState.to_dict 不存 advanced_report，也没有这本账）
static func save_of(run: RunState, ledger: Dictionary) -> Dictionary:
	return {KEY: {"report": run.advanced_report.duplicate(true) if run != null else {}, "ledger": ledger.duplicate(true)}}


static func load_into(run: RunState, saved: Dictionary, ledger: Dictionary) -> void:
	var s: Dictionary = saved.get(KEY, {})
	if run != null:
		run.advanced_report = _report(s.get("report", {}))
	ledger.clear()
	ledger.merge((s.get("ledger", {}) as Dictionary).duplicate(true))


## JSON 读回来数字是浮点：按原回报的整数形状还原
static func _report(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or (raw as Dictionary).is_empty():
		return {}
	var r: Dictionary = raw
	var out := {"battles": int(r.get("battles", 0)), "target": int(r.get("target", 0)), "replaced": [] as Array[int], "missed": [] as Array[int]}
	for key in ["replaced", "missed"]:
		for v in r.get(key, []):
			(out[key] as Array[int]).append(int(v))
	return out
