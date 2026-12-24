## 一对铜偶（ELITE-05）：两个各一半生命、各拿一把武器。你的武器一下打左边、一下打右边，打过头的不算到另一个身上；
## 别的伤害算在刚挨打的那个身上。两个都站着、生命差超过一个的 [constant GAP]% 时，少的那个每秒补 [constant MEND]。
## 倒下的不再起来，它那把武器也停了。各剩多少写在头上的「左偶」「右偶」上
class_name TwinDolls
extends FoeTrick

const GAP := 30
const MEND := 8 * StatMath.ONE
const MARKS: Array[StringName] = [&"foe_doll_left", &"foe_doll_right"]
const FOREVER := 100000 * StatMath.ONE

static var _marks: Array[BuffDef] = []
var hp: Array[int] = [0, 0]
var half := 0
var _aim := 1
var _next := 0
var _arms: Array[int] = []


func setup(spec: CombatantSpec) -> void:
	@warning_ignore("integer_division")
	half = spec.max_hp / 2
	hp = [half, spec.max_hp - half]
	for it in spec.items:
		if it.tags.has(&"weapon"):
			_arms.append(it.source_uid)


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	if _next > 0 and gap_open():
		owner.heal(ctx, MEND)
	_next += StatMath.ONE
	_sync(ctx, owner)


## 两个都站着，而且差得太多
func gap_open() -> bool:
	return hp[0] > 0 and hp[1] > 0 and absi(hp[0] - hp[1]) * 100 > half * GAP


func struck(_ctx: BattleContext, _packet: DamagePacket, amount: int) -> int:
	if hp[1 - _aim] > 0:
		_aim = 1 - _aim
	return amount


func suffer(_ctx: BattleContext, amount: int) -> int:
	return mini(amount, hp[_aim]) if hp[1 - _aim] > 0 else amount


func hurt(ctx: BattleContext, owner: CombatantRuntime, _amount: int) -> void:
	_sync(ctx, owner)


## 两个的生命合起来总等于他的生命：少了从正挨打的那个身上扣，多了给少的那个
func _sync(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var diff := owner.resources.current(BattleStats.RES_HP) - hp[0] - hp[1]
	if diff < 0:
		var there := mini(-diff, hp[_aim])
		hp[_aim] -= there
		hp[1 - _aim] = maxi(0, hp[1 - _aim] + diff + there)
	elif diff > 0:
		var low := 0 if hp[0] <= hp[1] else 1
		if hp[low] <= 0:
			low = 1 - low
		hp[low] += diff
	for i in 2:
		_paint(ctx, owner, i)


func _paint(ctx: BattleContext, owner: CombatantRuntime, i: int) -> void:
	var def := mark_defs()[i]
	var now := ceili(StatMath.to_float(hp[i]))
	var had := owner.stacks_of(def.id)
	if now > had:
		var added := owner.apply_buff(def, now - had, ctx.now)
		ctx.emit(BattleEvent.STATUS_STACKED, side, {"buff": String(def.id), "delta": added, "stacks": owner.stacks_of(def.id)})
	elif now < had:
		owner.decay_buff(ctx, owner.find_buff(def.id), now)
	if had > 0 and now == 0 and hp[1 - i] > 0:
		note(ctx, side, {"doll": i})
		if i < _arms.size():
			ItemHold.stop(ctx, owner, _arms[i], FOREVER)


static func mark_defs() -> Array[BuffDef]:
	if _marks.is_empty():
		for key: String in ["trick.doll_left", "trick.doll_right"]:
			_marks.append(make_mark(MARKS[_marks.size()], key, "trick.doll_note"))
	return _marks


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.dolls") % [GAP, StatMath.to_int(MEND)]


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.doll_down") % UiText.t("trick.doll_left" if e.get_int(&"doll") == 0 else "trick.doll_right")
