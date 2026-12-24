## 船底的合唱（HULK-BOSS-03，设计稿 docs/plans/2026-12-24-third-bosses.md「船底的合唱」）：对面背包横着分左、中、右三段，每 [constant EVERY] 有一段涨水。
## 水里的东西急速 −[constant SLOW]%，耐力消耗减 [constant EASE]%。水先去低的一侧，再到中间，再到高的一侧，来回走；船身放平时从中间开始。
## 他们每 2 秒唱一声，每次涨水伤害加 [constant SWELL]，最多加到 [constant LOUDEST]；对面背包每空一整列少一个声音，伤害减 [constant HUSH]，最多少 [constant MOST_MUTED] 个。
##
## 哪几段、谁碰得到水开战前定好（[member CombatantSpec.trick_blocks]），少几个声音在 [member CombatantSpec.trick_value]，[FoePrepare] 填。
## 急速照平常的规矩：正在走的这一轮不变，下一轮起算；耐力看出手那一刻在不在水里
class_name HullChoir
extends FoeTrick

const BOSS := &"drowned_choir"
const VOICE := &"choir_voices"
const EVERY := 4 * StatMath.ONE
const SLOW := 40
const EASE := 50
const SWELL := 5
const LOUDEST := 54
const HUSH := 8
const MOST_MUTED := 2
## 敌情画头几次涨水
const SHOWN := 6
const LEFT := 0
const MIDDLE := 1
const RIGHT := 2

## 来回走一趟的几段：[x, y, 宽, 高, [碰得到水的 uid…]]
var blocks: Array[Array] = []
## 涨过几次水
var floods := 0
var _base := 0
var _next := EVERY


#region 开战前
## 水走一个来回经过哪几段。[param low] = 哪一侧低（[constant BoardSlide.LEFT] 一类）
static func order_of(low: int) -> Array[int]:
	if low < 0:
		return [LEFT, MIDDLE, RIGHT, MIDDLE]
	if low > 0:
		return [RIGHT, MIDDLE, LEFT, MIDDLE]
	return [MIDDLE, LEFT, MIDDLE, RIGHT]


## 三段各是哪几列：两边一样宽，除不尽的归中间
static func parts_of(board: GridInventory) -> Array[Rect2i]:
	var frame := LampSweep.frame_of(board)
	var wing := roundi(frame.size.x / 3.0)
	var at := frame.position
	var tall := frame.size.y
	return [Rect2i(at, Vector2i(wing, tall)), Rect2i(at.x + wing, at.y, frame.size.x - 2 * wing, tall), Rect2i(frame.end.x - wing, at.y, wing, tall)]


## 水走一个来回；窄到没有中间或两边时，那一段跳过
static func plan(board: GridInventory, me: CombatantSpec, low: int) -> Array[Array]:
	var out: Array[Array] = []
	var parts := parts_of(board)
	for i in order_of(low):
		var box := parts[i]
		if box.has_area():
			out.append([box.position.x, box.position.y, box.size.x, box.size.y, LampSweep.touching(board, me, box)])
	return out


## 整列都空着的有几列；没有能用的格的列不算
static func empty_columns(board: GridInventory) -> int:
	var n := 0
	for x in (board.size.x if board != null else 0):
		var usable := false
		var taken := false
		for y in board.size.y:
			usable = usable or board.is_covered(Vector2i(x, y))
			taken = taken or board.cell_uid(Vector2i(x, y)) != GridInventory.EMPTY_UID
		n += int(usable and not taken)
	return n


static func aim(foe: CombatantSpec, board: GridInventory, me: CombatantSpec, low: int) -> void:
	foe.trick_blocks = plan(board, me, low)
	foe.trick_value = mini(MOST_MUTED, empty_columns(board))


## 涨过 [param n] 次水、少了 [param muted] 个声音，这一声比第一声多多少
static func swell_of(base: int, n: int, muted: int) -> int:
	return mini(maxi(0, LOUDEST - base), SWELL * n) - HUSH * muted


static func base_of(spec: CombatantSpec) -> int:
	for it in spec.items:
		if it.def_id == VOICE:
			return StatMath.to_int(it.stats.total_of(BattleStats.DAMAGE, 0))
	return 0
#endregion


#region 战斗里
func setup(spec: CombatantSpec) -> void:
	blocks = spec.trick_blocks
	_base = base_of(spec)


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	floods += 1
	var victim := ctx.opponent_of(owner)
	var box: Array = blocks[(floods - 1) % blocks.size()] if not blocks.is_empty() else [0, 0, 0, 0, []]
	victim.slowed = {}
	victim.eased = {}
	for uid: int in box[4]:
		victim.slowed[uid] = SLOW
		victim.eased[uid] = EASE
	victim.mark_dirty()
	note(ctx, victim.side, {"flood": box.slice(0, 4), "nth": floods, "wet": (box[4] as Array).duplicate()})


func strike(_ctx: BattleContext, packet: DamagePacket) -> void:
	packet.raw += swell_of(_base, floods, value) * StatMath.ONE
#endregion


func describe(spec: CombatantSpec) -> String:
	var base := base_of(spec)
	var text := UiText.t("trick.choir") % [StatMath.to_int(EVERY), SLOW, EASE, base, SWELL, LOUDEST, HUSH, MOST_MUTED]
	return text + (UiText.t("trick.choir_muted") % [spec.trick_value, base + swell_of(base, 0, spec.trick_value)] if spec.trick_value > 0 else UiText.t("trick.choir_full"))


func line(e: BattleEvent, item: Callable) -> String:
	var names: Array[String] = []
	for uid in e.payload.get("wet", []):
		names.append(String(item.call(int(uid))))
	var text := UiText.t("trick.choir_flood") % e.get_int(&"nth")
	return text + (UiText.t("trick.tide_wet") % UiText.t("strip.list_sep").join(PackedStringArray(names)) if not names.is_empty() else "")
