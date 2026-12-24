## 精英的来头在一场战斗里的那一半（ELITE-MOD-01，设计稿 docs/plans/2026-12-24-prefixed-elites.md）：
## 不肯倒的撑住一次、冒烟的隔一会儿给对手点火。另外四种只改开战时的数，在 [EliteOrigin] 里。
class_name EliteOriginBattle
extends RoleBattle

const EFFECT := &"elite_origin"
const STUBBORN := &"stubborn"
const SMOLDERING := &"smoldering"
## 不肯倒的：撑几秒
const HOLD_SEC := 3
## 冒烟的：隔几秒给几层【灼伤】；受到冰属性伤害后停几秒
const SMOKE_SEC := 4
const SMOKE_STACKS := 2
const DOUSE_SEC := 6
const SCORCH := &"scorch"
const HOLD_MARK := &"foe_origin_hold"
const DOUSE_MARK := &"foe_origin_douse"

var id: StringName = &""
## 撑住已经用掉了；撑到什么时候（-1 = 没在撑）
var _spent := false
var _until := -1
## 下一次点火的时刻
var _smoke_at := SMOKE_SEC * StatMath.ONE

static var _marks := {}


static func make(p_id: StringName) -> EliteOriginBattle:
	var b := EliteOriginBattle.new()
	b.id = p_id
	return b


func fresh() -> RoleBattle:
	return make(id)


#region 不肯倒的
## 第一次生命归零：留 1 点生命，之后 [constant HOLD_SEC] 秒里再归零也一样。生命上限被压成 0 的那种救不回来
func saves(ctx: BattleContext, me: CombatantRuntime) -> bool:
	if id != STUBBORN or ctx == null or (_spent and ctx.now >= _until):
		return false
	if me.resources.change(BattleStats.RES_HP, StatMath.ONE, BattleEvent.REASON_REGEN) <= 0:
		return false
	if not _spent:
		_spent = true
		_until = ctx.now + HOLD_SEC * StatMath.ONE
		FoeTrick.show_mark(ctx, me, _mark(HOLD_MARK))
		ctx.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": String(EFFECT), "origin": String(id), "seconds": HOLD_SEC})
	return true
#endregion


func hurt(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket, _hp_before: int, _to_hp: int) -> void:
	# 冒烟的：冰属性伤害把火压住（被护甲挡掉的也算）
	if id != SMOLDERING or packet.type != DamageTypes.ICE or packet.final <= 0:
		return
	_smoke_at = ctx.now + DOUSE_SEC * StatMath.ONE
	if me.stacks_of(DOUSE_MARK) > 0:
		FoeTrick.hide_mark(ctx, me, DOUSE_MARK)
	else:
		ctx.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": String(EFFECT), "origin": String(id), "seconds": DOUSE_SEC})
	FoeTrick.show_mark(ctx, me, _mark(DOUSE_MARK))


#region 冒烟的
func next_due(_ctx: BattleContext, me: CombatantRuntime) -> int:
	return _smoke_at if id == SMOLDERING and me.is_alive() else -1


func resolve_due(ctx: BattleContext, me: CombatantRuntime) -> void:
	if id != SMOLDERING or ctx.now < _smoke_at:
		return
	_smoke_at = ctx.now + SMOKE_SEC * StatMath.ONE
	var foe := ctx.opponent_of(me)
	if foe != null and foe.is_alive():
		ApplyStatus.give(RuleContext.create(ctx, me, RuleRuntime.create(null, 0, null, me.side)), foe, ContentLibrary.buffs().get(SCORCH), SMOKE_STACKS)
#endregion


static func _mark(p_id: StringName) -> BuffDef:
	if not _marks.has(p_id):
		var hold := p_id == HOLD_MARK
		var d := FoeTrick.make_mark(p_id, "origin.hold_mark" if hold else "origin.douse_mark", "origin.hold_note" if hold else "origin.douse_note")
		d.duration_sec = HOLD_SEC if hold else DOUSE_SEC
		_marks[p_id] = d
	return _marks[p_id]


## 战记那一行
static func message(e: BattleEvent) -> String:
	return UiText.t("origin.log_hold" if e.get_name(&"origin") == STUBBORN else "origin.log_douse") % e.get_int(&"seconds")
