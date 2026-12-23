## MOD-09：进度与辅助展示的键表（只读登记，不接宿主）。
##
## 七项：普通经验与升级、图鉴、成就、统计日志、回放归档、行动预览、摆放试算。每项登记稳定键、默认、硬依赖、
## 负责的既有服务、写点、关闭后的行为。主线通关、教程权益、章节解锁、重复结算防护不在表里，始终由宿主处理。
class_name Mod09Keys
extends RefCounted

const XP := &"progress.xp"
const CODEX := &"progress.codex"
const ACHIEVEMENTS := &"progress.achievements"
const STATS := &"progress.stats"
const REPLAY := &"progress.replay"
const PREVIEW := &"assist.preview"
const TRIAL := &"assist.trial"

const VERSION := 1

const ORDER: Array[StringName] = [XP, CODEX, ACHIEVEMENTS, STATS, REPLAY, PREVIEW, TRIAL]

## side：progress = 进度侧（按事件号出增量）；assist = 纯计算只读
const TABLE := {
	XP: {"side": "progress", "deps": [], "owner": "LevelModule.gain (battle / depth / prayer / event)",
		"writes": "modules.level.xp / history", "event": "battle, move",
		"off": "no new normal xp, so no new normal picks; picks already owed stay; faith reads the level read-only"},
	CODEX: {"side": "progress", "deps": [], "owner": "MetaState._record_codex (in absorb)",
		"writes": "meta.codex", "event": "settle",
		"off": "no codex entry lit or counted; achievements that need codex facts pause"},
	ACHIEVEMENTS: {"side": "progress", "deps": [], "owner": "GameFlow.check_achievements / Achievements.check",
		"writes": "meta.achievements, grants", "event": "settle",
		"off": "no achievement recorded or granted; chapter / difficulty unlocks and clears still go through the host"},
	STATS: {"side": "progress", "deps": [], "owner": "DamageStatsLog.append_battle / recorder.record_run",
		"writes": "slot damage_stats, runs.jsonl", "event": "battle, settle",
		"off": "no new stats rows; old rows stay readable"},
	REPLAY: {"side": "progress", "deps": [], "owner": "GameFlow._record_replay / RunReplays.append",
		"writes": "slot replays/<run_id>/", "event": "battle",
		"off": "no new replay written; old replays stay readable and play the same"},
	PREVIEW: {"side": "assist", "deps": [], "owner": "ActionPreview",
		"writes": "", "event": "",
		"off": "no preview shown; real action cost unchanged"},
	TRIAL: {"side": "assist", "deps": [], "owner": "LayoutTrial",
		"writes": "", "event": "",
		"off": "no trial bench; real placement and undo unchanged"},
}

## 成就里要图鉴事实的种类（图鉴关了这些暂停）
const CODEX_KINDS: Array[StringName] = [&"codex_count", &"codex_has"]

## 依赖等级事件的能力（经验关了，这些拿不到新等级；列原因，不暗开任何神）
const LEVEL_DEPENDENTS := ["level cards (regular picks)", "qualitative picks at qual levels", "god cards gated by level",
	"commission faith level (Pantheon training)"]


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func deps_of(key: StringName) -> Array:
	return entry(key).get("deps", [])


## 旧键 → 新键。本卡七项都没有旧键（宿主的 level 开关是整个局内成长模块，含信仰选牌，含义不同，不迁移）
static func from_legacy(old: String) -> StringName:
	for key in ORDER:
		if String(entry(key).get("legacy", "")) == old and old != "":
			return key
	return &""
