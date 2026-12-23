## ARMOR-01：这件道具摆在棋盘上时，给**自己这一边每一把**合条件的武器的加成（石板披甲「全部武器急速 −10%」、符线长袍「法杖和带元素的武器急速 +10%」）。
## 不看位置，和邻接的增益（只给挨着的）是两件事。编译时在规则都挂好以后判（[method BattleCompiler._apply_weapon_auras]），
## 所以附魔、晶石带来的元素也算；拿走就没有，不写进实例、不进存档。
class_name WeaponAura
extends Resource

const WEAPONS := "weapons"
const ARCANE := "arcane"

## weapons：每一把武器、法杖；arcane：法杖，和现在带元素的武器
@export_enum("weapons", "arcane") var who: String = WEAPONS
@export var mods: Array[StatModifier] = []


func fits(item: CompiledItem) -> bool:
	if item == null:
		return false
	var staff := item.tags.has(&"staff")
	if not staff and not item.tags.has(&"weapon"):
		return false
	return who == WEAPONS or staff or not ReactionResolver.elements_of_item(item).is_empty()


## 给界面的一整句：「你的全部武器：急速 -10%」
func describe() -> String:
	return UiText.t("aura." + who) + UiText.t("tip.colon") + Glossary.mods_text(mods)
