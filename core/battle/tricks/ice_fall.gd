## 冰下的人（FORD-BOSS-03）：每 [constant EVERY] 冰裂一次，它自己最靠边那一列的东西掉下去，左右轮着来，掉完为止。
## 哪几件由 [IceTwin] 开战前排好（[member uids]，每轮之间隔一个 0）。掉下去的不再出手，格挡和挂在邻居身上的效果一起没了；
## 已经给出去的数值加成不收回
class_name IceFall
extends FoeTrick

## 照来的伤害、格挡、护甲打几折（[method IceTwin.weaken]）
const PCT := 60
const EVERY := 5 * StatMath.ONE
## 比任何一场都长
const FOREVER := 100000 * StatMath.ONE

var _rounds: Array = []
var _at := 0


func setup(_spec: CombatantSpec) -> void:
	var one: Array[int] = []
	for uid in uids:
		if uid == 0:
			_rounds.append(one)
			one = []
		else:
			one.append(uid)


func due() -> int:
	return EVERY * (_at + 1) if _at < _rounds.size() else -1


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var gone: Array[int] = _rounds[_at]
	_at += 1
	for uid in gone:
		owner.fallen[uid] = true
		ctx.schedule.delay_item(owner.side, uid, FOREVER, true)
		owner.block_layers = owner.block_layers.filter(func(l: Dictionary) -> bool: return int(l["uid"]) != uid)
		owner.aegis_layers = owner.aegis_layers.filter(func(l: Dictionary) -> bool: return int(l["uid"]) != uid)
	owner.mark_dirty()
	note(ctx, side, {"stopped": gone.duplicate(), "hold": FOREVER, "fell": true})


func describe(spec: CombatantSpec) -> String:
	var now := UiText.t("trick.fall_now") % UiText.t("strip.list_sep").join(PackedStringArray(spec.trick_names)) if not spec.trick_names.is_empty() else ""
	return UiText.t("trick.fall") % [PCT, StatMath.to_int(EVERY)] + now


func line(e: BattleEvent, item: Callable) -> String:
	var names: Array[String] = []
	for uid in e.payload.get("stopped", []):
		names.append(String(item.call(int(uid))))
	return UiText.t("trick.fall_hit") % UiText.t("strip.list_sep").join(PackedStringArray(names))
