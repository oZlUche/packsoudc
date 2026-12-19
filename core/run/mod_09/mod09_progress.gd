## MOD-09 进度侧：按事件号算增量、按开关提交。算是纯计算（不写），提交只写开着的那几项。
##
## - 胜利（[method battle_delta] / [method commit_battle]）：回放归档一份、伤害统计一行。
## - 结算（[method settle]）：宿主的 [method MetaState.absorb] 照常算账（重复结算防护仍是它的 settled_runs）；
##   图鉴关了把 absorb 写进图鉴的那几笔还原；成就按开关检查，图鉴关了要图鉴事实的成就暂停并列出；
##   章节与难度许诺的解锁（主线通关）不归成就，照常给。
## 宿主接线由 MOD-10 做，接线点见 [constant HOST_POINTS]。
class_name Mod09Progress
extends RefCounted

const HOST_POINTS := {
	Mod09Keys.XP: "LevelModule._on_battle / _on_moved / pray / level_gain hook",
	Mod09Keys.CODEX: "MetaState.absorb: _record_codex",
	Mod09Keys.ACHIEVEMENTS: "GameFlow._settle_run: check_achievements",
	Mod09Keys.STATS: "GameFlow._record_damage; recorder.record_run",
	Mod09Keys.REPLAY: "GameFlow._record_replay",
	Mod09Keys.PREVIEW: "map screen: ActionPreview.of / relocation / waiting",
	Mod09Keys.TRIAL: "bag screen: LayoutTrial.new",
}


## 一场胜利要写的东西（不写）：{event, replay: bool, stats: bool, reasons}
static func battle_delta(ledger: Mod09Ledger, cfg: Mod09Config, run_id: String, index: int) -> Dictionary:
	var ev := Mod09Ledger.battle_id(run_id, index)
	if ledger.has(ev):
		return {"event": ev, "duplicate": true, "replay": false, "stats": false}
	return {"event": ev, "duplicate": false, "replay": cfg.on(Mod09Keys.REPLAY), "stats": cfg.on(Mod09Keys.STATS),
		"reasons": {"replay": cfg.query(Mod09Keys.REPLAY).reason, "stats": cfg.query(Mod09Keys.STATS).reason}}


## 提交一场胜利：[param writers] = {"replay": Callable() -> String, "stats": Callable() -> void}。返回 {event, wrote: [...]}
static func commit_battle(ledger: Mod09Ledger, cfg: Mod09Config, run_id: String, index: int, writers: Dictionary) -> Dictionary:
	var d := battle_delta(ledger, cfg, run_id, index)
	var wrote: Array[String] = []
	if bool(d.duplicate) or not ledger.claim(String(d.event)):
		return {"event": d.event, "duplicate": true, "wrote": wrote}
	for part in ["replay", "stats"]:
		var fn: Callable = writers.get(part, Callable())
		if bool(d[part]) and fn.is_valid():
			fn.call()
			wrote.append(part)
	return {"event": d.event, "duplicate": false, "wrote": wrote}


## 结算一局：返回 {event, duplicate, absorbed, codex_lit, achievements: [id], paused: [id], unlocks: [id], stats_row}
static func settle(ledger: Mod09Ledger, cfg: Mod09Config, meta: MetaState, result: RunResult, ach: Achievements,
		chapter: ChapterDef = null, death_refund_percent: int = 0) -> Dictionary:
	var ev := Mod09Ledger.settle_id(result.run_id if result != null else "")
	var out := {"event": ev, "duplicate": false, "absorbed": {}, "codex_lit": 0, "achievements": [], "paused": [], "unlocks": [],
		"stats_row": {}}
	if meta == null or result == null or not ledger.claim(ev):
		out["duplicate"] = true
		return out
	var codex_before: Dictionary = meta.codex.duplicate()
	var absorbed := meta.absorb(result, death_refund_percent)
	out["absorbed"] = absorbed
	if bool(absorbed.get("duplicate", false)):
		out["duplicate"] = true
		return out
	if not cfg.on(Mod09Keys.CODEX):
		meta.codex = codex_before
		absorbed["lit"] = 0
	out["codex_lit"] = int(absorbed.get("lit", 0))
	# 主线通关 / 章节解锁：宿主的事，不归成就开关
	if result.is_extracted() and chapter != null and chapter.grants_unlock != &"" and meta.grant_unlock(chapter.grants_unlock):
		(out["unlocks"] as Array).append(String(chapter.grants_unlock))
	if ach != null:
		var all_defs := ach.defs
		var keep: Array[AchievementDef] = []
		for def in all_defs:
			if def == null:
				continue
			if not cfg.on(Mod09Keys.CODEX) and Mod09Keys.CODEX_KINDS.has(def.kind):
				(out["paused"] as Array).append(String(def.id))
				continue
			keep.append(def)
		if cfg.on(Mod09Keys.ACHIEVEMENTS):
			ach.meta = meta
			ach.defs = keep
			for def in ach.check():
				(out["achievements"] as Array).append(String(def.id))
			ach.defs = all_defs
		else:
			out["paused"] = all_defs.filter(func(x: AchievementDef) -> bool: return x != null).map(func(x: AchievementDef) -> String: return String(x.id))
	if cfg.on(Mod09Keys.STATS):
		out["stats_row"] = {"run_id": result.run_id, "extracted": result.is_extracted(), "value": result.value}
	return out
