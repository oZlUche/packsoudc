## 上弦匠：扳手越打越快 —— 冷却从 [constant START] 起，每打中一次减 [constant CUT]，最低 [constant FLOOR]。
## 被减速（【减速】多于【加速】，或出手时身上有【寒冷】），或停手一次（耐力不够、道具被停住），就从头开始
class_name SpringWind
extends FoeTrick

const WEAPON := &"spring_wrench"
const START := 3 * StatMath.ONE
@warning_ignore("integer_division")
const CUT := StatMath.ONE * 3 / 10
@warning_ignore("integer_division")
const FLOOR := StatMath.ONE * 12 / 10

var hits := 0
var _hit_now := false


func setup(spec: CombatantSpec) -> void:
	uids.clear()
	for it in spec.items:
		if it.def_id == WEAPON:
			uids.append(it.source_uid)


func period(rc: RuleContext, base: int) -> int:
	return maxi(FLOOR, START - CUT * hits) if uids.has(rc.source_uid()) else base


func landed(_ctx: BattleContext, packet: DamagePacket) -> void:
	if uids.has(packet.source_uid):
		_hit_now = true


func after_fire(rc: RuleContext, fired: bool) -> void:
	if rc.runtime.buff != null or not uids.has(rc.source_uid()):
		return
	var st := rc.state()
	var cadence := rc.runtime.rule.cadence as CooldownCadence
	if cadence == null:
		return
	var now := rc.battle.now
	var wait := int(st.get(CooldownCadence.READY_AT, now)) - now
	var chilled := wait > cadence._duration(rc)
	if not fired or chilled or rc.owner.axis_total(StatAxes.ATTACK_SPEED) < 0:
		_unwind(rc.battle)
		st[CooldownCadence.READY_AT] = now + maxi(wait, cadence._duration(rc))
	elif _hit_now:
		hits += 1
		st[CooldownCadence.READY_AT] = now + cadence._duration(rc)
	_hit_now = false


func halted(ctx: BattleContext) -> void:
	_unwind(ctx)


func _unwind(ctx: BattleContext) -> void:
	if hits > 0:
		note(ctx, side, {"hits": hits})
	hits = 0


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.spring") % [_sec(START), _sec(CUT), _sec(FLOOR), _sec(START)]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.spring_reset") % _sec(START)


static func _sec(v: int) -> String:
	return str(snappedf(StatMath.to_float(v), 0.1)).trim_suffix(".0")
