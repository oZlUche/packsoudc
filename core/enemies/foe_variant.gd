## 遭遇变体（FOE-VARIANT-01，设计稿 docs/plans/2026-12-15-early-game-content.md「遭遇变体」第二、三行）：
## 守门人的两手（[TwoHands]）和错齿大钟（[SplitTeeth]）。补甲（[GuardianReserve]）和泄压（[ClockVent]）是另外两种，同一场最多一种。
##
## 内容里只记抽中了哪一种（[constant KEY]），哪两件武器每次从配装现认 —— 配装后来变了、凑不齐，就是普通敌人。
class_name FoeVariant
extends RefCounted

const KEY := "variant"
const HANDS := &"two_hands"
const TEETH := &"split_teeth"
## 抽中的机会（百分比）；没抽中的照原来的补甲 / 泄压走
const CHANCE := 50
const GUARDIAN := &"core_guardian"
const GUARDIAN_SWORD := &"mithril_sword"
const CLOCK := &"great_clock"
const PENDULUM := &"pendulum_blade"


## 这一局这名首领抽不抽得中（自己的种子，不动别的随机）；凑不齐两件 = 不抽
static func roll(run: RunState, content: Dictionary) -> StringName:
	var enemy := StringName(String(content.get("enemy", "")))
	var id: StringName = HANDS if enemy == GUARDIAN else TEETH if enemy == CLOCK else &""
	if id == &"":
		return &""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("boss_variant:%d:%s" % [run.run_seed, id])
	if rng.randi_range(1, 100) > CHANCE:
		return &""
	var spec := EnemyKit.spec_of(content, run.enemies, run.pool, run.items, true)
	return id if not pair_of(spec, id, run.items).is_empty() else &""


## 编译完接上：配装里认得出那两件才有
static func configure(spec: CombatantSpec, content: Dictionary, enemy: StringName, items: ItemDatabase) -> void:
	var id := StringName(String(content.get(KEY, "")))
	if spec.trick != &"" or not ((id == HANDS and enemy == GUARDIAN) or (id == TEETH and enemy == CLOCK)):
		return
	var pair := pair_of(spec, id, items)
	if not pair.is_empty():
		spec.trick = id
		spec.trick_uids = pair


## [主手, 副手] 或 [先落的钟摆, 晚落的钟摆]；凑不齐 = 空。副手挑其余武器里最重的，一样重取配装里靠前的
static func pair_of(spec: CombatantSpec, id: StringName, items: ItemDatabase) -> Array[int]:
	var out: Array[int] = []
	if spec == null or items == null:
		return out
	var lead: StringName = GUARDIAN_SWORD if id == HANDS else PENDULUM
	var off: CompiledItem = null
	var best := -1
	for it: CompiledItem in spec.items:
		if it == null or not _swings(it):
			continue
		if out.is_empty() and it.def_id == lead:
			out.append(it.source_uid)
			continue
		if id == TEETH and it.def_id != PENDULUM:
			continue
		var weight := ItemWeight.of(items.get_def(it.def_id))
		if weight > best:
			best = weight
			off = it
	if out.is_empty() or off == null:
		return [] as Array[int]
	out.append(off.source_uid)
	return out


## 会自己按冷却出手的武器
static func _swings(it: CompiledItem) -> bool:
	return it.tags.has(&"weapon") and not it.stopped and it.rules.any(func(r: AbilityRule) -> bool:
		return r != null and r.trigger != null and r.trigger.is_self_driven() and r.cadence is CooldownCadence)


## 战报里的秒数：一位小数，整数不带 .0
static func sec(v: int) -> String:
	return str(snappedf(StatMath.to_float(v), 0.1)).trim_suffix(".0")
