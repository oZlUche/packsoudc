## GEAR-01：摆法条件 —— 这件道具在整块棋盘上摆成某个样子时才有的那一层（属性修饰与规则）。编译时按开战这一刻的摆法判（[BattleCompiler] 第 4d 步），
## 拿走条件就没有，不写进实例、不进存档。
class_name PlacementBonus
extends Resource

## 右边空着：占着的每一行，从这件往右直到棋盘边，一件东西都没有（包不算东西，没铺包的空格也算空）
const RIGHT_CLEAR := "right_clear"
## 占着棋盘最上一行
const TOP_ROW := "top_row"
## 指着的那格空着（同矿灯，[ClearAbove]；没转时朝上）
const ABOVE_CLEAR := "above_clear"
## 指着的方向每连着空一格给一份，最多 [member most] 份
const EACH_ABOVE := "each_above"

@export_enum("right_clear", "top_row", "above_clear", "each_above") var when: String = RIGHT_CLEAR
## 施加给这件道具的属性修饰
@export var mods: Array[StatModifier] = []
## 多出来的规则
@export var rules: Array[AbilityRule] = []
## 按格数给的最多几份
@export var most: int = 1


## 现在的摆法给几份修饰；没满足 = 0
func times(board: GridInventory, uid: int) -> int:
	if when == EACH_ABOVE:
		var inst := board.get_item(uid) if board != null else null
		return mini(most, ClearAbove.depth(board, inst)) if inst != null else 0
	return int(met(board, uid))


## [param uid] 现在的摆法满不满足
func met(board: GridInventory, uid: int) -> bool:
	var inst := board.get_item(uid) if board != null else null
	if inst == null:
		return false
	match when:
		RIGHT_CLEAR:
			for c in inst.cells():
				var at: Vector2i = inst.origin + c
				for x in range(at.x + 1, board.size.x):
					var other := board.cell_uid(Vector2i(x, at.y))
					if other != GridInventory.EMPTY_UID and other != uid:
						return false
			return true
		TOP_ROW:
			return inst.cells().any(func(c: Vector2i) -> bool: return inst.origin.y + c.y == 0)
		ABOVE_CLEAR:
			return ClearAbove.clear(board, inst)
		EACH_ABOVE:
			return ClearAbove.depth(board, inst) > 0
	return false


## 给界面的一整句：条件 + 修饰 + 规则，数只来自字段
func describe() -> String:
	var bits: Array[String] = []
	if not mods.is_empty():
		bits.append(Glossary.mods_text(mods))
	for r in rules:
		if r != null:
			bits.append(Glossary.rule_text(r))
	return UiText.t("place.%s" % when) + UiText.t("tip.colon") + UiText.t("repair.sep").join(bits) \
		+ (UiText.t("place.most") % most if when == EACH_ABOVE else "")
