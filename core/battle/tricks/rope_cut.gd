## 割绳人：第 [constant AT] 割断背绳，占到你最下面那一行的道具停用 [constant HOLD]，只割一次。
## 哪几件由一局那边开战前定好（[member uids]，[FoePrepare]）；停住走 [ItemHold]：不出手，冷却顺延，盾、护甲和给邻居的加成照旧
class_name RopeCut
extends FoeTrick

const AT := 3 * StatMath.ONE
const HOLD := 5 * StatMath.ONE

var _done := false


func due() -> int:
	return -1 if _done else AT


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_done = true
	var victim := ctx.opponent_of(owner)
	for uid in uids:
		ItemHold.stop(ctx, victim, uid, HOLD)
	note(ctx, victim.side, {"stopped": uids.duplicate(), "hold": HOLD})


func describe(spec: CombatantSpec) -> String:
	var sec := [StatMath.to_int(AT), StatMath.to_int(HOLD)]
	var now := UiText.t("trick.rope_now") % UiText.t("strip.list_sep").join(PackedStringArray(spec.trick_names)) if not spec.trick_names.is_empty() else UiText.t("trick.rope_none")
	return UiText.t("trick.rope") % sec + now


func line(e: BattleEvent, item: Callable) -> String:
	var names: Array[String] = []
	for uid in e.payload.get("stopped", []):
		names.append(String(item.call(int(uid))))
	if names.is_empty():
		return UiText.t("trick.rope_miss")
	return UiText.t("trick.rope_hit") % [UiText.t("strip.list_sep").join(PackedStringArray(names)), StatMath.to_int(HOLD)]
