## P07-L1-18 A2：安德烈乌斯的【闪避】接实战。挂在安德烈乌斯自己身上的一条规则，判定交 L2-17 的
## [P07AndreusCombosDodge]（必闪、概率、层数、游走、先手准备、乘机都由它记账，同一出手身份重放回首次结果）：
##
## - 开战（[constant BattleEvent.BATTLE_START]）：按开战快照建一场的账（固有 1 层 + 轻步份数，躲藏常驻百分点，假退两次必闪）；
##   识破把「对方第一次直接命中过完格挡与护甲后仍要扣的生命」先抵掉一份（[member CombatantRuntime.hit_ward]，L1-07 的落血前一步）
## - 敌方的物品出手（自主、连带）：记「敌方已出手」（乘机看先后）；打到身上的直接伤害在受伤前判一次，同一次出手的多段、
##   附着的真实伤害共用结果；闪过整次取消（[method DamagePacket.cancel]），借势回耐力
## - 己方自主武器出手：游走计数（出手即计，落空也算）；第一次真打到敌方的那一包加先手准备与乘机的额外伤害
## - 任何来源让安德烈乌斯实际掉血：先手准备结束（治疗不重开）
## 从不自己出手、不付费。战后整份状态随战斗结束丢掉。
class_name P07AndreusTenDodge
extends CombatEffect

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

## 一场的输入（开战快照；[method D.fresh] 的键）：light rat lean see wait insight feint hide head seed
@export var setup: Dictionary = {}

const KEY := "ten_dodge"
## 战记键：闪过（必闪 / 概率）
const LED_DODGE := "p07_ten_dodge"


static func rule_for(o: Dictionary) -> AbilityRule:
	var fx := P07AndreusTenDodge.new()
	fx.setup = o.duplicate(true)
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.ITEM_FIRED, BattleEvent.BEFORE_DAMAGE, BattleEvent.DAMAGE] as Array[StringName]
	if o.get("star", false):     # STAR-LINES-01：星轨【游走】补的层也记在这份账里
		trig.events.append(BattleEvent.EFFECT_RESOLVED)
	trig.sees_pure = true     # 附在被闪过的那一下上的真实伤害一起落空
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


## 十分之一秒
static func tenths(t: int) -> int:
	return floori(StatMath.to_float(t) * 10.0 + 0.0001)


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	var me := ctx.owner
	if e == null or me == null:
		return
	var st := ctx.state()
	if e.name == BattleEvent.BATTLE_START:
		if st.has(KEY):
			return
		st[KEY] = D.fresh(setup)
		if setup.has("start"):
			return     # 只有星轨补的层，开战没什么可报
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": P07AndreusTenText.KEY, "act": P07AndreusTenText.A_READY,
			"line": String(D.panel(st[KEY], UiText.lang)["line"]), "feint": bool(setup.get("feint", false))})     # LIVE-ANDREUS-01：战记写这一场的闪避
		var see := int(setup.get("see", 0))
		if see > 0:
			me.hit_ward = StatMath.from_float(float(see * (D.SEE_BASE + D.SEE_PER_INSIGHT * int(setup.get("insight", 0)))))
		return
	if not st.has(KEY):
		return
	match e.name:
		BattleEvent.EFFECT_RESOLVED:
			if e.side == me.side and String(e.payload.get("effect", "")) == StarLines.EFFECT and e.payload.has("layers"):
				D.give(st[KEY], e.get_int(&"layers"))
		BattleEvent.ITEM_FIRED:
			_fired(ctx, st, e)
		BattleEvent.BEFORE_DAMAGE:
			_before(ctx, st)
		BattleEvent.DAMAGE:
			if e.side == me.side and e.get_int(&"amount") > 0:     # 伤害事件的 amount = 实际掉的生命（正数）
				st[KEY] = D.other_loss(st[KEY], {"id": "l%d" % e.seq, "t": tenths(ctx.battle.now),
					"amount": maxi(1, floori(StatMath.to_float(e.get_int(&"amount"))))})["state"]


func _fired(ctx: RuleContext, st: Dictionary, e: BattleEvent) -> void:
	var me := ctx.owner
	var kind := StringName(String(e.payload.get("kind", "")))
	if e.side != me.side:
		if kind == RuleEngine.KIND_AUTO:
			(st[KEY] as Dictionary)["foe_acted"] = true     # 乘机：敌方自主出手即算出手（落空、被闪也算）
		return
	if kind != RuleEngine.KIND_AUTO or not me.tags_of(e.get_int(&"uid")).has(&"weapon"):
		return
	var r := D.mine(st[KEY], {"id": "m%d" % e.seq, "t": tenths(ctx.battle.now), "kind": D.M_OWN, "hit": false, "paid": true})
	st[KEY] = r["state"]
	var res: Dictionary = r["res"]
	if bool(res.get("rat_fired", false)) and not bool(res.get("replay", false)):
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": P07AndreusTenText.KEY, "act": P07AndreusTenText.A_RAT,
			"from": int(res.get("layers_before", 0)), "to": int(res.get("layers_after", 0))})


func _before(ctx: RuleContext, st: Dictionary) -> void:
	var p := ctx.battle.current_damage()
	var me := ctx.owner
	if p == null or p.cancelled:
		return
	var cause := _fire_cause(ctx.battle)
	if cause.is_empty():
		return
	var fire: Dictionary = ctx.battle.event_meta.get(int(cause[0]), {})
	var kind := String(fire.get("kind", ""))
	if p.victim == me and p.source_side >= 0 and p.source_side != me.side and p.is_attack() \
			and int(fire.get("side", -1)) == p.source_side and kind in [String(RuleEngine.KIND_AUTO), String(RuleEngine.KIND_CHAIN), String(RuleEngine.KIND_ENCHANT)]:
		var r := D.foe(st[KEY], {"id": "f%d" % int(cause[0]), "t": tenths(ctx.battle.now), "kind": D.F_HIT})
		st[KEY] = r["state"]
		var res: Dictionary = r["res"]
		if bool(res.get("dodged", false)):
			p.cancel()
			if not bool(res.get("replay", false)):
				p.dodged = true     # SET-01
				_lean(me)
				_note(ctx, res)
				ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": P07AndreusTenText.KEY, "act": P07AndreusTenText.A_DODGE,
					"src": String(res.get("src", "")), "pct": int(res.get("pct", -1)), "kept": bool(res.get("kept", false))})
		return
	if p.victim != me and p.source_side == me.side and p.is_attack() and kind == String(RuleEngine.KIND_AUTO) \
			and int(fire.get("side", -1)) == me.side and me.tags_of(int(fire.get("uid", 0))).has(&"weapon"):
		var r := D.mine(st[KEY], {"id": "h%d" % int(cause[0]), "t": tenths(ctx.battle.now), "kind": D.M_OWN, "hit": true, "paid": false})
		st[KEY] = r["state"]
		var res: Dictionary = r["res"]
		if not bool(res.get("replay", false)) and int(res.get("extra", 0)) > 0:
			p.add_flat(StatMath.from_float(float(int(res["extra"]))))     # 先手准备 3 × N、乘机 4 或 8：这一包多打这么多
			ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": P07AndreusTenText.KEY, "act": P07AndreusTenText.A_EXTRA,
				"head": int(res.get("head", 0)), "wait": int(res.get("wait", 0))})


## 这一包伤害是哪一次物品出手带来的：因果栈里最近的一次出手（栈顶是本规则听到的「受伤前」自己）。[seq, root]；不是出手带来的 = []
static func _fire_cause(battle: BattleContext) -> Array:
	var stack: Array = battle._cause
	for i in range(stack.size() - 1, -1, -1):
		var c: Array = stack[i]
		if String((battle.event_meta.get(int(c[0]), {}) as Dictionary).get("name", "")) == String(BattleEvent.ITEM_FIRED):
			return c
	return []


## 借势：闪过回耐力（每份 3，不超过上限）
func _lean(me: CombatantRuntime) -> void:
	var n := int(setup.get("lean", 0))
	if n <= 0 or not me.resources.has(BattleStats.RES_STAMINA):
		return
	me.resources.change(BattleStats.RES_STAMINA, StatMath.from_float(float(D.LEAN_STAMINA * n)), BattleEvent.REASON_HEAL)


func _note(ctx: RuleContext, res: Dictionary) -> void:
	var led: Array = ctx.state().get_or_add(LED_DODGE, [])
	led.append({"t": ctx.battle.now, "src": String(res.get("src", "")), "pct": int(res.get("pct", -1)), "roll": int(res.get("roll", -1)),
		"layers": [int(res.get("layers_before", 0)), int(res.get("layers_after", 0))]})


## 测试与界面：这一场的账（没有 = {}）
static func state_of(me: CombatantRuntime) -> Dictionary:
	if me == null:
		return {}
	for r in me.rules:
		var rt := r as RuleRuntime
		if rt != null and rt.state.has(KEY):
			return rt.state[KEY]
	return {}
