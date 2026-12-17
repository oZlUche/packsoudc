## MOD-10：一局结算的步骤表与「先问再交」（纯数据 + 判断，不写存档、不读开发设置）。
##
## 宿主 [method GameFlow._settle_run] 按 [constant STEPS] 的顺序走：必需权益（required）始终做，且只由
## [method MetaState.absorb] 的 settled_runs 去重保证只记一次；可选消费者（optional）先问开关，关了就跳过、
## 不抽随机数、不写新进度，已有凭据与旧计数一律不删。开关的有效值由宿主读好后以 [param on] 传入
## （Callable(key: String) -> bool），规则层不碰配置来源，测试可以直接给替身。
class_name Mod10Settle
extends RefCounted

const VERSION := 1

## 必需：不随任何开关停
const REQUIRED := "required"
## 可选：开关关了跳过
const OPTIONAL := "optional"

## 结算时（局终）与战后（每场）两个阶段
const SETTLE := "settle"
const BATTLE := "battle"

## 步骤 id
const ABSORB := "absorb"                       # 钱、仓库、见识、战败保钱、settled_runs 去重（图鉴登记在里面，另判）
const CODEX := "codex"                         # absorb 里点亮与计数图鉴
const CORE_CLEAR := "core_clear"               # 主线通关记录
const COMMISSION_MERGE := "commission.merge"   # 局内委托进度汇入局外
const FORMAL_COUNT := "formal_extractions"     # 成功撤离局数（旧计数，万神院与到来都读它）
const PANTHEON_VISIT := "pantheon.visit"       # 拜访的那位神永久解锁
const COMMISSION_ARRIVE := "commission.arrive" # 剧情到来事实
const NURSERY_ADVANCE := "nursery.advance"     # 苗圃推进一格
const COMMISSION_BOARD := "commission.board"   # 告示栏扣时限、补位
const BARTER_AFTER_RUN := "barter.after_run"   # 局后免费换货
const CHAPTER_UNLOCK := "chapter.unlock"       # 章节许诺的解锁
const TUTORIAL_REWARD := "tutorial.reward"     # 教程段固定奖励
const DIFFICULTY_UNLOCK := "difficulty.unlock" # 难度许诺的下一档
const ACHIEVEMENTS := "achievements"           # 成就检查与授予
const RUN_RECORD := "run.record"               # 对局结果进 runs.jsonl
const META_SAVE := "meta.save"                 # 局外存档写成才删本局存档（时序不变）
const DAMAGE_STATS := "battle.stats"           # 每场伤害统计
const REPLAY := "battle.replay"                # 每场回放簿

## 开关键（各键归属的卡登记规则，本卡只按键问）
const KEY_COMMISSIONS := "camp.commissions"
const KEY_NURSERY := "camp.nursery"
const KEY_BARTER := "camp.barter"
const KEY_CODEX := "progress.codex"
const KEY_ACHIEVEMENTS := "progress.achievements"
const KEY_STATS := "progress.stats"
const KEY_REPLAY := "progress.replay"

## 顺序即宿主的原顺序。key 为空 = 必需。why_kept 写给记录：关了以后哪些既有事实照旧
const STEPS: Array[Dictionary] = [
	{"id": ABSORB, "kind": REQUIRED, "phase": SETTLE, "key": "", "owner": "MetaState.absorb"},
	{"id": CODEX, "kind": OPTIONAL, "phase": SETTLE, "key": KEY_CODEX, "owner": "MetaState._record_codex",
		"kept": "old codex counts stay; this run lights 0"},
	{"id": CORE_CLEAR, "kind": REQUIRED, "phase": SETTLE, "key": "", "owner": "GameFlow._record_core_clear"},
	{"id": COMMISSION_MERGE, "kind": OPTIONAL, "phase": SETTLE, "key": KEY_COMMISSIONS, "owner": "Commissions.merge_run",
		"kept": "taken letters, ready rewards and old counters stay; no progress, no deadline"},
	{"id": FORMAL_COUNT, "kind": REQUIRED, "phase": SETTLE, "key": "", "owner": "CommissionBook.formal_extractions"},
	{"id": PANTHEON_VISIT, "kind": REQUIRED, "phase": SETTLE, "key": "", "owner": "Pantheon.finish_visit"},
	{"id": COMMISSION_ARRIVE, "kind": REQUIRED, "phase": SETTLE, "key": "", "owner": "Commissions.arrive",
		"kept": "story arrival is a fact; letters it brings wait for commissions on (sync)"},
	{"id": NURSERY_ADVANCE, "kind": OPTIONAL, "phase": SETTLE, "key": KEY_NURSERY, "owner": "Nursery.advance",
		"kept": "crops stay, growth frozen, no catch-up"},
	{"id": COMMISSION_BOARD, "kind": OPTIONAL, "phase": SETTLE, "key": KEY_COMMISSIONS, "owner": "NoticeBoard.refresh",
		"kept": "pinned notes keep their days; no refill draws"},
	{"id": BARTER_AFTER_RUN, "kind": OPTIONAL, "phase": SETTLE, "key": KEY_BARTER, "owner": "GameFlow.after_run_market",
		"kept": "stock and market rng untouched"},
	{"id": CHAPTER_UNLOCK, "kind": REQUIRED, "phase": SETTLE, "key": "", "owner": "MetaState.grant_unlock"},
	{"id": TUTORIAL_REWARD, "kind": REQUIRED, "phase": SETTLE, "key": "", "owner": "TutorialRewards.claim"},
	{"id": DIFFICULTY_UNLOCK, "kind": REQUIRED, "phase": SETTLE, "key": "", "owner": "MetaState.grant_unlock"},
	{"id": ACHIEVEMENTS, "kind": OPTIONAL, "phase": SETTLE, "key": KEY_ACHIEVEMENTS, "owner": "GameFlow.check_achievements",
		"kept": "done achievements and their unlocks stay"},
	{"id": RUN_RECORD, "kind": OPTIONAL, "phase": SETTLE, "key": KEY_STATS, "owner": "RunRecorder.record_run",
		"kept": "old rows stay readable"},
	{"id": META_SAVE, "kind": REQUIRED, "phase": SETTLE, "key": "", "owner": "MetaSave.write then RunSave.remove"},
	{"id": DAMAGE_STATS, "kind": OPTIONAL, "phase": BATTLE, "key": KEY_STATS, "owner": "DamageStatsLog.append_battle",
		"kept": "old rows stay readable"},
	{"id": REPLAY, "kind": OPTIONAL, "phase": BATTLE, "key": KEY_REPLAY, "owner": "RunReplays.append",
		"kept": "old replays stay readable and play the same"},
]


static func step(id: String) -> Dictionary:
	for s in STEPS:
		if String(s["id"]) == id:
			return s
	return {}


static func ids(phase: String = "", kind: String = "") -> Array[String]:
	var out: Array[String] = []
	for s in STEPS:
		if (phase == "" or s["phase"] == phase) and (kind == "" or s["kind"] == kind):
			out.append(String(s["id"]))
	return out


## 这一步跑不跑：{run, why, key}。必需步骤永远 run；未登记的步骤不跑（why = unknown）。
## [param on] 宿主给的有效值查询（Callable(key: String) -> bool），空 = 全开（原基线）。
static func allow(id: String, on: Callable = Callable()) -> Dictionary:
	var s := step(id)
	if s.is_empty():
		return {"run": false, "why": "unknown", "key": ""}
	var key := String(s["key"])
	if s["kind"] == REQUIRED or key == "" or not on.is_valid():
		return {"run": true, "why": "", "key": key}
	var want: Variant = on.call(key)
	if want is bool and not want:
		return {"run": false, "why": "off", "key": key}
	return {"run": true, "why": "", "key": key}


static func runs(id: String, on: Callable = Callable()) -> bool:
	return bool(allow(id, on)["run"])


## 整张表按给定开关的判定（记录与工具用）：[{id, kind, phase, key, run, why}]
static func plan(on: Callable = Callable(), phase: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in STEPS:
		if phase != "" and s["phase"] != phase:
			continue
		var a := allow(String(s["id"]), on)
		out.append({"id": s["id"], "kind": s["kind"], "phase": s["phase"], "key": s["key"], "run": a["run"], "why": a["why"]})
	return out


## 全部可选键（替身「全关」用）
static func optional_keys() -> Array[String]:
	var out: Array[String] = []
	for s in STEPS:
		var key := String(s["key"])
		if s["kind"] == OPTIONAL and key != "" and not out.has(key):
			out.append(key)
	return out
