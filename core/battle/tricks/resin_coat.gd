## 割胶人（MAP06-C）：每 [constant EVERY] 往身上刷一层【树胶】（`data/buffs/resin`，每层【格挡】+1），不设上限。
## 挨到一下 [constant KNOCK] 点以上的直接伤害（按格挡前算），树胶当场全部震掉，这一下也不吃树胶的格挡
class_name ResinCoat
extends FoeTrick

const EVERY := 4 * StatMath.ONE
const KNOCK := 30 * StatMath.ONE
const BUFF := &"resin"

var _next := EVERY


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	if owner.dead:
		return
	var added := owner.apply_buff(load(ContentPaths.asset_file("buffs", String(BUFF))) as BuffDef, 1, ctx.now)
	if added > 0:
		ctx.emit(BattleEvent.STATUS_STACKED, owner.side, {"buff": String(BUFF), "delta": added, "stacks": owner.stacks_of(BUFF)})


func struck(ctx: BattleContext, packet: DamagePacket, amount: int) -> int:
	var layers := packet.victim.stacks_of(BUFF)
	if amount < KNOCK or layers <= 0:
		return amount
	var gone := packet.victim.remove_buff_stacks(BUFF, layers)
	ctx.emit(BattleEvent.STATUS_UNSTACKED, side, {"buff": String(BUFF), "delta": -gone, "stacks": packet.victim.stacks_of(BUFF), "reason": "knocked"})
	note(ctx, side, {"layers": gone})
	return amount


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.resin") % [StatMath.to_int(EVERY), StatMath.to_int(KNOCK)]


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.resin_off") % e.get_int(&"layers")
