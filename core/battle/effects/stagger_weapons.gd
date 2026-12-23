## TRINKET-01（裂铃）：对手的每一把武器停 [member seconds] 秒 —— 已经排好的下一次出手整个往后推（同落雷的「停一下」，[method ScheduleHeap.delay_item]）
class_name StaggerWeapons
extends CombatEffect

## 战记与画面认的名字；`targets` 是被停的那几把
const EFFECT := "stagger_weapons"

@export var seconds: float = 1.5


func apply(ctx: RuleContext) -> void:
	var foe := ctx.opponent()
	if foe == null or foe.dead or seconds <= 0.0:
		return
	var hold := StatMath.from_float(seconds)
	var held: Array[int] = []
	for uid: int in foe.item_base:
		if SkillMomentum.is_weapon(foe, uid):
			held.append(uid)
			ctx.battle.schedule.delay_item(foe.side, uid, hold)
	if not held.is_empty():
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side,
			{"effect": EFFECT, "uid": ctx.source_uid(), "target_side": foe.side, "targets": held, "amount": hold})


func describe() -> String:
	return UiText.t("fx.stagger_weapons") % TextTemplate.num(seconds)


## 151：估值 —— 停多久就少挨多久的打
func estimated_value(ctx: PowerContext) -> float:
	return seconds * ctx.hits_taken() * ctx.incoming_hit()
