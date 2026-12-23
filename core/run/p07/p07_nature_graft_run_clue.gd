## P07-L1-11：自然接枝的线索（[P07NatureGraftRun]）。奉自然、还没接受接枝的一场里，自然规则之后多一条只看不改的规则：
## 这一场第一次治疗或回复实际回上的生命按自然规则自己的整点计数给出至少两层新生时（[method P07NatureGraft.gained_of]，
## 和二线 L2-05 判首笔的同一个算法），写一条战记（effect = [constant P07NatureGraftRunText.CLUE_KEY]）：
## 来源（治疗 / 回复）、额定（实回 + 这一下溢出满血的部分）、实回、本笔新生、接枝会让出的层数（N/2 向下取整）。一场只写一次。
## 满血（没有实回）、只得一层、加生命上限、轮回给的新生、旧存量都不算：只认这一下治疗 / 回复事件。
## 不改治疗、不改新生、不动随机数。
class_name P07NatureGraftRunClue
extends CombatEffect

const OVER := "clue_over"
const DONE := "clue_done"


## 一条线索规则（放在自然规则之后）
static func rule_for() -> AbilityRule:
	var fx := P07NatureGraftRunClue.new()
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.RESOURCE_CHANGED] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


## 把线索规则放到 [param rules] 里自然规则的正后面。没有自然规则 = 不放，返回 false
static func attach(rules: Array[AbilityRule]) -> bool:
	var at := P07NatureGraft.nature_index(rules)
	if at < 0:
		return false
	rules.insert(at + 1, rule_for())
	return true


## [param rule] 里的线索规则（不是 = null）
static func of(rule: AbilityRule) -> P07NatureGraftRunClue:
	if rule != null:
		for fx in rule.effects:
			if fx is P07NatureGraftRunClue:
				return fx as P07NatureGraftRunClue
	return null


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	var me := ctx.owner
	if e == null or me == null:
		return
	var st := ctx.state()
	if bool(st.get(DONE, false)):
		return
	if e.name == BattleEvent.BATTLE_START:
		if P07NatureGraft.nature_of(me).is_empty():
			st[DONE] = true
			return
		st[OVER] = _over(me)
		return
	if e.side != me.side or String(e.payload.get("key", "")) != String(BattleStats.RES_HP):
		return
	var over := _over(me)
	var spill := over - int(st.get(OVER, over))
	st[OVER] = over
	if me.dead or not P07NatureGraft.is_heal(e, me.side):
		return
	var nature := P07NatureGraft.nature_of(me)
	if nature.is_empty():
		return
	var delta := e.get_int(&"delta")
	var pts := int((nature["rt"] as RuleRuntime).state.get("r_pts", 0))
	var n := P07NatureGraft.gained_of(pts - delta, delta)     # 自然规则已经把这一下记进了整点：倒回去算这一下给了几层
	if n < P07NatureGraft.MIN_GAIN:
		return
	var parts := P07NatureGraft.split(n)
	st[DONE] = true
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": P07NatureGraftRunText.CLUE_KEY, "reason": String(e.payload.get("reason", "")),
		"rated": delta + maxi(0, spill), "actual": delta, "n": n, "keep": int(parts["keep"]), "move": int(parts["move"]),
		"guard": (nature["effect"] as NatureCycle).guard_every > 0.0})


static func _over(me: CombatantRuntime) -> int:
	return int(me.resources.overflow.get(BattleStats.RES_HP, 0))


func describe() -> String:
	return ""
