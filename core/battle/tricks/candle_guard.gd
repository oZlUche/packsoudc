## 秉烛的（ELITE-05）：身边 [constant CANDLES] 支蜡烛，亮一支少受 [constant CUT]%。你的一下暴击，或者单下够 [constant HEAVY]，就吹灭一支
## （这一下本身还按吹灭前算）。全灭了他停 [constant STUN]，不再点回来。还剩几支写在头上的「蜡烛」上
class_name CandleGuard
extends FoeTrick

const CANDLES := 3
const CUT := 20
const HEAVY := 40 * StatMath.ONE
const STUN := 2 * StatMath.ONE
const MARK := &"foe_candle"

static var _mark: BuffDef = null
var lit := CANDLES
## 这一下打来的时候还亮着几支；只管同一刻的这一下
var _before := CANDLES
var _when := -1
var _start := 0
var _items: Array[int] = []


func setup(spec: CombatantSpec) -> void:
	for it in spec.items:
		_items.append(it.source_uid)


func due() -> int:
	return _start


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_start = -1
	for i in CANDLES:
		show_mark(ctx, owner, mark_def())


func struck(ctx: BattleContext, packet: DamagePacket, amount: int) -> int:
	_before = lit
	_when = ctx.now
	if lit > 0 and (packet.crit or amount >= HEAVY):
		_blow(ctx, ctx.sides[side])
	return amount


func suffer(ctx: BattleContext, amount: int) -> int:
	var shade := _before if _when == ctx.now else lit
	_when = -1
	return StatMath.mul(amount, StatMath.from_percent(100 - CUT * shade))


func _blow(ctx: BattleContext, owner: CombatantRuntime) -> void:
	lit -= 1
	owner.decay_buff(ctx, owner.find_buff(MARK), lit)
	note(ctx, side, {"left": lit})
	if lit == 0:
		for uid in _items:
			ItemHold.stop(ctx, owner, uid, STUN)


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.candle_mark", "trick.candle_mark_note")
		_mark.description = _mark.description % CUT
		_mark.descriptions = {"en": UiText.TEXT["trick.candle_mark_note"]["en"] % CUT}
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.candle") % [CANDLES, CUT, StatMath.to_int(HEAVY), StatMath.to_int(STUN)]


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.candle_out") % e.get_int(&"left") if e.get_int(&"left") > 0 else UiText.t("trick.candle_dark") % StatMath.to_int(STUN)
