## ARMOR-01：这件道具摆在棋盘上时，给**自己这一边每一把**合条件的武器的加成（石板披甲「全部武器急速 −10%」、符线长袍「法杖和带元素的武器急速 +15%」）。
## 不看位置，和邻接的增益（只给挨着的）是两件事。编译时在规则都挂好以后判（[method BattleCompiler._apply_weapon_auras]），
## 所以附魔、晶石带来的元素也算；拿走就没有，不写进实例、不进存档。
## TRINKET-01：也可以只给自己（[constant SELF]），或按棋盘现在的样子数几份（[member per]：算筹数材质、留白扣数四周的空格）
class_name WeaponAura
extends Resource

const WEAPONS := "weapons"
const ARCANE := "arcane"
const SELF := "self"
const ROW := "row"
const MATERIAL := "material"
const EMPTY_SIDE := "empty_side"
const KIND := "kind"
const TWIN := "twin"

## weapons：每一把武器、法杖；arcane：法杖，和现在带元素的武器；self：只给这件自己（耐力回复这类归到角色身上的属性）；
## row：和这件有一格在同一行的武器（STAR-SMALL-01 纸风车）
@export_enum("weapons", "arcane", "self", "row") var who: String = WEAPONS
## 空 = 一份；material：棋盘上每有一种不同的材质一份（包不算）；empty_side：上下左右每空一格一份（能放东西却没放的，棋盘外不算）；
## kind：棋盘上每有一类不同的东西一份（武器、盾甲、饰物、宠物、其余，[method BagCatalog.kinds_of]）；twin：上下左右挨着另一件同名的就给一份，挨几件都是一份（STAR-SMALL-01 界石）
@export var per: String = ""
@export var mods: Array[StatModifier] = []


## [param board] 只有 row 要看
func fits(item: CompiledItem, giver: int = 0, board: GridInventory = null) -> bool:
	if item == null:
		return false
	if who == SELF:
		return item.source_uid == giver
	var staff := item.tags.has(&"staff")
	if not staff and not item.tags.has(&"weapon"):
		return false
	if who == ROW:
		return _shares_row(board, item.source_uid, giver)
	return who == WEAPONS or staff or not ReactionResolver.elements_of_item(item).is_empty()


static func _shares_row(board: GridInventory, a: int, b: int) -> bool:
	if board == null or not board.has_item(a) or not board.has_item(b):
		return false
	var rows := {}
	for c in board.get_item(b).cells():
		rows[board.get_item(b).origin.y + c.y] = true
	return board.get_item(a).cells().any(func(c: Vector2i) -> bool: return rows.has(board.get_item(a).origin.y + c.y))


## 按 [param board] 现在的摆法是几份
func times(board: GridInventory, uid: int) -> int:
	if per == "":
		return 1
	var inst := board.get_item(uid) if board != null else null
	if inst == null:
		return 0
	if per == KIND:
		return BagCatalog.kinds_of(board).size()
	if per == TWIN:
		return int(RuleBreakers.touching(board, inst).any(func(u: int) -> bool: return board.get_item(u).def.id == inst.def.id))
	var seen := {}
	if per == MATERIAL:
		for raw in board.items():
			var other := raw as ItemInstance
			if other.def != null and other.def.material != "" and not board.acts_as_bag(other.def) and not other.is_benched():
				seen[other.def.material] = true
		return seen.size()
	for c in inst.cells():
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var at: Vector2i = inst.origin + c + step
			if board.in_bounds(at) and not board.is_blocked(at) and (not board.requires_bag or board.is_covered(at)) and board.cell_uid(at) == GridInventory.EMPTY_UID:
				seen[at] = true
	return seen.size()


## 给界面的一整句：「你的全部武器：急速 -10%」「上下左右每空一格：耐力回复 +1（现在 3 格，耐力回复 +3）」
func describe(board: GridInventory = null, uid: int = 0) -> String:
	var head := UiText.t("aura." + who) if who != SELF else ""
	if per != "":
		head = UiText.t("aura.per_" + per) + (UiText.t("tip.sep") + head if head != "" else "")
	var line := head + UiText.t("tip.colon") + Glossary.mods_text(mods)
	if per == "" or board == null or not board.has_item(uid):
		return line
	var n := times(board, uid)
	var total: Array[StatModifier] = []
	for m in mods:
		total.append(StatModifier.make(m.stat, m.mode, m.amount * n))
	if per == TWIN:
		return line + UiText.t("aura.now_twin" if n > 0 else "aura.no_twin")
	return line + UiText.t("aura.now_" + per) % [n, Glossary.mods_text(total)]
