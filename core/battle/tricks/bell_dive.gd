## 挂铃铛的海豹（FOE-NEW-01）：生命头一次低于一半时翻身入水 [constant UNDER]，直接伤害（真实的也算）打不中它，持续伤害照掉；
## 它自己的武器也停着（[ItemHold]）。出来时回复最大生命的 [constant BACK]%。一场只有一次
class_name BellDive
extends FoeTrick

const UNDER := 3 * StatMath.ONE
const BACK := 10
const MARK := &"foe_dive"

static var _mark: BuffDef = null
var _dived := false
var _until := 0
var _due := -1
var _arms: Array[int] = []


func setup(spec: CombatantSpec) -> void:
	for it in spec.items:
		if not it.rules.is_empty():
			_arms.append(it.source_uid)


func due() -> int:
	return _due


func hurt(ctx: BattleContext, owner: CombatantRuntime, _amount: int) -> void:
	var left := owner.resources.current(BattleStats.RES_HP)
	if _dived or left <= 0 or left * 2 >= owner.resources.maximum(BattleStats.RES_HP):
		return
	_dived = true
	_until = ctx.now + UNDER
	_due = ctx.now


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	if owner.dead:
		_due = -1
		return
	if ctx.now < _until:
		_due = _until
		for uid in _arms:
			ItemHold.stop(ctx, owner, uid, _until - ctx.now)
		show_mark(ctx, owner, mark_def())
		note(ctx, side, {})
		return
	_due = -1
	@warning_ignore("integer_division")
	var got := owner.heal(ctx, owner.resources.maximum(BattleStats.RES_HP) * BACK / 100)
	note(ctx, side, {"amount": got})


func dodges(ctx: BattleContext, packet: DamagePacket) -> bool:
	return packet.is_attack() and ctx.now < _until


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.dive_mark", "trick.dive_mark_note")
		_mark.duration_sec = StatMath.to_float(UNDER)
		_mark.stackable = false
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.dive") % [StatMath.to_int(UNDER), BACK]


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.dive_up") % StatMath.to_int(e.get_int(&"amount")) if e.payload.has("amount") else UiText.t("trick.dive_in") % StatMath.to_int(UNDER)
