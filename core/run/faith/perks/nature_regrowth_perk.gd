## 信仰重构 D（交接方案 §6.3）：自然之神的战斗机制 —— 奉神即有，各层全开（作者 2026-11-30 删了信力等级，原来按阶开层）。
## 信仰窗一条一行：[member part] 0 = 基础（只有它编译），1～3 = 多出来的那句。食物件数编译时按棋盘数
class_name NatureRegrowthPerk
extends FaithPerk

@export var part: int = 0
## 信仰重构 E：按对照台架缩短（一场大多不到 6 秒）—— 第一次在第 [member first_sec] 秒，之后每 [member pulse_sec] 秒
@export var first_sec: float = 2.0
@export var pulse_sec: float = 4.0
@export var pulse_percent: int = 2
@export var store_percent: int = 20
@export var cap_percent: int = 15
@export var low_percent: int = 50
@export var release_gap_sec: float = 6.0
@export var food_percent: int = 2
@export var food_cap: int = 3
@export var heal_mark: int = 10
## 进加时的短时减伤（buff `nature_guard` 自己定时长与轴），这里只写说明用
@export var guard_sec: float = 3.0


func compile_into(input: CompileInput, board: GridInventory, run: RunState) -> void:
	if part != 0:
		return
	var food := FoodModule.of(run)     # 458：食物吃了才算 —— 数生效中的饱食
	input.rules.append(rule_at(food.count() if food != null else food_on(board)))


## 棋盘上有效的食物几件（包、不参战、整件休眠的不算）
static func food_on(board: GridInventory) -> int:
	if board == null:
		return 0
	var n := 0
	var tag := FaithState.board_tag(board)
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst.def != null and inst.def.tags.has(&"food") and _counts(board, inst, tag):
			n += 1
	return n


## 有效的道具：有战斗定义、不是包、没标不参战、没整件休眠
static func _counts(board: GridInventory, inst: ItemInstance, active_faith: StringName) -> bool:
	if inst == null or inst.def == null or inst.def.combat == null or board.acts_as_bag(inst.def) or inst.is_benched():
		return false
	return not FaithState.is_inert(inst.def, active_faith)


func rule_at(food: int = 0) -> AbilityRule:
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.RESOURCE_CHANGED, BattleEvent.DAMAGE, BattleEvent.OVERTIME_STACKED] as Array[StringName]
	trig.pulse = true
	var cad := FaithPulseCadence.new()
	cad.first_sec = first_sec
	cad.every_sec = pulse_sec
	var eff := NatureRegrowth.new()
	eff.pulse_percent = pulse_percent
	eff.store_percent = store_percent
	eff.cap_percent = cap_percent
	eff.low_percent = low_percent
	eff.release_gap_sec = release_gap_sec
	eff.food_percent = food_percent
	eff.food_cap = food_cap
	eff.food = food
	eff.heal_mark = heal_mark
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = cad
	rule.effects.append(eff)
	return rule


func _summary() -> String:
	match part:
		1:
			return UiText.t("perk.nature_regrowth_1") % [low_percent, TextTemplate.num(release_gap_sec)]
		2:
			return UiText.t("perk.nature_regrowth_2") % [food_percent, food_cap]
		3:
			return UiText.t("perk.nature_regrowth_3") % TextTemplate.num(guard_sec)
	return UiText.t("perk.nature_regrowth") % [TextTemplate.num(pulse_sec), pulse_percent, store_percent, cap_percent]


func battle_note(_run: RunState) -> String:
	return _summary() if part == 0 else ""
