## 后果（453 A，作者 2026-12-05）：休息点【削箭】—— 包里（棋盘上）每一捆没满的箭各补回满捆的 [member min_percent]%～[member max_percent]%
## （每捆各掷一次，向上取整，至少 1 支，不超过满捆）。休息点的「削箭」这一份用掉（[code]used_fletch[/code]，和休息、神坛各算各的）
class_name RefillAmmo
extends EventOutcome

@export var min_percent: int = 25
@export var max_percent: int = 50


func apply(ctx: EventContext) -> void:
	if ctx.node != null:
		ctx.node.content["used_fletch"] = true
	if ctx.board == null:
		return
	var rng := ctx.rng if ctx.rng != null else RandomNumberGenerator.new()
	var any := false
	for raw in ctx.board.items():
		var inst := raw as ItemInstance
		var short := Fletching.short_of(inst)
		if short <= 0:
			continue
		var full := inst.def.wear.max_charges
		var add := clampi(ceili(full * rng.randf_range(mini(min_percent, max_percent), maxi(min_percent, max_percent)) / 100.0), 1, short)
		inst.state[WearProfile.CHARGES_KEY] = inst.charges() + add
		if inst.charges() >= full:
			inst.state.erase(WearProfile.CHARGES_KEY)
		ctx.log.append(UiText.t("outcome.fletched") % [Names.of(inst.def), add])
		any = true
	if any:
		ctx.board.touch()


func describe() -> String:
	return UiText.t("outcome.fletch") % [min_percent, max_percent]
