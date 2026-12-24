## 涨潮夫人（MAP07-D，设计稿 docs/plans/2026-12-23-map-07-stranded-hulk.md「首领」）：每 [constant EVERY] 水涨一行，
## 从背包能用的最下面一行往上淹，最多 [constant ROWS] 行。碰到水的武器急速 −[constant SLOW]%，不管被淹几格。
## 她的生命每被打掉 [constant STEP] %，水退一行；看的是掉到过的最低处，每一段只退一次，回血以后再掉不重退。
##
## 哪把武器在第几行水里开战前定好（[member uids] 和 [member rows] 一一对应，[FoePrepare]）。急速照平常的规矩：正在走的这一轮不变，下一轮起算
class_name TideRise
extends FoeTrick

const EVERY := 6 * StatMath.ONE
const ROWS := 3
const SLOW := 20
const STEP := 25

## 现在淹了几行
var level := 0
var rows: Array[int] = []
var _next := EVERY
var _broken := 0


func setup(spec: CombatantSpec) -> void:
	rows = spec.trick_rows.duplicate()


## 背包能用的格最下面在第几行（没有 = −1）
static func floor_of(board: GridInventory) -> int:
	if board != null:
		for y in range(board.size.y - 1, -1, -1):
			for x in board.size.x:
				if board.is_covered(Vector2i(x, y)):
					return y
	return -1


## 水涨到第几行时碰到它：uid → 1～[constant ROWS]；涨满也碰不到的不在里面。只看真会出手的武器
static func reach(board: GridInventory, me: CombatantSpec) -> Dictionary:
	var out := {}
	var bottom := floor_of(board)
	if bottom < 0 or me == null:
		return out
	for it in me.items:
		if not it.tags.has(&"weapon") or not it.is_active() or not board.has_item(it.source_uid):
			continue
		var item := board.get_item(it.source_uid)
		var low := -1
		for c in item.cells():
			low = maxi(low, item.origin.y + c.y)
		if bottom - low < ROWS:
			out[it.source_uid] = bottom - low + 1
	return out


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	if level < ROWS:
		_set_level(ctx, owner, level + 1)


func hurt(ctx: BattleContext, owner: CombatantRuntime, _amount: int) -> void:
	var hp := owner.resources.current(BattleStats.RES_HP)
	var full := owner.resources.maximum(BattleStats.RES_HP)
	if hp <= 0 or full <= 0:
		return
	@warning_ignore("integer_division")
	var lost := (full - hp) * 100 / full / STEP
	if lost <= _broken:
		return
	var back := lost - _broken
	_broken = lost
	if level > 0:
		_set_level(ctx, owner, maxi(0, level - back))


func _set_level(ctx: BattleContext, owner: CombatantRuntime, to: int) -> void:
	var victim := ctx.opponent_of(owner)
	var up := to > level
	level = to
	var slow := {}
	for i in uids.size():
		if rows[i] <= level:
			slow[uids[i]] = SLOW
	victim.slowed = slow
	victim.mark_dirty()
	note(ctx, victim.side, {"water": level, "up": up, "wet": slow.keys()})


func describe(spec: CombatantSpec) -> String:
	var names: Array[String] = []
	for i in spec.trick_names.size():
		names.append(UiText.t("trick.tide_row") % [spec.trick_names[i], spec.trick_rows[i]])
	var now := UiText.t("trick.tide_now") % UiText.t("strip.list_sep").join(PackedStringArray(names)) if not names.is_empty() else UiText.t("trick.tide_none")
	return UiText.t("trick.tide") % [StatMath.to_int(EVERY), ROWS, SLOW, STEP] + now


func line(e: BattleEvent, item: Callable) -> String:
	var names: Array[String] = []
	for uid in e.payload.get("wet", []):
		names.append(String(item.call(int(uid))))
	var text := UiText.t("trick.tide_up" if bool(e.payload.get("up", false)) else "trick.tide_down") % e.get_int(&"water")
	return text + (UiText.t("trick.tide_wet") % UiText.t("strip.list_sep").join(PackedStringArray(names)) if not names.is_empty() else "")
