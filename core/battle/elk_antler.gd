## MAP05-D：白角鹿王的角会卡住 —— 顶角这一下打完，对手身上还剩【护甲】，鹿王接下来 1.5 秒什么都做不了
## （它的冷却全部往后推 1.5 秒），整场最多卡 4 次。只挂在本场真有这条规则的一方（[member CombatantSpec.elk_antler] = 顶角的编号）
class_name ElkAntler
extends RefCounted

const EFFECT := &"elk_antler"
const STUCK := 3 * StatMath.ONE >> 1
const MAX_STUCK := 4

var antler_uid := -1
var stuck := 0


static func attach(uid: int) -> ElkAntler:
	var e := ElkAntler.new()
	e.antler_uid = uid
	return e


## 顶角出完手（[param fired_uid] 是刚出手的那件）后调一次
func after_fire(ctx: BattleContext, owner: CombatantRuntime, fired_uid: int) -> void:
	if fired_uid != antler_uid or stuck >= MAX_STUCK or owner.dead:
		return
	var foe := ctx.opponent_of(owner)
	if foe == null or foe.dead:
		return
	var key := BattleStats.resource_of_max(BattleStats.MAX_ARMOR)
	var left := foe.resources.current(key)
	if left <= 0:
		return
	stuck += 1
	for candidate: RuleRuntime in owner.rules:
		if candidate.rule == null or not candidate.rule.cadence is CooldownCadence:
			continue
		var ready := ctx.schedule.advance_time(candidate, -STUCK, ctx.now)
		if ready >= 0:
			candidate.state[CooldownCadence.READY_AT] = ready
	ctx.emit(BattleEvent.EFFECT_RESOLVED, owner.side, {"effect": String(EFFECT), "count": stuck, "armor_left": left, "until": ctx.now + STUCK})


static func message(e: BattleEvent) -> String:
	return UiText.pick({"zh": "角卡在你的护甲里（还剩 %s 护甲），1.5 秒动不了（第 %d 次，最多 4 次）", "en": "Antlers stuck in your armor (%s armor left): can't act for 1.5s (%d of 4)"}) % [StatMath.to_float(e.get_int(&"armor_left")), e.get_int(&"count")]
