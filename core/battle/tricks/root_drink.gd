## 会走的树桩（MAP06-C）：开战时，你背包里每有一格根须，它得 [constant PER] 点【护甲】。
## [member value] = 根须格数，一局那边数好（[FoePrepare] 问局内挂钩 `root_cells`）；没有根须规则的图里是 0
class_name RootDrink
extends FoeTrick

const PER := 6

var _done := false


func due() -> int:
	return -1 if _done or value <= 0 else 0


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_done = true
	var gain := PER * value * StatMath.ONE
	owner.add_max(BattleStats.RES_ARMOR, gain)
	note(ctx, side, {"cells": value, "amount": gain})


func describe(spec: CombatantSpec) -> String:
	return UiText.t("trick.roots") % [PER, spec.trick_value, PER * spec.trick_value]


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.roots_hit") % [e.get_int(&"cells"), StatMath.to_int(e.get_int(&"amount"))]
