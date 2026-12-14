## P04-4（Q66/67，只在测试配置里用）：这件自主出手后，调用编译器给它配的那一件（[member CompiledItem.calls]，左边紧挨着的件）一次。
## 被调用的那件停掉自主，忽略自己的冷却，耐力、次数、充能和必要条件照查，全过才原子扣一次；拒绝不扣它、也不退这件。
## 连带、附魔、额外、调用来的出手不驱动（[method RuleEngine.call_linked]）。完整机关匣留 P08
class_name CallItem
extends CombatEffect


func apply(ctx: RuleContext) -> void:
	RuleEngine.call_linked(ctx)


func describe() -> String:
	return UiText.t("fx.call_item")
