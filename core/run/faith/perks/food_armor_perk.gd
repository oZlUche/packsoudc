## 自然 3 级（093）：开战时按棋盘上食物的数量与稀有度给护甲：每件 base + per_rarity × 稀有度
class_name FoodArmorPerk
extends FaithPerk

@export var food_tag: StringName = &"food"
@export var base: float = 2.0
@export var per_rarity: float = 2.0


func compile_into(input: CompileInput, board: GridInventory, run: RunState) -> void:
	var total := 0.0
	var food := FoodModule.of(run)     # 458：食物吃了才算 —— 按生效中的每份饱食给
	if food != null:
		for d in food.active_defs():
			total += base + per_rarity * float(d.rarity)
	elif board != null:
		total = _on_board(board)
	if total > 0.0:
		var m := StatModifier.new()
		m.stat = BattleStats.MAX_ARMOR
		m.amount = total
		input.baseline_mods.append(m)


func _on_board(board: GridInventory) -> float:
	var total := 0.0
	for inst in board.items():
		var it := inst as ItemInstance
		if it.def != null and not it.is_staked() and it.def.tags.has(food_tag) and not board.acts_as_bag(it.def):
			total += base + per_rarity * float(it.def.rarity)
	return total


func _summary() -> String:
	return UiText.t("perk.food_armor") % [base, per_rarity]


## 103：作用于角色本身 → 进 buff 栏
func battle_note(_run: RunState) -> String:
	return describe()
