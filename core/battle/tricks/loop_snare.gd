## 下套子的（HUNTER-03）：你伤害最高的那把武器被套住，每出手一次，它的冷却多 [constant EACH]，最多多 [constant CAP]。
## 套哪把开战前由一局那边定好（[member uids]，[FoePrepare]），整场不换
class_name LoopSnare
extends FoeTrick

@warning_ignore("integer_division")
const EACH := StatMath.ONE * 3 / 10
@warning_ignore("integer_division")
const CAP := StatMath.ONE * 3 / 2

var extra := 0
## 正在走的这一轮冷却已经算进去多少
var _counted := 0


func item_fired(ctx: BattleContext, fired_side: int, uid: int, _weapon: bool) -> void:
	if fired_side == side or extra >= CAP or not uids.has(uid):
		return
	extra = mini(CAP, extra + EACH)
	note(ctx, fired_side, {"snared": uid, "extra": extra})


func hinder(rc: RuleContext, base: int) -> int:
	if not uids.has(rc.source_uid()):
		return base
	_counted = extra
	return base + extra


func foe_fired(rc: RuleContext) -> void:
	var st := rc.state()
	if extra == _counted or rc.runtime.buff != null or not uids.has(rc.source_uid()) or not st.has(CooldownCadence.READY_AT):
		return
	st[CooldownCadence.READY_AT] = int(st[CooldownCadence.READY_AT]) + extra - _counted
	_counted = extra


func describe(spec: CombatantSpec) -> String:
	var now := UiText.t("trick.loop_none")
	if not spec.trick_names.is_empty():
		now = UiText.t("trick.loop_now") % spec.trick_names[0]
	return UiText.t("trick.loop") % [_sec(EACH), _sec(CAP)] + now


func line(e: BattleEvent, item: Callable) -> String:
	return UiText.t("trick.loop_hit") % [String(item.call(e.get_int(&"snared"))), _sec(e.get_int(&"extra"))]


static func _sec(v: int) -> String:
	return str(snappedf(StatMath.to_float(v), 0.1)).trim_suffix(".0")
