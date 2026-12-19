## MOD-438：同一伤害包多次改量与反转。
## 原 ModifyDamage.apply 只在受伤前阶段改当前包：固定量累加到 flat、百分比累加到 percent、反转翻转 inverted、取消置 cancelled；
## 原 DamageResolver.resolve 在第 3 步先乘百分比合计、再加固定量合计、减到 0 为止、再按反转取负，取消的直接不落血。
## 这里用通用双方（无格挡、无甲；包按攻击途径造，原「受到伤害前」不写类型时缺省只听攻击途径）：挨打一方每条改量各是一件道具上一条「受到伤害前」规则，登记次序 = 摆放次序；
## 出手一方直接造包交原 resolve，读原量、受伤前看到的待结算量、合计、反转次数与标志、取消标志、生命实差，与独立汇总对照。只读，不改宿主。
class_name Mod438Packet
extends RefCounted

const RAW := 20
const HP_MAX := 100
const HP_START := 50


# ---------------------------------------------------------------- 构造

## m = {flat?, percent?, invert?, cancel?, type?}；type 填了只听那一种伤害
static func modifier(m: Dictionary) -> ModifyDamage:
	var e := ModifyDamage.new()
	e.flat = float(m.get("flat", 0.0))
	e.percent = int(m.get("percent", 0))
	e.invert = bool(m.get("invert", false))
	e.cancel = bool(m.get("cancel", false))
	return e


static func listener(m: Dictionary) -> AbilityRule:
	var t := OnBeforeDamage.new()
	t.direction = DamageTrigger.Direction.TAKEN
	t.damage_type = StringName(String(m.get("type", "")))
	var r := AbilityRule.new()
	r.trigger = t
	r.cadence = Always.new()
	r.effects = [modifier(m)] as Array[CombatEffect]
	return r


static func item(id: String, rules: Array) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName(id)
	def.shape = ItemShape.new()
	var prof := CombatProfile.new()
	var typed: Array[AbilityRule] = []
	for r in rules:
		typed.append(r)
	prof.rules = typed
	def.combat = prof
	return def


static func _spec(defs: Array) -> Dictionary:
	var board := GridInventory.new(Vector2i(maxi(1, defs.size()), 1), 0, false)
	var uids: Array = []
	for i in defs.size():
		var inst := ItemInstance.create(defs[i] as ItemDef)
		board.place(inst, Vector2i(i, 0), 0)
		uids.append(inst.uid)
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": float(HP_MAX), "max_stamina": 20.0, "regen_stamina": 0.0, "max_mana": 20.0}
	inp.baseline = b
	return {"spec": BattleCompiler.compile(board, inp), "uids": uids}


## 挨打一方按 [param mods] 的先后摆件（每件一条受伤前规则）；生命先扣到 HP_START
static func context(mods: Array) -> Dictionary:
	var defs: Array = []
	for i in mods.size():
		defs.append(item("mod438_mod_%d" % i, [listener(mods[i])]))
	var me := _spec([item("mod438_hitter", [])])
	var foe := _spec(defs)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me["spec"], 0), CombatantRuntime.from_spec(foe["spec"], 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	var victim := ctx.sides[1] as CombatantRuntime
	victim.resources.change(BattleStats.RES_HP, -StatMath.from_float(float(HP_MAX - HP_START)), BattleEvent.REASON_DAMAGE)
	return {"ctx": ctx, "hitter": int(me["uids"][0]), "mod_uids": foe["uids"]}


# ---------------------------------------------------------------- 一包

## 造一包 [param raw] 点 [param type] 伤害交原 resolve；读包上与生命上的全部结果
static func hit(ctx: BattleContext, hitter: int, raw: int = RAW, type: StringName = DamageTypes.PHYSICAL, route: int = DamagePacket.Route.ATTACK) -> Dictionary:
	var victim := ctx.sides[1] as CombatantRuntime
	var hp0 := victim.resources.current(BattleStats.RES_HP)
	var mark := ctx.trace.entries.size()
	var p := DamagePacket.create(type, StatMath.from_float(float(raw)), victim, 0, hitter, route)
	DamageResolver.resolve(ctx, p)
	var seen := -1
	var fired: Array = []
	for k in range(mark, ctx.trace.entries.size()):
		var en: Dictionary = ctx.trace.entries[k]
		var d: Dictionary = en["data"]
		if String(en["kind"]) == BattleTrace.EVENT and String(d.get("name", "")) == String(BattleEvent.BEFORE_DAMAGE) and seen < 0:
			seen = int(d["payload"]["amount"])
		elif String(en["kind"]) == BattleTrace.RULE_FIRE and int(en["side"]) == 1:
			fired.append(int(d.get("uid", 0)))
	@warning_ignore("integer_division")
	return {"raw": p.raw / StatMath.ONE, "seen_pending": seen, "flat": p.flat, "percent": p.percent, "inverted": p.inverted,
		"cancelled": p.cancelled, "final": p.final, "hp_delta": victim.resources.current(BattleStats.RES_HP) - hp0,
		"fired": fired, "stack_after": ctx.current_damage() == null, "packet": p}


# ---------------------------------------------------------------- 独立汇总

static func _mul(a: int, b: int) -> int:
	var p := a * b
	@warning_ignore("integer_division")
	return (p + StatMath.ONE / 2) / StatMath.ONE if p >= 0 else -((-p + StatMath.ONE / 2) / StatMath.ONE)


## 卡面口径：百分比合计、固定量合计（与次序无关），先乘后加，减到 0 为止，反转按次数奇偶取负，取消不落血；生命按上下限截
static func expect(mods: Array, raw: int = RAW, type: String = "physical") -> Dictionary:
	var pct := 0
	var flat := 0
	var inverts := 0
	var cancel := false
	for m: Dictionary in mods:
		if String(m.get("type", "")) != "" and String(m["type"]) != type:
			continue
		flat += int(round(float(m.get("flat", 0.0)) * StatMath.ONE))
		@warning_ignore("integer_division")
		pct += int(m.get("percent", 0)) * StatMath.ONE / 100
		inverts += 1 if bool(m.get("invert", false)) else 0
		cancel = cancel or bool(m.get("cancel", false))
	var amount := raw * StatMath.ONE
	if pct != 0:
		amount = _mul(amount, StatMath.ONE + pct)
	amount = maxi(0, amount + flat)
	var inverted := inverts % 2 == 1
	var hp := HP_START * StatMath.ONE
	var delta := 0
	if not cancel:
		if inverted:
			delta = mini(amount, HP_MAX * StatMath.ONE - hp)
		else:
			delta = -mini(amount, hp)
	return {"flat": flat, "percent": pct, "inverted": inverted, "cancelled": cancel, "inverts": inverts,
		"final": 0 if cancel else (-amount if inverted else amount), "hp_delta": delta}


static func cases() -> Array:
	return [
		["正负百分比相抵 +50/−50", [{"percent": 50}, {"percent": -50}]],
		["百分比合计 +30/−50", [{"percent": 30}, {"percent": -50}]],
		["固定在前 −5，百分比 +50 在后", [{"flat": -5.0}, {"percent": 50}]],
		["百分比 +50 在前，固定 −5 在后", [{"percent": 50}, {"flat": -5.0}]],
		["同一效果内固定 −5 + 百分比 +50", [{"flat": -5.0, "percent": 50}]],
		["单反转", [{"invert": true}]],
		["双反转", [{"invert": true}, {"invert": true}]],
		["三反转", [{"invert": true}, {"invert": true}, {"invert": true}]],
		["反转 + 减半", [{"invert": true}, {"percent": -50}]],
		["取消", [{"cancel": true}]],
		["取消与反转共存（反转在前）", [{"invert": true}, {"cancel": true}]],
		["取消与反转共存（取消在前）", [{"cancel": true}, {"invert": true}]],
		["超额固定 −30", [{"flat": -30.0}]],
		["超额百分比 −150", [{"percent": -150}]],
		["超额百分比 −150 + 固定 +30", [{"percent": -150}, {"flat": 30.0}]],
		["超额扣减 + 反转", [{"flat": -30.0}, {"invert": true}]],
		["反转治疗超出上限（+200%）", [{"invert": true}, {"percent": 200}]],
		["固定 +5 再 −5 相抵", [{"flat": 5.0}, {"flat": -5.0}]],
	]


static func run_cases() -> Array:
	var out: Array = []
	for c: Array in cases():
		var mods: Array = c[1]
		var made := context(mods)
		var got := hit(made["ctx"], int(made["hitter"]))
		var want := expect(mods)
		var ok: bool = got["flat"] == want["flat"] and got["percent"] == want["percent"] and got["inverted"] == want["inverted"] \
			and got["cancelled"] == want["cancelled"] and got["final"] == want["final"] and got["hp_delta"] == want["hp_delta"] \
			and int(got["seen_pending"]) == RAW * StatMath.ONE and int(got["raw"]) == RAW and (got["fired"] as Array).size() == mods.size() and bool(got["stack_after"])
		got.erase("packet")
		out.append({"name": c[0], "mods": mods, "got": got, "want": want, "ok": ok})
	return out


# ---------------------------------------------------------------- 连续两包与包外调用

## 先一包火（只听火的：反转、取消、+50%），再一包物理（只有不分类型的 +50% 在听）：第二包不带第一包的标志，+50% 只算一次
static func two_packets() -> Dictionary:
	var mods := [{"type": "fire", "invert": true}, {"type": "fire", "cancel": true}, {"type": "fire", "percent": 50}, {"percent": 50}]
	var made := context(mods)
	var ctx: BattleContext = made["ctx"]
	var a := hit(ctx, int(made["hitter"]), RAW, DamageTypes.FIRE)
	var b := hit(ctx, int(made["hitter"]), RAW, DamageTypes.PHYSICAL)
	var c := hit(ctx, int(made["hitter"]), RAW, DamageTypes.PHYSICAL)
	var want_a := expect(mods, RAW, "fire")
	var want_b := expect(mods, RAW, "physical")
	var packet_a: DamagePacket = a["packet"]
	var a_after := {"flat": packet_a.flat, "percent": packet_a.percent, "inverted": packet_a.inverted, "cancelled": packet_a.cancelled}
	for x in [a, b, c]:
		x.erase("packet")
	# 生命：第二、三包各打 30（20 × 1.5），从 50 起
	var ok: bool = a["cancelled"] == true and a["inverted"] == true and a["hp_delta"] == 0 \
		and b["flat"] == want_b["flat"] and b["percent"] == want_b["percent"] and b["inverted"] == false and b["cancelled"] == false \
		and b["hp_delta"] == want_b["hp_delta"] and c["percent"] == want_b["percent"] and c["inverted"] == false and c["cancelled"] == false
	return {"a": a, "b": b, "c": c, "want_a": want_a, "want_b": want_b, "a_after": a_after, "ok": ok}


## 包外：没有正在结算的包时原 ModifyDamage.apply 什么也不改（静默跳过）；结算完再调，旧包不被改
static func outside() -> Dictionary:
	var made := context([])
	var ctx: BattleContext = made["ctx"]
	var victim := ctx.sides[1] as CombatantRuntime
	var rc := RuleContext.create(ctx, victim, RuleRuntime.create(listener({"invert": true}), int(made["hitter"]), null, 1))
	var hp0 := victim.resources.current(BattleStats.RES_HP)
	var before_any := ctx.current_damage() == null
	var all := modifier({"flat": -5.0, "percent": 50, "invert": true, "cancel": true})
	all.apply(rc)
	var first := hit(ctx, int(made["hitter"]))
	var p: DamagePacket = first["packet"]
	all.apply(rc)
	var later := {"flat": p.flat, "percent": p.percent, "inverted": p.inverted, "cancelled": p.cancelled}
	first.erase("packet")
	var ok: bool = before_any and later == {"flat": 0, "percent": 0, "inverted": false, "cancelled": false} \
		and first["hp_delta"] == -RAW * StatMath.ONE and victim.resources.current(BattleStats.RES_HP) == hp0 - RAW * StatMath.ONE
	return {"before_any_packet": before_any, "first": first, "packet_after_late_call": later, "ok": ok}


## 途径：不写类型的「受到伤害前」缺省只听攻击途径；同一 +50% 对效果途径的包不响应（写了类型的照听）
static func routes() -> Dictionary:
	var made := context([{"percent": 50}, {"type": "fire", "percent": 50}])
	var ctx: BattleContext = made["ctx"]
	var eff := hit(ctx, int(made["hitter"]), RAW, DamageTypes.PHYSICAL, DamagePacket.Route.EFFECT)
	var eff_fire := hit(ctx, int(made["hitter"]), 10, DamageTypes.FIRE, DamagePacket.Route.EFFECT)
	for x in [eff, eff_fire]:
		x.erase("packet")
	var ok: bool = (eff["fired"] as Array).is_empty() and eff["percent"] == 0 and (eff_fire["fired"] as Array).size() == 1 and eff_fire["percent"] == 5000
	return {"effect_physical": eff, "effect_fire": eff_fire, "ok": ok}


## 开关关 / 非布尔：只停明细
static func look(cfg: Mod438Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return {"cases": run_cases(), "two": two_packets(), "outside": outside(), "routes": routes()}
