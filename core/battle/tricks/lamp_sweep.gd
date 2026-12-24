## 提灯的监工（MINE-BOSS-03，设计稿 docs/plans/2026-12-24-lamp-foreman.md）：灯照着玩家背包的一块 3×3，每 [constant STAY] 挪到下一块，
## 从左上开始之字形往下，走完从头来。没照到的东西急速 −[constant SLOW]%，有一格照到就算照到。
## 他每第 [constant KNOCK] 镐敲一次灯：灯多停 [constant HOLD]，同时他多 [constant ARMOR] 点护甲。生命掉到一半，灯换成 4×4，从左上重新走，每 [constant STAY_LOW] 一挪。
##
## 照哪几块开战前定好（[member CombatantSpec.trick_blocks]，[FoePrepare] 填）。急速照平常的规矩：正在走的这一轮不变，下一轮起算
class_name LampSweep
extends FoeTrick

const SIDE := 3
const SIDE_LOW := 4
const STAY := 4 * StatMath.ONE
const STAY_LOW := 3 * StatMath.ONE
const SLOW := 50
const KNOCK := 4
const HOLD := 2 * StatMath.ONE
const ARMOR := 40
## 会发光的东西：它自己一直算照到，整件都在它四周一圈里的也算。伸出去一格就不算 —— 按一格就算试过，十二套构筑多带一盏铜油灯，胜率从 51% 涨到 90%
const LAMPS: Array[StringName] = [&"miners_lamp", &"oil_lamp", &"silver_oil_lamp", &"borrowed_flame", &"foreman_lamp", &"night_lantern"]
## 能放东西的格不超过这么多的背包，灯一两下就照完了：他的生命多一成
const SMALL := 16
const SMALL_HP := 10

var blocks: Array[Array] = []
var size := SIDE
## 灯在这条路上的第几块
var at := 0
var _next := 0
var _shown := false
var _swings := 0


#region 开战前：照哪几块
## 这一方背包的灯路：每块 [边长, x, y, 宽, 高, [碰到这一块的道具 uid…]]，先是 3×3 那一趟，再是 4×4 那一趟，各按走的先后。
## 按背包能用的格的外框分块；整块都没有格子的跳过
static func plan(board: GridInventory, me: CombatantSpec) -> Array[Array]:
	var out: Array[Array] = []
	var frame := frame_of(board)
	if frame.size == Vector2i.ZERO:
		return out
	for side_len: int in [SIDE, SIDE_LOW]:
		var columns := ceili(frame.size.x / float(side_len))
		for row in ceili(frame.size.y / float(side_len)):
			for i in columns:
				var column := i if row % 2 == 0 else columns - 1 - i
				var box := Rect2i(frame.position + Vector2i(column, row) * side_len, Vector2i(side_len, side_len)).intersection(frame)
				if covered_in(board, box) > 0:
					out.append([side_len, box.position.x, box.position.y, box.size.x, box.size.y, _touching(board, me, box)])
	return out


static func frame_of(board: GridInventory) -> Rect2i:
	var out := Rect2i()
	for y in (board.size.y if board != null else 0):
		for x in board.size.x:
			if board.is_covered(Vector2i(x, y)):
				var cell := Rect2i(x, y, 1, 1)
				out = cell if out.size == Vector2i.ZERO else out.merge(cell)
	return out


static func covered_in(board: GridInventory, box: Rect2i) -> int:
	var n := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			n += int(board.is_covered(Vector2i(x, y)))
	return n


## 会出手、又没整件贴着灯的那几件：灯照不到就慢
static func dimmed(board: GridInventory, me: CombatantSpec) -> Array[int]:
	var glow := {}
	for raw in board.items():
		var item := raw as ItemInstance
		if item.def.id in LAMPS:
			for c in item.cells():
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						glow[item.origin + c + Vector2i(dx, dy)] = true
	var out: Array[int] = []
	for it in me.items:
		if it.is_active() and board.has_item(it.source_uid):
			var item := board.get_item(it.source_uid)
			if not item.cells().all(func(c: Vector2i) -> bool: return glow.has(item.origin + c)):
				out.append(it.source_uid)
	return out


## 不带类型：战斗包存进去再读出来要一模一样
static func _touching(board: GridInventory, me: CombatantSpec, box: Rect2i) -> Array:
	var out := []
	for it in me.items:
		if it.is_active() and board.has_item(it.source_uid):
			var item := board.get_item(it.source_uid)
			if item.cells().any(func(c: Vector2i) -> bool: return box.has_point(item.origin + c)):
				out.append(it.source_uid)
	return out


## 把灯路、会慢的几件和小背包多的那份生命填进 [param foe]；背包变了再填一次就是新的
static func aim(foe: CombatantSpec, board: GridInventory, me: CombatantSpec) -> void:
	foe.trick_blocks = plan(board, me)
	foe.trick_uids = dimmed(board, me)
	var more := SMALL_HP if board != null and covered_in(board, frame_of(board)) <= SMALL else 0
	if more != foe.trick_value:
		foe.max_hp = roundi(foe.max_hp * (100.0 + more) / (100.0 + foe.trick_value))
		foe.trick_value = more


## 头一趟灯到每一块是第几秒（定点），敲灯多停的也算在内。[param swing] = 他一镐几秒（定点）
static func arrivals(count: int, swing: int) -> Array[int]:
	var out: Array[int] = []
	var move := 0
	var knock := swing * KNOCK
	for i in count:
		out.append(move)
		move += STAY
		while knock > 0 and knock < move:     # 正好撞上时灯先挪
			move += HOLD
			knock += swing * KNOCK
	return out


## 他手里那把镐几秒一下（定点；没有 = 0）
static func swing_of(spec: CombatantSpec) -> int:
	for it in spec.items:
		if it.tags.has(&"weapon"):
			for r in it.rules:
				if r.trigger != null and r.trigger.is_self_driven() and r.cadence != null and r.cadence.estimated_hz(it.stats) > 0.0:
					return StatMath.from_float(1.0 / r.cadence.estimated_hz(it.stats))
	return 0
#endregion


#region 战斗里
func setup(spec: CombatantSpec) -> void:
	blocks = spec.trick_blocks


func path() -> Array[Array]:
	return blocks.filter(func(b: Array) -> bool: return int(b[0]) == size)


func opening(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_shine(ctx, owner)


func due() -> int:
	return _next if not blocks.is_empty() else -1


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	if _shown:
		at = (at + 1) % path().size()
	_move(ctx, owner)


func hurt(ctx: BattleContext, owner: CombatantRuntime, _amount: int) -> void:
	var hp := owner.resources.current(BattleStats.RES_HP)
	if size == SIDE_LOW or blocks.is_empty() or hp <= 0 or hp * 2 > owner.resources.maximum(BattleStats.RES_HP):
		return
	size = SIDE_LOW
	at = 0
	_next = ctx.now
	_move(ctx, owner)


func after_fire(rc: RuleContext, fired: bool) -> void:
	if not fired or rc.runtime.buff != null or not rc.owner.tags_of(rc.source_uid()).has(&"weapon"):
		return
	_swings += 1
	if _swings % KNOCK != 0:
		return
	_next += HOLD
	rc.owner.add_max(BattleStats.RES_ARMOR, ARMOR * StatMath.ONE)
	note(rc.battle, side, {"armor": ARMOR})


## 灯挪到 [member at] 那块，记一笔
func _move(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_shown = true
	_next += STAY if size == SIDE else STAY_LOW
	_shine(ctx, owner)
	var box: Array = path()[at]
	note(ctx, ctx.opponent_of(owner).side, {"lamp": box.slice(1, 5), "nth": at + 1, "big": size == SIDE_LOW, "lit": (box[5] as Array).duplicate()})


func _shine(ctx: BattleContext, owner: CombatantRuntime) -> void:
	if blocks.is_empty():
		return
	var lit: Array = path()[at][5]
	var slow := {}
	for uid in uids:
		if not lit.has(uid):
			slow[uid] = SLOW
	var victim := ctx.opponent_of(owner)
	victim.slowed = slow
	victim.mark_dirty()
#endregion


func describe(spec: CombatantSpec) -> String:
	var text := UiText.t("trick.lamp") % [StatMath.to_int(STAY), SLOW, KNOCK, StatMath.to_int(HOLD), ARMOR, StatMath.to_int(STAY_LOW)]
	return text + (UiText.t("trick.lamp_small") % spec.trick_value if spec.trick_value > 0 else "")


func line(e: BattleEvent, item: Callable) -> String:
	if e.payload.has("armor"):
		return UiText.t("trick.lamp_knock") % [StatMath.to_int(HOLD), e.get_int(&"armor")]
	var names: Array[String] = []
	for uid in e.payload.get("lit", []):
		names.append(String(item.call(int(uid))))
	var text := UiText.t("trick.lamp_big" if bool(e.payload.get("big", false)) else "trick.lamp_at") % e.get_int(&"nth")
	return text + (UiText.t("trick.lamp_lit") % UiText.t("strip.list_sep").join(PackedStringArray(names)) if not names.is_empty() else UiText.t("trick.lamp_bare"))
