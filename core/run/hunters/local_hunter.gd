## HUNTER-02：这张图自己的猎手（[member ChapterDef.local_hunter]）。猎手出现时掷一次：[constant PERCENT] % 是他，不然照旧从猎手池里抽；
## 记在 [member Hunter.local]，跟着存档。掷骰子按局种子和猎手编号现算，不碰猎手的随机流 —— 没写本地猎手的图一步都不变
class_name LocalHunter
extends RefCounted

const PERCENT := 50


## 这只猎手是不是本地人（不是 / 这张图没有 = 空）
static func pick(run: RunState, uid: int) -> StringName:
	var who: StringName = run.chapter.local_hunter if run.chapter != null else &""
	if who == &"" or run.enemies == null or run.enemies.enemy(who) == null:
		return &""
	return who if posmod(hash("%d:local_hunter:%d" % [run.run_seed, uid]), 100) < PERCENT else &""


## 这只本地猎手此刻的本事和实际数（不是本地人 = null）
static func spec_of(run: RunState, hunter_uid: int) -> CombatantSpec:
	if run == null or run.hunters == null or run.enemies == null:
		return null
	var h := run.hunters.by_uid(hunter_uid)
	var def: EnemyDef = run.enemies.enemy(h.local) if h != null and h.local != &"" else null
	if def == null:
		return null
	var spec := CombatantSpec.new()
	spec.trick = def.trick
	FoePrepare.apply(run, spec)
	return spec


## 遇到他、还没开打时那一段：是谁、这一场的实际数（不是本地人 = 空）
static func intel(run: RunState, hunter_uid: int) -> String:
	var spec := spec_of(run, hunter_uid)
	if spec == null or run.hunters.by_uid(hunter_uid).is_errand():
		return ""
	return UiText.t("hunter.local") % [Names.of(run.enemies.enemy(run.hunters.by_uid(hunter_uid).local)), FoeTrick.intel(spec)]


## 会被下套子的套住的那把（uid；不是他、没得套 = -1）
static func snared(run: RunState, hunter_uid: int) -> int:
	var spec := spec_of(run, hunter_uid)
	return spec.trick_uids[0] if spec != null and spec.trick == &"loop_snare" and not spec.trick_uids.is_empty() else -1
