## TRANSFORM-01「会变样的东西」（设计稿 docs/plans/2026-12-24-things-that-change.md）：捡到时很普通，用着用着变成另一件。
##
## 做到多少记在那一件的 [member ItemInstance.state] 里：跨局留着，同名两件各算各的，丢了就没了。
## 变样 = 原地换定义，编号、词条、经历都还是那一件（[method change]）；占格变大的，放不下就先不变。
## 这里管数、摆法、战斗里的两条特别规矩和说明；什么时候记、什么时候变在 [ItemChangeRun]
class_name ItemChange
extends RefCounted

## 做了几次（整数）；册子记的是敌人 id 的清单
const KEY := "change"
const FOES_KEY := "change_foes"

const HITS := "hits"          # 自己命中
const ALONE := "alone"        # 四边空着打完一场
const BLOCKED := "blocked"    # 挡下的伤害
const STEPS := "steps"        # 带着走
const FED := "fed"            # 挨着食物打赢
const FOES := "foes"          # 遇到过几种敌人

const SWORD := &"bare_sword"
const FULL_BOOK := &"full_book"
const BLANK_BOOK := &"blank_book"
const SACK := &"heavy_sack"

## 没变的 → 做什么、做多少、变成什么。口袋不变成东西，打开（"to" 空）
const TABLE := {
	&"rusty_sword": {"by": HITS, "need": 60, "to": SWORD},
	&"closed_bud": {"by": ALONE, "need": 6, "to": &"open_flower"},
	&"cracked_shield": {"by": BLOCKED, "need": 300, "to": &"mended_shield"},
	SACK: {"by": STEPS, "need": 40, "to": &""},
	&"stray_pup": {"by": FED, "need": 8, "to": &"grown_dog"},
	BLANK_BOOK: {"by": FOES, "need": 12, "to": FULL_BOOK},
}
## 口袋里几件、什么稀有度
const SACK_COUNT := 3
const SACK_RARITY := 2
## 对册子里记过的敌人，伤害加几成：没写满、写满
const BOOK_PCT := {BLANK_BOOK: 4, FULL_BOOK: 12}
## 战斗里露出刃的剑：{uid: true}，出过第一下就拿掉
const FIRST := "first_crit"

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]


#region 数
static func row_of(inst: ItemInstance) -> Dictionary:
	return TABLE.get(inst.def.id, {}) if inst != null and inst.def != null else {}


static func foes_of(inst: ItemInstance) -> Array:
	return inst.state.get(FOES_KEY, []) if inst != null else []


static func count(inst: ItemInstance) -> int:
	if String(row_of(inst).get("by", "")) == FOES:
		return foes_of(inst).size()
	return int(inst.state.get(KEY, 0)) if inst != null else 0


static func done(inst: ItemInstance) -> bool:
	var row := row_of(inst)
	return not row.is_empty() and count(inst) >= int(row["need"])


static func add(inst: ItemInstance, n: int) -> void:
	var row := row_of(inst)
	if not row.is_empty() and n > 0:
		inst.state[KEY] = mini(int(row["need"]), count(inst) + n)


static func meet(inst: ItemInstance, foe: String) -> void:
	if foe == "" or done(inst) or foes_of(inst).has(foe):
		return
	var list := foes_of(inst).duplicate()
	list.append(foe)
	inst.state[FOES_KEY] = list


## 存档读回来：数字还原成整数，读不懂的当没做过
static func normalize_state(state: Dictionary) -> void:
	if state.has(KEY):
		var n: Variant = state[KEY]
		if (n is int or n is float) and int(n) > 0:
			state[KEY] = int(n)
		else:
			state.erase(KEY)
	if state.has(FOES_KEY):
		var list: Array = []
		if state[FOES_KEY] is Array:
			for id: Variant in state[FOES_KEY]:
				if id is String and id != "" and not list.has(id):
					list.append(id)
		if list.is_empty():
			state.erase(FOES_KEY)
		else:
			state[FOES_KEY] = list
#endregion


#region 摆法
## 花苞：四边都是包里的格子，都空着
static func alone(board: GridInventory, inst: ItemInstance) -> bool:
	if board == null or inst == null or not board.has_item(inst.uid):
		return false
	var own := {}
	for c in inst.cells():
		own[inst.origin + c] = true
	for at: Vector2i in own:
		for d in DIRS:
			var to := at + d
			if own.has(to):
				continue
			if not board.in_bounds(to) or board.is_blocked(to) or (board.requires_bag and not board.is_covered(to)) or board.cell_uid(to) != GridInventory.EMPTY_UID:
				return false
	return true


## 小狗：挨着食物
static func fed(board: GridInventory, inst: ItemInstance) -> bool:
	if board == null or inst == null or not board.has_item(inst.uid):
		return false
	var near := RuleBreakers.touching(board, inst)
	near.append_array(RuleBreakers.peers(board, inst.uid))
	return near.any(func(uid: int) -> bool: return board.get_item(uid) != null and board.get_item(uid).def.tags.has(FOOD))


const FOOD := &"food"


## 变成 [param to] 时放哪：盖住原来占的每一格，越靠近原来的左上角越先。一个地方都放不下 = 空
static func spot(board: GridInventory, inst: ItemInstance, to: ItemDef) -> Dictionary:
	if board == null or inst == null or to == null or not board.has_item(inst.uid) or (board.vow != null and board.vow.has_twin(board, to, inst.uid)):
		return {}
	var mine: Array[Vector2i] = []
	for c in inst.cells():
		mine.append(inst.origin + c)
	var tries: Array[Vector2i] = [inst.origin]
	var size := to.shape.size_rotated(inst.rotation)
	for dy in size.y:
		for dx in size.x:
			if dx != 0 or dy != 0:
				tries.append(inst.origin - Vector2i(dx, dy))
	for at in tries:
		var covers := {}
		for c in to.cells_rotated(inst.rotation):
			covers[at + c] = true
		if mine.all(func(c: Vector2i) -> bool: return covers.has(c)) and board.can_place_def(to, at, inst.rotation, inst.uid) \
				and BoardStack.stays(board, inst, to, at, inst.rotation):
			return {"at": at}
	return {}


## 原地变样。放不下返回 false，什么都不动
static func change(board: GridInventory, inst: ItemInstance, to: ItemDef) -> bool:
	var found := spot(board, inst, to)
	if found.is_empty():
		return false
	var order := board.order_snapshot()
	var home := inst.container_id
	board.begin_batch()
	board.remove(inst.uid)
	inst.container_id = home     # 原地变样，不算重新放进来
	inst.def = to
	inst.state.erase(KEY)
	inst.state.erase(BoardVow.SPOT_KEY)     # 自己变的，不是玩家挪的
	board.place(inst, found["at"], inst.rotation)
	board.restore_order(order)
	board.end_batch()
	return true
#endregion


#region 战斗
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	if board == null:
		return
	var first := {}
	for it: ItemInstance in board.items():
		if it.def != null and it.def.id == SWORD and not it.is_benched() and not Showcase.shown(board, it):
			first[it.uid] = true
	if not first.is_empty():
		spec.breakers[FIRST] = first


## 露出刃的剑这一场的头一击
static func first_strike(ctx: RuleContext) -> bool:
	return not ctx.owner.breakers.is_empty() and (ctx.owner.breakers.get(FIRST, {}) as Dictionary).erase(ctx.source_uid())


## 包里的册子对 [param foe] 一共加几成；每本各算各的
static func book_pct(board: GridInventory, foe: String) -> int:
	var out := 0
	if board == null or foe == "":
		return out
	for it: ItemInstance in board.items():
		if it.def != null and BOOK_PCT.has(it.def.id) and foes_of(it).has(foe) and not it.is_benched() and not Showcase.shown(board, it):
			out += int(BOOK_PCT[it.def.id])
	return out
#endregion


#region 说明
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null or inst.def == null:
		return out
	if inst.def.id == SWORD:
		out.append(UiText.t("change.first_crit"))
	if BOOK_PCT.has(inst.def.id):
		out.append(UiText.t("change.book") % int(BOOK_PCT[inst.def.id]))
	var row := row_of(inst)
	if row.is_empty():
		return out
	var grid := board as GridInventory
	var idle := ""     # 现在这样摆不算数：为什么
	if not done(inst) and grid != null and grid.requires_bag and grid.has_item(inst.uid):
		if row["by"] == ALONE and not alone(grid, inst):
			idle = "change.not_alone"
		elif row["by"] == FED and not fed(grid, inst):
			idle = "change.not_fed"
	out.append(TipTone.tell(UiText.t("change.by_" + String(row["by"])) % int(row["need"]), idle == ""))
	if done(inst):
		if String(row["to"]) != "":
			out.append(TipTone.state(UiText.t("change.need_room"), true))
	else:
		out.append(TipTone.tell(UiText.t("change.count") % [count(inst), int(row["need"])], idle == ""))
		if idle != "":
			out.append(TipTone.state(UiText.t(idle), false))
	return out
#endregion
