## 堵门的：前 [constant HOLD] 顶着门板，受到的伤害减半；门板掉了以后，受到的伤害多 [constant BARE] %。真实伤害照旧不受影响
class_name DoorGuard
extends FoeTrick

const HOLD := 6 * StatMath.ONE
const CUT := 50
const BARE := 25
const DOOR := &"foe_door"
const OPEN := &"foe_door_open"

static var _defs := {}
var _phase := 0


func due() -> int:
	return 0 if _phase == 0 else (HOLD if _phase == 1 else -1)


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_phase += 1
	if _phase == 1:
		show_mark(ctx, owner, def_of(DOOR))
		return
	hide_mark(ctx, owner, DOOR)
	show_mark(ctx, owner, def_of(OPEN))
	note(ctx, side, {"bare": BARE})


func suffer(ctx: BattleContext, amount: int) -> int:
	return StatMath.mul(amount, StatMath.ONE + StatMath.from_percent(BARE if ctx.now >= HOLD else -CUT))


static func def_of(which: StringName) -> BuffDef:
	if not _defs.has(which):
		var d := make_mark(which, "trick.door_mark" if which == DOOR else "trick.door_open_mark", "trick.door_mark_note" if which == DOOR else "trick.door_open_note")
		d.stackable = false
		d.is_debuff = which == OPEN
		d.description = d.description % (CUT if which == DOOR else BARE)
		d.descriptions = {"en": String(d.descriptions["en"]) % (CUT if which == DOOR else BARE)}
		_defs[which] = d
	return _defs[which]


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.door") % [StatMath.to_int(HOLD), CUT, BARE]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.door_fell") % BARE
