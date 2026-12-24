## 偷渡客（ELITE-04）：每 [constant EVERY] 钻回箱子里躲 [constant HIDE]。躲着时直接伤害（真实的也算）打不中他，持续伤害照算；
## 他自己的武器也停着（[ItemHold]）。还要躲多久写在头上的「躲着」上
class_name CrateHide
extends FoeTrick

const EVERY := 5 * StatMath.ONE
@warning_ignore("integer_division")
const HIDE := 3 * StatMath.ONE / 2
const MARK := &"foe_hidden"

static var _mark: BuffDef = null
var _next := EVERY
var _until := 0
var _arms: Array[int] = []


func setup(spec: CombatantSpec) -> void:
	for it in spec.items:
		if it.tags.has(&"weapon"):
			_arms.append(it.source_uid)


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	_until = ctx.now + HIDE
	for uid in _arms:
		ItemHold.stop(ctx, owner, uid, HIDE)
	show_mark(ctx, owner, mark_def())
	note(ctx, side, {})


func dodges(ctx: BattleContext, packet: DamagePacket) -> bool:
	return packet.is_attack() and ctx.now < _until


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.hide_mark", "trick.hide_mark_note")
		_mark.duration_sec = StatMath.to_float(HIDE)
		_mark.stackable = false
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.hide") % [StatMath.to_int(EVERY), StatMath.to_float(HIDE)]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.hide_in") % StatMath.to_float(HIDE)
