## GLOVE-01：三双靴子（设计稿 docs/plans/2026-12-24-gloves-and-boots.md）。碰到背包最下一排才算穿着，一次只算靠左的那双。
##
## 这里只管摆法和说明，用起来在 [BootsRun]：
## - 毡靴：每图头几次超重多付的行动点各少 1
## - 钉靴：走进战斗点的那一场，开战多一截护甲；在船骸和山径翻倍
## - 软底鞋：每图一次，走过一个普通战斗点不打；敌人和东西都留在原处
## - 踩水靴：毡靴那条照旧；遇到水、雷云、寒意，每图头两次不算。手里那把伞的格挡和庇护不用穿着也在
class_name Boots
extends RefCounted

const FELT := &"felt_boots"
const NAILED := &"nailed_boots"
const SOFT := &"soft_soles"
const RAIN := &"rain_boots"     # FUSE-01：毡靴那条照旧，再加一条自己的
const IDS: Array[StringName] = [FELT, NAILED, SOFT, RAIN]

const FELT_USES := 2
const RAIN_USES := 2
## 矿井的水、山径的雷云都是侵蚀，只有这两章的算
const RAIN_CHAPTERS: Array[StringName] = [&"sunken_mine", &"thunder_ridge"]
const NAILED_ARMOR := 24
const NAILED_MULT := 2
const NAILED_CHAPTERS: Array[StringName] = [&"stranded_hulk", &"thunder_ridge"]


#region 穿没穿着
static func is_boots(def: ItemDef) -> bool:
	return def != null and IDS.has(def.id)


## 背包最下一排（能放东西的格子里最低的那排）；没有格子 = -1
static func bottom_row(board: GridInventory) -> int:
	for y in range(board.size.y - 1, -1, -1):
		for x in board.size.x:
			if board.is_covered(Vector2i(x, y)):
				return y
	return -1


## 现在穿着的那双；没穿 = null
static func worn(board: GridInventory) -> ItemInstance:
	if board == null:
		return null
	var best: ItemInstance = null
	var best_x := 0
	var row := -2     # 有靴子才去找最下一排
	for it: ItemInstance in board.items():
		if not is_boots(it.def) or it.is_benched() or Showcase.shown(board, it):
			continue
		if row == -2:
			row = bottom_row(board)
		var x := _left_on(it, row)
		if x >= 0 and (best == null or x < best_x):
			best = it
			best_x = x
	return best


static func wearing(board: GridInventory, id: StringName) -> bool:
	var it := worn(board)
	return it != null and it.def.id == id


## 这件在 [param row] 那排最左的格子；没碰到 = -1
static func _left_on(it: ItemInstance, row: int) -> int:
	var x := -1
	for local in it.cells():
		var c := it.origin + local
		if c.y == row and (x < 0 or c.x < x):
			x = c.x
	return x


## 毡靴那条现在算不算
static func felt_on(board: GridInventory) -> bool:
	return wearing(board, FELT) or wearing(board, RAIN)


## 背包里没起作用的靴子（没穿上、或者已经穿着另一双）：图标要变淡。打架时有用的不淡
static func idle(board: ItemContainer, inst: ItemInstance) -> bool:
	var grid := board as GridInventory
	return inst != null and is_boots(inst.def) and inst.def.combat == null and grid != null and grid.requires_bag and grid.has_item(inst.uid) and worn(grid) != inst
#endregion


## 悬浮窗：规则一行；在背包里时写穿没穿着、这张图还剩几次。没穿上、次数用完的那条是灰的（[TipTone]）。
## [param left] 是 [method BootsRun.left]；不在局里 = 空，不写次数
static func tip_lines(inst: ItemInstance, board: ItemContainer, left: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	if inst == null or not is_boots(inst.def):
		return out
	var grid := board as GridInventory
	var laid := grid != null and grid.requires_bag and grid.has_item(inst.uid)
	var on := not laid or worn(grid) == inst
	var cuts := int(left.get("cuts", 1))
	var dry := int(left.get("rain", 1))
	var spent := bool(left.get("soft", false))
	match inst.def.id:
		FELT:
			out.append(TipTone.tell(UiText.t("tip.felt_boots") % FELT_USES, on and cuts > 0))
		NAILED:
			out.append(TipTone.tell(UiText.t("tip.nailed_boots") % NAILED_ARMOR, on))
		SOFT:
			out.append(TipTone.tell(UiText.t("tip.soft_soles"), on and not spent))
		RAIN:
			out.append(TipTone.tell(UiText.t("tip.felt_boots") % FELT_USES, on and cuts > 0))
			out.append(TipTone.tell(UiText.t("tip.rain_boots") % RAIN_USES, on and dry > 0))
	out.append(TipTone.tell(UiText.t("tip.boots_rule"), on))
	if not laid:
		return out
	if not on:
		out.append(TipTone.state(UiText.t("tip.boots_other" if worn(grid) != null and _left_on(inst, bottom_row(grid)) >= 0 else "tip.boots_off"), false))
		return out
	out.append(TipTone.state(UiText.t("tip.boots_on"), true))
	if left.is_empty():
		return out
	match inst.def.id:
		FELT:
			out.append(TipTone.tell(UiText.t("tip.felt_left") % cuts, cuts > 0))
		RAIN:
			out.append(TipTone.tell(UiText.t("tip.rain_left") % [cuts, dry], cuts > 0 or dry > 0))
		SOFT:
			if spent:
				out.append(TipTone.tell(UiText.t("tip.soft_spent"), false))
	return out
