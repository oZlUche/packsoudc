## 信仰重构 C（交接方案 §6.6）：狩猎之神的战斗机制 —— 奉神即有，两档全开（作者 2026-11-30 删了信力等级，原来按阶开档）。
## 信仰窗一条一行：[member part] 0 = 基础（只有它编译），1、2 = 那一阶多的那句，3 = 战利品偏向（[method modify_loot]）。
## 标记目前按对手的本事自动挑（推荐的那个）；战前手动换标记等战前屏的样张（报告 331 §差异）
class_name HuntDismantlePerk
extends FaithPerk

@export var part: int = 0
@export var point_gap_sec: float = 0.5
@export var stage1: int = 3
@export var stage2: int = 6
@export var weaken1: int = 10
@export var weaken2: int = 20
@export var exposed1: int = 5
@export var exposed2: int = 10
## 三阶：拆完第二档并打赢，这一场的珍宝往兽材 / 素材偏（[member LootContext.category_bias]，换掉一份普通的，不多给一件）
@export var loot_bias: int = 20


func compile_into(input: CompileInput, _board: GridInventory, run: RunState) -> void:
	if part != 0:
		return
	var rule := rule_at()
	if P07HuntRun.clue_on(run):     # P07-L1-03：候选开关开着的那一局，第一档另记一条分标线索
		(rule.effects[0] as HuntDismantle).clue = true
	var armed := P07HuntRun.armed(run)     # P07-L1-03 第二段：这一场开战前确认了分标 → 换成分标的那一份（原规则的数字、线索照搬）
	if not armed.is_empty():
		var split := P07HuntRunSplit.from(rule.effects[0] as HuntDismantle, StringName(String(armed["primary"])), StringName(String(armed["secondary"])))
		var effects: Array[CombatEffect] = [split]
		rule.effects = effects
	input.rules.append(rule)


func rule_at() -> AbilityRule:
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.DAMAGE] as Array[StringName]
	var eff := HuntDismantle.new()
	eff.point_gap_sec = point_gap_sec
	eff.stage1 = stage1
	eff.stage2 = stage2
	eff.weaken1 = weaken1
	eff.weaken2 = weaken2
	eff.exposed1 = exposed1
	eff.exposed2 = exposed2
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = EffectRegistry.instantiate(&"cadence", &"always")
	rule.effects.append(eff)
	return rule


func modify_loot(ctx: LootContext, _node_type: StringName) -> void:
	if part != 3 or int(ctx.battle_notes.get("hunt_stage2", 0)) + int(ctx.battle_notes.get(HuntDismantle.SPLIT_KEY, 0)) <= 0:     # P07-L1-03：分标的第二档也算
		return
	for tag in [&"beast_part", &"material", &"component"]:     # 436：零件不再带素材标签，照旧一起偏
		ctx.category_bias[tag] = int(ctx.category_bias.get(tag, 0)) + loot_bias


func _summary() -> String:
	match part:
		1:     # QA-Hunt-Split：攻击节奏按层结算，写明折成几层、实际多少（不改战斗参数）
			var step := HuntDismantle.step_of(StatAxes.ATTACK_SPEED)
			var n1 := HuntDismantle.layers_for(StatAxes.ATTACK_SPEED, weaken1)
			return UiText.t("perk.hunt_1") % [stage1, weaken1, TextTemplate.num(step), n1, TextTemplate.num(n1 * step), exposed1]
		2:
			var n2 := HuntDismantle.layers_for(StatAxes.ATTACK_SPEED, weaken2)
			return UiText.t("perk.hunt_2") % [stage2, weaken2, n2, TextTemplate.num(n2 * HuntDismantle.step_of(StatAxes.ATTACK_SPEED)), exposed2]
		3:
			return UiText.t("perk.hunt_3")
	return UiText.t("perk.hunt") % [TextTemplate.num(point_gap_sec), stage1]


func battle_note(_run: RunState) -> String:
	return _summary() if part == 0 else ""
