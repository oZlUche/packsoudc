## P07-L1-10：蛮神压怒的线索（[P07BruteDelayRun]）。奉蛮神、还没接受压怒的一场里，怒气规则前后各多一条只看不改的规则
## （[method rules_for]，前一条在怒气听到受伤之前记下已有的几笔，后一条在怒气处理完之后看这一下多出了哪一笔）：
## 这一场第一笔真实受伤（敌方攻击或持续伤害、实际失去生命）带来的、至少两层的怒气（恨意那种不计上限的一层不算），
## 记下来源、失去的生命、层数和散去时刻；这一笔还在时本方每次自己出手记一下（同拍先出手、后散去），
## 散去后本方第一次出手或战斗结束时写一条战记（effect = [constant P07BruteDelayRunText.CLUE_KEY]），一场只写一次。
## 怒气计时被改（怒意延绵）、散去再生（余怒）、旧的层数上限这几种一场不写（[method P07BruteDelay.refusal]）。
## 不改伤害、不改怒气、不动随机数、不发事件以外的东西。
class_name P07BruteDelayRunClue
extends CombatEffect

## 前一条 / 后一条
@export var role: int = ACT

const LOOK := 0
const ACT := 1

const SEEN := "clue_seen"
const TRACK := "clue_track"
const DONE := "clue_done"


## 两条线索规则：[前, 后]。前一条放在怒气规则正前面，后一条放在正后面
static func rules_for() -> Array[AbilityRule]:
	var look := P07BruteDelayRunClue.new()
	look.role = LOOK
	var t0 := FaithMechanicTrigger.new()
	t0.events = [BattleEvent.DAMAGE] as Array[StringName]
	var r0 := AbilityRule.new()
	r0.trigger = t0
	r0.cadence = Always.new()
	r0.effects.append(look)
	var act := P07BruteDelayRunClue.new()
	act.role = ACT
	var t1 := FaithMechanicTrigger.new()
	t1.events = [BattleEvent.BATTLE_START, BattleEvent.DAMAGE, BattleEvent.BATTLE_END] as Array[StringName]
	var r1 := AbilityRule.new()
	r1.trigger = t1
	r1.cadence = Always.new()
	r1.effects.append(act)
	return [r0, r1] as Array[AbilityRule]


## 把两条线索规则放到 [param rules] 里怒气规则的前后。没有怒气规则 = 不放，返回 false
static func attach(rules: Array[AbilityRule]) -> bool:
	var at := P07BruteDelay.rage_index(rules)
	if at < 0:
		return false
	var pair := rules_for()
	rules.insert(at + 1, pair[1])
	rules.insert(at, pair[0])
	return true


## [param rule] 里的线索规则（不是 = null）
static func of(rule: AbilityRule) -> P07BruteDelayRunClue:
	if rule != null:
		for fx in rule.effects:
			if fx is P07BruteDelayRunClue:
				return fx as P07BruteDelayRunClue
	return null


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e == null or ctx.owner == null:
		return
	var me := ctx.owner
	if role == LOOK:
		if e.name == BattleEvent.DAMAGE and e.side == me.side:
			var rage := P07BruteDelay.rage_of(me)
			ctx.state()[SEEN] = ((rage["rt"] as RuleRuntime).state.get("batches", []) as Array).duplicate() if not rage.is_empty() else []
		return
	var st := ctx.state()
	if bool(st.get(DONE, false)):
		return
	match e.name:
		BattleEvent.BATTLE_START:
			var rage := P07BruteDelay.rage_of(me)
			if P07BruteDelay.refusal(rage.get("effect", null) as BruteRage) != P07BruteDelay.R_OK:
				st[DONE] = true
		BattleEvent.DAMAGE:
			if e.get_bool(&"cancelled"):
				return
			if e.side == me.side:
				if not st.has(TRACK):
					_gain(ctx, st, e)
			elif e.get_int(&"source_side", -1) == me.side and DamagePacket.event_is_attack(e) and e.get_int(&"uid") > 0 and st.has(TRACK):
				_struck(ctx, st, e.get_int(&"uid"))
		BattleEvent.BATTLE_END:
			if st.has(TRACK):
				var track: Dictionary = st[TRACK]
				_write(ctx, st, _alive(me, track["batch"]) == false, [])


## 这一下受伤，怒气多出的那一笔（第一笔合格的才记）
func _gain(ctx: RuleContext, st: Dictionary, e: BattleEvent) -> void:
	var me := ctx.owner
	var amount := e.get_int(&"amount")
	if amount <= 0:
		return
	var rage := P07BruteDelay.rage_of(me)
	if rage.is_empty():
		return
	var seen: Array = []
	for r in me.rules:
		var o := of((r as RuleRuntime).rule)
		if o != null and o.role == LOOK:
			seen = (r as RuleRuntime).state.get(SEEN, [])
	for b in ((rage["rt"] as RuleRuntime).state.get("batches", []) as Array):
		if _has(seen, b) or bool(b[2]) or int(b[0]) < P07BruteDelay.MIN_GAIN:
			continue
		st[TRACK] = {"batch": b, "n": int(b[0]), "t0": ctx.battle.now, "end": int(b[1]), "amount": amount,
			"src": "hit" if DamagePacket.event_is_attack(e) else "dot", "hits": []}
		return


## 本方自己出手：这一笔还在 = 期间；散去了 = 散去后的第一下，写战记
func _struck(ctx: RuleContext, st: Dictionary, uid: int) -> void:
	var track: Dictionary = st[TRACK]
	if _alive(ctx.owner, track["batch"]):
		(track["hits"] as Array).append([uid, ctx.battle.now])
		return
	_write(ctx, st, true, [uid, ctx.battle.now])


func _write(ctx: RuleContext, st: Dictionary, gone: bool, next: Array) -> void:
	var track: Dictionary = st[TRACK]
	st.erase(TRACK)
	st[DONE] = true
	var dur := int(track["end"]) - int(track["t0"])
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": P07BruteDelayRunText.CLUE_KEY, "n": track["n"], "t0": track["t0"],
		"end": track["end"], "dur": dur, "amount": track["amount"], "src": track["src"], "hits": (track["hits"] as Array).duplicate(true),
		"gone": gone, "next": next})


## 这一笔还在怒气里
static func _alive(me: CombatantRuntime, b) -> bool:
	var rage := P07BruteDelay.rage_of(me)
	return not rage.is_empty() and _has((rage["rt"] as RuleRuntime).state.get("batches", []), b)


static func _has(batches: Array, b) -> bool:
	for x in batches:
		if is_same(x, b):
			return true
	return false


func describe() -> String:
	return ""
