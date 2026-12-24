## 有来头的精英（ELITE-MOD-01，设计稿 docs/plans/2026-12-24-prefixed-elites.md）：每个精英点有三成概率，那名精英带一种来头，
## 难打一点，也多给一点。
##
## 开局时用自己的种子抽，记在节点内容里（[constant KEY]），所以别的随机不动、读档不重抽。
## 数值写在这里：开战前的四种由 [method configure] 改编译好的单位，战斗里的两种在 [EliteOriginBattle]。
class_name EliteOrigin
extends RefCounted

const KEY := "elite_origin"
const HASTY := &"hasty"
const PADDED := &"padded"
const GRUDGING := &"grudging"
const STUBBORN := EliteOriginBattle.STUBBORN
const SMOLDERING := EliteOriginBattle.SMOLDERING
const LADEN := &"laden"
const ALL: Array[StringName] = [HASTY, PADDED, GRUDGING, STUBBORN, SMOLDERING, LADEN]

## 抽中的机会（百分比）；一局里同一种最多几次
const CHANCE := 30
const MOST_EACH := 2
## 打赢多给的经验（百分比）
const XP_BONUS := 30

# 设计稿的首测值按胜率调过：同一套装备打带来头的，胜率比没有来头的低 5～12 个百分点（记录在 docs/collaboration/推进/工作中/fix-05/ELITE-MOD-01.md）
const HASTY_SPEED := 20
const HASTY_HP := 15
const PADDED_ARMOR := 35
const PADDED_SLOW := 10
const GRUDGING_STEP := 3
const GRUDGING_HP := 12
const STUBBORN_HP := 15
const LADEN_HP := 8


static func of(content: Dictionary) -> StringName:
	var id := StringName(String(content.get(KEY, "")))
	return id if ALL.has(id) else &""


#region 抽
## 给整张图的精英点抽。只有随机生成的图抽：教学图、固定地图没有
static func roll_map(run: RunState) -> void:
	if run.map == null or run.chapter == null or run.chapter.profile != &"" or run.chapter.map_source.mode == MapSource.Mode.PRESET:
		return
	var used := {}
	for node_id in run.map.node_ids():
		var node := run.map.get_node(node_id)
		if node.type != &"elite" or not EnemyKit.has_enemy(node.content) or bool(node.content.get("guard", false)):
			continue     # 守着首领的那名守卫有自己的一套
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("elite_origin:%d:%d" % [run.run_seed, node_id])
		if rng.randi_range(1, 100) > CHANCE:
			continue
		var pick := allowed(EnemyKit.spec_of(node.content, run.enemies, run.pool, run.items, true)).filter(
			func(id: StringName) -> bool: return int(used.get(id, 0)) < MOST_EACH)
		if pick.is_empty():
			continue
		var got: StringName = pick[rng.randi_range(0, pick.size() - 1)]
		used[got] = int(used.get(got, 0)) + 1
		node.content[KEY] = String(got)


## 这名精英抽得到哪几种：自己已经有同类本事的不抽那一种；冰做的身子不冒烟（它不吃冰属性伤害，火就没法压住）
static func allowed(spec: CombatantSpec) -> Array[StringName]:
	var out: Array[StringName] = []
	if spec == null:
		return out
	var quick := spec.trick == &"spring_wind" or _does(spec, _speeds_up)
	var burns := spec.element_body == DamageTypes.FIRE or _does(spec, _sets_fire) or _loads_fire(spec)
	var spiteful := _does(spec, func(e: CombatEffect) -> bool: return e is LowHpEmpower)
	for id in ALL:
		if id == HASTY and quick or id == SMOLDERING and (burns or spec.element_body == DamageTypes.ICE) or id == GRUDGING and spiteful:
			continue
		out.append(id)
	return out


static func _does(spec: CombatantSpec, test: Callable) -> bool:
	var rules: Array = spec.set_rules.duplicate()
	for it: CompiledItem in spec.items:
		rules.append_array(it.rules)
	return rules.any(func(r: AbilityRule) -> bool: return r != null and r.effects.any(test))


static func _speeds_up(e: CombatEffect) -> bool:
	return e is HastenItem or e is ShiftAxis and (e as ShiftAxis).axis == StatAxes.ATTACK_SPEED and (e as ShiftAxis).delta > 0 \
		and (e as ShiftAxis).target != CombatEffect.Target.OPPONENT


static func _sets_fire(e: CombatEffect) -> bool:
	return e is ApplyStatus and (e as ApplyStatus).target != CombatEffect.Target.SELF and _is_fire((e as ApplyStatus).buff)


static func _is_fire(buff: BuffDef) -> bool:
	return buff != null and buff.is_debuff and (buff.element == DamageTypes.FIRE or buff.id == &"scorched_blood")


## 法杖轮读的晶石
static func _loads_fire(spec: CombatantSpec) -> bool:
	for it: CompiledItem in spec.items:
		for entry in it.loaded:
			if _is_fire(ContentLibrary.buffs().get((entry.get("applies", {}) as Dictionary).get("buff", &""))):
				return true
	return false
#endregion


## 编译、难度倍率都算完之后接上：在它们的结果上再乘一次
static func configure(spec: CombatantSpec, content: Dictionary) -> void:
	var id := of(content)
	if spec == null or id == &"":
		return
	match id:
		HASTY:
			EnemyKit.speed_by(spec, 1.0 + HASTY_SPEED / 100.0, true)
			_scale_hp(spec, -HASTY_HP)
		PADDED:
			EnemyKit.speed_by(spec, 1.0 - PADDED_SLOW / 100.0, false)
			if spec.baseline != null:
				spec.baseline.ensure(BattleStats.MAX_ARMOR).add_flat(PADDED_ARMOR * StatMath.ONE)
		GRUDGING:
			spec.amps.append(DamageAmp.make(&"origin_grudging", GRUDGING_STEP, DamageAmp.When.PER_TENTH_LOST))
			_scale_hp(spec, -GRUDGING_HP)
		LADEN:
			_scale_hp(spec, LADEN_HP)
		_:
			spec.role = EliteOriginBattle.make(id)
			if id == STUBBORN:
				_scale_hp(spec, -STUBBORN_HP)
	spec.passives.append(PassiveNote.make(StringName("origin_" + String(id)), short_name(id), 1, [], what(id)))


static func _scale_hp(spec: CombatantSpec, percent: int) -> void:
	spec.max_hp = roundi(spec.max_hp * (1.0 + percent / 100.0))


#region 多给的
## 打赢多掉几件
static func extra_count(content: Dictionary) -> int:
	var id := of(content)
	return 0 if id == &"" else 2 if id == LADEN else 1


static func xp_mult(content: Dictionary) -> float:
	return 1.0 + XP_BONUS / 100.0 if of(content) != &"" else 1.0


## 多掉的那几件：从它身上还没掉的里抽，抽完了按精英多给的那一件再抽
static func extra_drops(content: Dictionary, dropped: Array, rule: DropRule, items: ItemDatabase, rng: RandomNumberGenerator) -> Array[StringName]:
	var out: Array[StringName] = []
	var n := extra_count(content)
	if n == 0 or items == null:
		return out
	var left := DropResolver.carried_ids(content).filter(func(id: StringName) -> bool: return DropResolver.is_droppable(items.get_def(id)))
	for id in dropped:
		left.erase(id)
	for i in n:
		if left.is_empty():
			var more := DropResolver.bounty_pick(rule, items, &"elite", rng)
			if more != &"":
				out.append(more)
			continue
		out.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return out
#endregion


#region 文字
static func short_name(id: StringName) -> String:
	return UiText.t("origin.name." + String(id)).strip_edges()


## 写在名字前面的（没有来头 = 空）
static func prefix(content: Dictionary) -> String:
	var id := of(content)
	return UiText.t("origin.name." + String(id)) if id != &"" else ""


## 改了什么（只说打起来的那一半）
static func what(id: StringName) -> String:
	var args: Array = {
		HASTY: [HASTY_SPEED, HASTY_HP], PADDED: [PADDED_ARMOR, PADDED_SLOW], GRUDGING: [GRUDGING_HP, GRUDGING_STEP],
		STUBBORN: [STUBBORN_HP, EliteOriginBattle.HOLD_SEC],
		SMOLDERING: [EliteOriginBattle.SMOKE_SEC, EliteOriginBattle.SMOKE_STACKS, EliteOriginBattle.DOUSE_SEC], LADEN: [LADEN_HP],
	}.get(id, [])
	return UiText.t("origin.what." + String(id)) % args if ALL.has(id) else ""


## 敌情那一行：改了什么，打赢多给什么（没有来头 = 空）
static func intel(content: Dictionary) -> String:
	var id := of(content)
	if id == &"":
		return ""
	return UiText.t("origin.intel") % [short_name(id), what(id), XP_BONUS, extra_count(content)]
#endregion
