## THROW-01：手边有东西可扔才出手（投石索的石料、扔包的那一件），没有就不扔、不耗耐力。看同一条规则里的 [ThrowOut]
class_name ThrowReady
extends Condition


func can_pay(ctx: RuleContext) -> bool:
	for e in ctx.runtime.rule.effects:
		if e is ThrowOut:
			return (e as ThrowOut).ready(ctx)
	return true


## 「没有就不扔」已经写在效果那句里
func describe() -> String:
	return ""


func estimated_factor(_ctx: PowerContext, _rate: float) -> float:
	return 1.0
