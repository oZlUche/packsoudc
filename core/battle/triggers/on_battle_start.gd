## 开战瞬间命中一次。
class_name OnBattleStart
extends Trigger

## GEAR-02：排在己方别的开战规则后面 —— 要改的是「开战时已经挂上的」（雪绒背心减寒意给的【寒冷】），不能抢在它前头
@export var last: bool = false


func subscribed_events() -> Array[StringName]:
	return [BattleEvent.BATTLE_START] as Array[StringName]

func matches(_ctx: RuleContext, _event: BattleEvent) -> bool:
	return true


func describe() -> String:
	return UiText.t("trig.battle_start")


## 151：一场一次
func estimated_rate(ctx: PowerContext, _cadence_hz: float) -> float:
	return 1.0 / maxf(1.0, ctx.weights.horizon_sec)
