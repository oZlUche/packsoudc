## 后果（TRACE-01）：把带着的材料交给这张图坏掉的那处。齐了接着弹修好的那一则，没齐这个点留着，回来接着交
class_name MendPlace
extends EventOutcome


func apply(ctx: EventContext) -> void:
	if MendedPlaces.hand_in(ctx):
		ctx.next_event = MendedPlaces.place_of(ctx.chapter)["fixed"]
	else:
		ctx.revisit = true
		ctx.log.append(MendedPlaces.short_text(ctx))


func blocked_reason(ctx: EventContext) -> String:
	return "" if MendedPlaces.offer(ctx).any(func(rows: Array) -> bool: return not rows.is_empty()) else UiText.t("mend.none")


func describe() -> String:
	return "交材料修东西"
