## 蜕皮的（FOE-NEW-01）：开战带一层皮，头 [constant LAYERS] 次武器命中各挡掉一半（格挡之前算）；皮掉光以后【急速】+[constant FASTER]%。
## 还剩几下写在头上的「旧皮」上
class_name SkinShed
extends FoeTrick

const LAYERS := 5
const HALF := 50
const FASTER := 30
const MARK := &"foe_skin"

static var _mark: BuffDef = null
var left := LAYERS
var _due := 0


func due() -> int:
	return _due


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_due = -1
	if owner.dead or left <= 0:
		return
	var added := owner.apply_buff(mark_def(), left, ctx.now)
	ctx.emit(BattleEvent.STATUS_STACKED, owner.side, {"buff": String(MARK), "delta": added, "stacks": owner.stacks_of(MARK)})


func struck(ctx: BattleContext, packet: DamagePacket, amount: int) -> int:
	if left <= 0 or packet.source_uid == 0:
		return amount
	left -= 1
	if packet.victim.stacks_of(MARK) > 0:
		packet.victim.decay_buff(ctx, packet.victim.find_buff(MARK), left)
	if left == 0:
		note(ctx, side, {})
	@warning_ignore("integer_division")
	return amount - amount * HALF / 100


func period(_rc: RuleContext, base: int) -> int:
	@warning_ignore("integer_division")
	return base if left > 0 else base * 100 / (100 + FASTER)


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.skin_mark", "trick.skin_mark_note")
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.skin") % [LAYERS, HALF, FASTER]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.skin_off") % FASTER
