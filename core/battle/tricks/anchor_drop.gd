## 司锚人（MAP07-D，设计稿 docs/plans/2026-12-23-map-07-stranded-hulk.md「首领」）：每 [constant EVERY] 抛一次锚，
## 砸中背包里占格最多的那一列，那一列上的武器停 [constant HOLD]。武器只要有一格在那一列就停；盾、药、材料照旧。
##
## 砸哪一列由摆放定死、不掷随机数：[method column_of] 战前标、开战用同一份（[FoePrepare] 填：[member value] = 第几列，[member uids] = 会停的武器），
## 按船歪了以后的位置算。停住走 [ItemHold]
class_name AnchorDrop
extends FoeTrick

const EVERY := 8 * StatMath.ONE
const HOLD := 2 * StatMath.ONE

var _next := EVERY


## [param board] 上占格最多的一列；一样多取靠低舷的（[param low]：−1 左低，1 右低，放平时取左边的）。没有东西 = −1
static func column_of(board: GridInventory, low: int) -> int:
	if board == null:
		return -1
	var best := -1
	var most := 0
	for i in board.size.x:
		var x := board.size.x - 1 - i if low > 0 else i
		var n := 0
		for y in board.size.y:
			n += int(board.cell_uid(Vector2i(x, y)) != GridInventory.EMPTY_UID)
		if n > most:
			most = n
			best = x
	return best


## 有一格在 [param column] 列上、真会出手的武器（uid），从上到下。[param me] = 这块棋盘编译出来的一方
static func weapons_on(board: GridInventory, me: CombatantSpec, column: int) -> Array[int]:
	var out: Array[int] = []
	if board == null or me == null or column < 0:
		return out
	for y in board.size.y:
		var uid := board.cell_uid(Vector2i(column, y))
		if uid == GridInventory.EMPTY_UID or out.has(uid):
			continue
		var it := me.item_of(uid)
		if it != null and it.is_active() and it.tags.has(&"weapon"):
			out.append(uid)
	return out


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	var victim := ctx.opponent_of(owner)
	for uid in uids:
		ItemHold.stop(ctx, victim, uid, HOLD)
	note(ctx, victim.side, {"stopped": uids.duplicate(), "hold": HOLD, "column": value})


func describe(spec: CombatantSpec) -> String:
	var now := UiText.t("trick.anchor_now") % UiText.t("strip.list_sep").join(PackedStringArray(spec.trick_names)) if not spec.trick_names.is_empty() else UiText.t("trick.anchor_none")
	return UiText.t("trick.anchor") % [StatMath.to_int(EVERY), StatMath.to_int(HOLD)] + now


func line(e: BattleEvent, item: Callable) -> String:
	var names: Array[String] = []
	for uid in e.payload.get("stopped", []):
		names.append(String(item.call(int(uid))))
	if names.is_empty():
		return UiText.t("trick.anchor_miss")
	return UiText.t("trick.anchor_hit") % [UiText.t("strip.list_sep").join(PackedStringArray(names)), StatMath.to_int(HOLD)]
