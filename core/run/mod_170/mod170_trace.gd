## MOD-170：战斗诊断（调试档案、校准记录）与玩家回放簿、伤害统计的许可和落点分开列（候选；正式入口由一线接）。
##
## 诊断许可 = 原限制（设置 trace_on 且 BattleArchive.enabled）再加候选键 assist.battle_trace；回放与统计各问 MOD-10 的
## progress.replay / progress.stats。四项互不连带：回放开不会打开诊断。隔离输出只改 trace_info 的落点
## （dir、assumptions），不改战斗种子、不改原记录格式。场次去重用「局标识:战斗种子」，不靠只在诊断开时才有的 battle_id。
class_name Mod170Trace
extends RefCounted

const KEY_DIAG := "assist.battle_trace"

const ARCHIVE := "archive"          # BattleTraceWriter：调试档案（日志 + 文字稿 + 回放存档）
const CALIBRATION := "calibration"  # AssumptionStats 系数假设行
const REPLAY := "replay"            # RunReplays：玩家回放簿
const STATS := "stats"              # DamageStatsLog：伤害统计

const WHY_ON := ""
const WHY_OFF := "off"
const WHY_BAD := "bad_value"
const WHY_TRACE_OFF := "trace_off"          # 设置里的战斗日志关
const WHY_ARCHIVE_OFF := "archive_disabled"  # BattleArchive.enabled = false（测试入口）
const WHY_NO_RECORDER := "no_recorder"
const WHY_NO_SLOT := "no_slot"
const WHY_NO_RUN := "no_run"


static func _key(cfg: Variant, key: String) -> Dictionary:
	var c: Dictionary = cfg if cfg is Dictionary else {}
	if not c.has(key):
		return {"on": true, "why": WHY_ON}
	if not (c[key] is bool):
		return {"on": false, "why": WHY_BAD}
	return {"on": bool(c[key]), "why": WHY_ON if c[key] else WHY_OFF}


## 四项的许可与落点：{archive, calibration, replay, stats}，每项 {on, why, dest}
static func plan(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	var out := {}
	if flow == null or flow.run == null:
		for k in [ARCHIVE, CALIBRATION, REPLAY, STATS]:
			out[k] = {"on": false, "why": WHY_NO_RUN, "dest": ""}
		return out
	var diag := {"on": true, "why": WHY_ON, "dest": BattleArchive.DIR}
	if not (flow.settings != null and flow.settings.trace_on()):
		diag = {"on": false, "why": WHY_TRACE_OFF, "dest": ""}
	elif not BattleArchive.enabled:
		diag = {"on": false, "why": WHY_ARCHIVE_OFF, "dest": ""}
	else:
		var k := _key(cfg, KEY_DIAG)
		if not k["on"]:
			diag = {"on": false, "why": k["why"], "dest": ""}
	out[ARCHIVE] = diag
	var cal := diag.duplicate()
	if diag["on"]:
		cal = {"on": flow.recorder != null, "why": WHY_ON if flow.recorder != null else WHY_NO_RECORDER,
			"dest": flow.recorder.assumptions_path if flow.recorder != null else ""}
	out[CALIBRATION] = cal
	var slot_dir := "%s/%d" % [flow.slots.root, flow.slot] if flow.slots != null else ""
	for pair in [[REPLAY, Mod10Settle.REPLAY], [STATS, Mod10Settle.DAMAGE_STATS]]:
		var row := {"on": slot_dir != "" and flow.settle_runs(pair[1]), "why": WHY_ON, "dest": ""}
		if slot_dir == "":
			row["why"] = WHY_NO_SLOT
		elif not row["on"]:
			row["why"] = WHY_OFF
		else:
			row["dest"] = RunReplays.dir_of(slot_dir, flow.run.run_id) if pair[0] == REPLAY else DamageStatsLog.path_of(slot_dir, flow.run.run_id)
		out[pair[0]] = row
	return out


## 诊断的 trace_info：许可关 = 空（与原 apply_battle_trace 关时同）；[param out_dir] 非空 = 隔离落点
## （档案进 out_dir/battle_logs，校准进 out_dir/assumptions.jsonl），其余字段与原逐项相同
static func trace_info(flow: GameFlow, cfg: Variant = {}, out_dir: String = "") -> Dictionary:
	var p := plan(flow, cfg)
	if not p[ARCHIVE]["on"]:
		return {}
	var run := flow.run
	var cal: Dictionary = p[CALIBRATION]
	return {"dir": out_dir.path_join("battle_logs") if out_dir != "" else BattleArchive.DIR, "run_seed": run.run_seed, "run_id": run.run_id,
		"chapter": String(run.chapter.id) if run.chapter != null else "",
		"character": String(run.character_id), "difficulty": String(run.difficulty_id),
		"assumptions": (out_dir.path_join("assumptions.jsonl") if out_dir != "" else String(cal["dest"])) if cal["on"] else ""}


## 装上：把这一局的 trace_info 换成候选的（隔离落点时只影响诊断两项）。返回原 trace_info 以便 [method restore]
static func apply(flow: GameFlow, cfg: Variant = {}, out_dir: String = "") -> Dictionary:
	if flow == null or flow.run == null or flow.run.events == null:
		return {}
	var kept: Dictionary = flow.run.events.trace_info.duplicate(true)
	flow.run.events.trace_info = trace_info(flow, cfg, out_dir)
	return kept


static func restore(flow: GameFlow, kept: Dictionary) -> void:
	if flow != null and flow.run != null and flow.run.events != null:
		flow.run.events.trace_info = kept


## 场次凭据：局标识 + 战斗种子，诊断关也有；没有局标识返回空（不拿空串当公共凭据）
static func battle_key(run: RunState, rng_seed: int) -> String:
	if run == null or run.run_id == "":
		return ""
	return "%s:%d" % [run.run_id, rng_seed]
