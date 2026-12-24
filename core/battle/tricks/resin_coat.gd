## 割胶人（MAP06-C）：每 [constant EVERY] 往身上刷一层【树胶】（`data/buffs/resin`，每层【格挡】+1），不设上限。
## 挨到一下 [constant KNOCK] 点以上的直接伤害（按格挡前算），树胶当场全部震掉；
## 累计挨满 [constant HITS] 下武器攻击也全部震掉，重新数。震掉树胶的那一下不吃树胶的格挡
class_name ResinCoat
extends FoeTrick

const EVERY := 2 * StatMath.ONE
const KNOCK := 20 * StatMath.ONE
const HITS := 40
const BUFF := &"resin"
const MARK := &"foe_resin_left"

static var _mark: BuffDef = null
var _next := EVERY
var _hits := 0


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
	if packet.source_uid != 0:
		_hits += 1
	if _hits < HITS and (amount < KNOCK or layers <= 0):     # 身上没有树胶时，重的一下没东西可震，次数接着数
		if packet.source_uid != 0:
			_show_left(ctx, packet.victim)
		return amount
	_hits = 0
	hide_mark(ctx, packet.victim, MARK)
	if layers <= 0:
		return amount
	var gone := packet.victim.remove_buff_stacks(BUFF, layers)
	ctx.emit(BattleEvent.STATUS_UNSTACKED, side, {"buff": String(BUFF), "delta": -gone, "stacks": packet.victim.stacks_of(BUFF), "reason": "knocked"})
	note(ctx, side, {"layers": gone})
	return amount


## 头上的「震胶还差」：第一下给满，之后每下少一
func _show_left(ctx: BattleContext, owner: CombatantRuntime) -> void:
	if owner.stacks_of(MARK) > 0:
		owner.decay_buff(ctx, owner.find_buff(MARK), HITS - _hits)
		return
	var added := owner.apply_buff(mark_def(), HITS - _hits, ctx.now)
	ctx.emit(BattleEvent.STATUS_STACKED, owner.side, {"buff": String(MARK), "delta": added, "stacks": owner.stacks_of(MARK)})


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.resin_mark", "trick.resin_mark_note")
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.resin") % [StatMath.to_int(EVERY), StatMath.to_int(KNOCK), HITS]


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.resin_off") % e.get_int(&"layers")
