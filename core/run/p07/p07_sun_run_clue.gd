## P07-L1-05：日神借明的线索（[P07SunRun]）。奉日神、还没接受借明的一场里，日神规则之后多一条只看不改的规则：
## 同一个真实白昼里一次合格的自主武器直击，加上紧随其后那个黑夜里一次合格的自主武器直击（相位认日神规则自己的状态
## [method P07SunCarry.phase_now]，哪一下算认 [method P07SunCarry.hit_why]），凑齐写一条战记（effect = [constant P07SunRun.CLUE_KEY]），
## 一场只写一次。被挡下的那一下不算（等它结算完再认）。昼夜对照含混（[method P07SunCarry.refusal]）的一场不写。
## 不改伤害、不动随机数、不碰相位。
class_name P07SunRunClue
extends CombatEffect

## 日神核心的基础昼增量（只用来认这一场能不能对照）
@export var basic: float = 15.0

const DAY := "clue_day"
const SEEN := "clue_seen"
const PENDING := "clue_pending"
const DONE := "clue_done"


## 一条线索规则（放在日神规则之后）
static func rule_for(basic_pct: float) -> AbilityRule:
	var fx := P07SunRunClue.new()
	fx.basic = basic_pct
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.BEFORE_DAMAGE, BattleEvent.DAMAGE, BattleEvent.BATTLE_END] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e == null or ctx.owner == null:
		return
	var st := ctx.state()
	if bool(st.get(DONE, false)):
		return
	match e.name:
		BattleEvent.BATTLE_START:
			var s := P07SunCarry.sun_of(ctx.owner)
			if P07SunCarry.refusal(s.get("effect", null) as SunCycle, basic) != &"":
				st[DONE] = true
				return
			st[SEEN] = {}
		BattleEvent.BEFORE_DAMAGE:
			if not st.has(SEEN):
				return
			_settle(ctx, st)
			var p := ctx.damage()
			if p == null or p.source_side != ctx.owner.side or p.converting:
				return
			var why := P07SunCarry.hit_why(ctx.battle, ctx.owner, p, st[SEEN])
			if why != &"":
				return
			var ph := P07SunCarry.phase_now(ctx.battle, ctx.owner)
			var day: Dictionary = st.get(DAY, {})
			if bool(ph["day"]) and not bool(ph["night"]):
				if day.is_empty() or int(day["phase"]) != int(ph["index"]):
					st[PENDING] = {"packet": p, "kind": "day", "phase": int(ph["index"]), "uid": p.source_uid, "t": ctx.battle.now}
			elif bool(ph["night"]) and not bool(ph["day"]) and not day.is_empty() and int(ph["index"]) == int(day["phase"]) + 1:
				st[PENDING] = {"packet": p, "kind": "night", "phase": int(ph["index"]), "uid": p.source_uid, "t": ctx.battle.now}
		BattleEvent.DAMAGE:
			if st.has(PENDING) and e.get_int(&"source_side", -1) == ctx.owner.side and e.get_int(&"uid") == int((st[PENDING] as Dictionary)["uid"]):
				_settle(ctx, st)
		BattleEvent.BATTLE_END:
			_settle(ctx, st)


## 等着的那一下结算完了：没被挡下才认（白昼的记下；黑夜的凑齐写战记）
func _settle(ctx: RuleContext, st: Dictionary) -> void:
	if not st.has(PENDING):
		return
	var pend: Dictionary = st[PENDING]
	st.erase(PENDING)
	if (pend["packet"] as DamagePacket).cancelled:
		return
	if String(pend["kind"]) == "day":
		st[DAY] = {"phase": int(pend["phase"]), "uid": int(pend["uid"]), "t": int(pend["t"])}
		return
	var day: Dictionary = st[DAY]
	st[DONE] = true
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": P07SunRun.CLUE_KEY, "day_uid": int(day["uid"]), "day_t": int(day["t"]),
		"day_phase": int(day["phase"]), "night_uid": int(pend["uid"]), "night_t": int(pend["t"]), "night_phase": int(pend["phase"])})


func describe() -> String:
	return ""
