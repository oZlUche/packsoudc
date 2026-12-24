## TECH-TREE-01【保小钱】：战败时前 [member head] 金保 [member keep]%，超出的保 [member percent]%（[method RunContext.death_refund]）
class_name KeepSmall
extends RunEffect

@export var head: int = 100
@export var percent: int = 10
@export var keep: int = 80


func modify(ctx: RunContext) -> void:
	if head >= ctx.refund_head:
		ctx.refund_head = head
		ctx.refund_keep = keep
		ctx.refund_tail = maxi(ctx.refund_tail, percent)


func describe() -> String:
	return UiText.t("bonus.keep_small") % [head, keep, percent]
