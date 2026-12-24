## 后果（NIGHT-EVENT-01）：摆开接雨的那块地（[RainBuckets]）。没摆够、收起来都不算用掉这个点，站着、回来都能再摆
class_name OpenBuckets
extends EventOutcome


func apply(ctx: EventContext) -> void:
	ctx.open_buckets = true


func describe() -> String:
	return "摆桶接雨"
