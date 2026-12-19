## MOD-444：比例伤害的生命基数和受击方。
## 原 DealDamage.deal 先定基础值（读属性；缺属性回退 amount；属性为空直接用 amount），再对每个受击方依次 resolve：
## 每一包 = 基础值 + hp_part(受击方)；hp_part 按 percent_of_target 选「看谁的生命」（SELF = 主人、OPPONENT = 对手、BOTH = 这一包的受击方自己），
## 在**这一包结算前**读那人的上限 / 当前 / 损失，乘 clamp(percent, 0, 100)%。这里关掉暴击（暴击率 0）与按层加成，
## 双方生命上限和当前值都不同，直接在构造的上下文上跑原效果，按原内部记录逐包读原量、受击前后生命；独立按「每包结算前的模拟生命」复算。只读，不改宿主。
class_name Mod444Share
extends RefCounted

## 双方：主人上限 200、当前 150；对手上限 120、当前 60
const OWN_MAX := 200
const OWN_CUR := 150
const FOE_MAX := 120
const FOE_CUR := 60
const T_SELF := CombatEffect.Target.SELF
const T_OPP := CombatEffect.Target.OPPONENT
const T_BOTH := CombatEffect.Target.BOTH


# ---------------------------------------------------------------- 构造

static func effect(c: Dictionary) -> DealDamage:
	var e := DealDamage.new()
	e.target = int(c.get("target", T_OPP)) as CombatEffect.Target
	e.damage_stat = StringName(String(c.get("stat", "")))
	e.amount = float(c.get("amount", 0.0))
	e.percent_of = StringName(String(c.get("of", "")))
	e.percent = int(c.get("percent", 0))
	e.percent_of_target = int(c.get("base_of", T_OPP)) as CombatEffect.Target
	e.per_stack = false
	return e


static func item(stats: Dictionary, rules: Array = []) -> ItemDef:
	var def := ItemDef.new()
	def.id = &"mod444_holder"
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	var s := {"crit_chance": 0.0}
	s.merge(stats, true)
	prof.base_stats = s
	var typed: Array[AbilityRule] = []
	for r in rules:
		typed.append(r)
	prof.rules = typed
	def.combat = prof
	return def


static func _spec(defs: Array, max_hp: int) -> Dictionary:
	var board := GridInventory.new(Vector2i(maxi(1, defs.size()), 1), 0, false)
	var uids: Array = []
	for i in defs.size():
		var inst := ItemInstance.create(defs[i] as ItemDef)
		board.place(inst, Vector2i(i, 0), 0)
		uids.append(inst.uid)
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": float(max_hp), "max_stamina": 20.0, "regen_stamina": 0.0, "max_mana": 20.0}
	inp.baseline = b
	return {"spec": BattleCompiler.compile(board, inp), "uids": uids}


static func context(stats: Dictionary, rules: Array = [], own_cur: int = OWN_CUR, foe_cur: int = FOE_CUR) -> Dictionary:
	var me := _spec([item(stats, rules)], OWN_MAX)
	var foe := _spec([], FOE_MAX)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me["spec"], 0), CombatantRuntime.from_spec(foe["spec"], 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	_set_hp(ctx.sides[0], own_cur)
	_set_hp(ctx.sides[1], foe_cur)
	ctx.trace = BattleTrace.new()     # 设血那几笔不算
	return {"ctx": ctx, "uid": int(me["uids"][0])}


static func _set_hp(who: CombatantRuntime, cur: int) -> void:
	var now := who.resources.current(BattleStats.RES_HP)
	who.resources.change(BattleStats.RES_HP, StatMath.from_float(float(cur)) - now, BattleEvent.REASON_DAMAGE)


# ---------------------------------------------------------------- 读原记录

## 按原内部记录逐包：受击方、进管线的原量、受击前后生命（定点 → 原值，保留小数）
static func packets(ctx: BattleContext, from: int = 0) -> Array:
	var out: Array = []
	for k in range(from, ctx.trace.entries.size()):
		var en: Dictionary = ctx.trace.entries[k]
		if String(en["kind"]) != BattleTrace.DAMAGE:
			continue
		var d: Dictionary = en["data"]
		out.append({"victim": int(d["victim"]), "raw": _f(int(d["raw_in"])), "hp_before": _f(int(d["hp_before"])), "hp_after": _f(int(d["hp_after"]))})
	return out


static func _f(v: int) -> float:
	return float(v) / float(StatMath.ONE)


# ---------------------------------------------------------------- 独立复算

static func _mul(a: int, b: int) -> int:
	var p := a * b
	@warning_ignore("integer_division")
	return (p + StatMath.ONE / 2) / StatMath.ONE if p >= 0 else -((-p + StatMath.ONE / 2) / StatMath.ONE)


## 卡面口径：受击次序 SELF → [主人]、OPPONENT → [对手]、BOTH → [主人, 对手]；每包前按模拟生命取基数；包后模拟生命扣掉这一包（不低于 0）
static func expect(c: Dictionary, stats: Dictionary, own_cur: int = OWN_CUR, foe_cur: int = FOE_CUR) -> Dictionary:
	var hp := [own_cur * StatMath.ONE, foe_cur * StatMath.ONE]
	var mx := [OWN_MAX * StatMath.ONE, FOE_MAX * StatMath.ONE]
	var stat := String(c.get("stat", ""))
	var base := int(round(float(c.get("amount", 0.0)) * StatMath.ONE))
	var base_from := "amount"
	if stat != "":
		if stats.has(stat):
			base = int(round(float(stats[stat]) * StatMath.ONE))
			base_from = "stat"
		else:
			base_from = "amount(缺属性回退)"
	var pct := clampi(int(c.get("percent", 0)), 0, 100)
	var by_hp := String(c.get("of", "")) != "" and int(c.get("percent", 0)) > 0
	var t := int(c.get("target", T_OPP))
	var order: Array = [0] if t == T_SELF else ([1] if t == T_OPP else [0, 1])
	var rows: Array = []
	if base <= 0 and not by_hp:
		return {"base": _f(base), "base_from": base_from, "rows": rows}
	for v: int in order:
		var bo := int(c.get("base_of", T_OPP))
		var who: int = 0 if bo == T_SELF else (1 if bo == T_OPP else v)
		var hb := 0
		match String(c.get("of", "")):
			"max_hp":
				hb = mx[who]
			"current_hp":
				hb = hp[who]
			"missing_hp":
				hb = maxi(0, mx[who] - hp[who])
		@warning_ignore("integer_division")
		var part := maxi(0, _mul(hb, pct * StatMath.ONE / 100)) if by_hp else 0
		var raw := base + part
		if raw <= 0:
			rows.append({"victim": v, "skipped": true, "base_hp_of": who, "base_hp": _f(hb), "part": _f(part)})
			continue
		var before: int = hp[v]
		hp[v] = maxi(0, hp[v] - raw)
		rows.append({"victim": v, "base_hp_of": who, "base_hp": _f(hb), "part": _f(part), "raw": _f(raw), "hp_before": _f(before), "hp_after": _f(hp[v])})
	return {"base": _f(base), "base_from": base_from, "rows": rows}


## 用战后终值倒推（错误做法）：每包都按战后双方生命取基数，用来对比「取值时点」
static func guess_from_end(c: Dictionary, stats: Dictionary, ctx: BattleContext) -> Array:
	var end := [ctx.sides[0].resources.current(BattleStats.RES_HP), ctx.sides[1].resources.current(BattleStats.RES_HP)]
	var mx := [OWN_MAX * StatMath.ONE, FOE_MAX * StatMath.ONE]
	var e := expect(c, stats)
	var out: Array = []
	for r: Dictionary in e["rows"]:
		var who := int(r["base_hp_of"])
		var hb := 0
		match String(c.get("of", "")):
			"max_hp":
				hb = mx[who]
			"current_hp":
				hb = end[who]
			"missing_hp":
				hb = maxi(0, mx[who] - end[who])
		@warning_ignore("integer_division")
		out.append(_f(int(round(float(e["base"]) * StatMath.ONE)) + maxi(0, _mul(hb, clampi(int(c.get("percent", 0)), 0, 100) * StatMath.ONE / 100))))
	return out


# ---------------------------------------------------------------- 一次

static func run_one(c: Dictionary, stats: Dictionary) -> Dictionary:
	var made := context(stats)
	var ctx: BattleContext = made["ctx"]
	var e := effect(c)
	var rt := RuleRuntime.create(null, int(made["uid"]), null, 0)
	e.apply(RuleContext.create(ctx, ctx.sides[0], rt))
	var got := packets(ctx)
	var want := expect(c, stats)
	var want_rows: Array = []
	for r: Dictionary in want["rows"]:
		if not r.has("skipped"):
			want_rows.append({"victim": r["victim"], "raw": r["raw"], "hp_before": r["hp_before"], "hp_after": r["hp_after"]})
	return {"case": c, "stats": stats, "got": got, "want": want, "ok": got == want_rows, "end_guess": guess_from_end(c, stats, ctx)}


static func cases() -> Array:
	var out: Array = []
	var names := {T_SELF: "自身", T_OPP: "对手", T_BOTH: "BOTH"}
	for t in [T_SELF, T_OPP, T_BOTH]:
		for bo in [T_SELF, T_OPP, T_BOTH]:
			for of in ["max_hp", "current_hp", "missing_hp"]:
				out.append(["打%s · 看%s · %s 10%% · 固定 3" % [names[t], names[bo], of], {"target": t, "base_of": bo, "of": of, "percent": 10, "amount": 3.0}, {}])
	out.append_array([
		["读属性 8 + 对手当前 10%", {"target": T_OPP, "stat": "damage", "of": "current_hp", "percent": 10}, {"damage": 8.0}],
		["缺属性回退 amount 4 + 对手当前 10%", {"target": T_OPP, "stat": "damage", "amount": 4.0, "of": "current_hp", "percent": 10}, {}],
		["非整比例：对手最大 7%（8.4）", {"target": T_OPP, "of": "max_hp", "percent": 7}, {}],
		["非整比例：主人当前 7%（10.5）+ 固定 1", {"target": T_OPP, "base_of": T_SELF, "of": "current_hp", "percent": 7, "amount": 1.0}, {}],
		["比例为零：只剩固定 3", {"target": T_OPP, "of": "max_hp", "percent": 0, "amount": 3.0}, {}],
		["比例为零且无固定：不打", {"target": T_OPP, "of": "max_hp", "percent": 0}, {}],
		["比例超 100 按 100：对手当前 150%", {"target": T_OPP, "of": "current_hp", "percent": 150}, {}],
		["比例负按 0：只剩固定 2", {"target": T_OPP, "of": "current_hp", "percent": -20, "amount": 2.0}, {}],
		["只比例无固定：BOTH 看自己当前 20%", {"target": T_BOTH, "base_of": T_BOTH, "of": "current_hp", "percent": 20}, {}],
		["依次打两侧：看主人当前 50%（第二包看第一包后的主人）", {"target": T_BOTH, "base_of": T_SELF, "of": "current_hp", "percent": 50}, {}],
		["依次打两侧：看主人损失 50%", {"target": T_BOTH, "base_of": T_SELF, "of": "missing_hp", "percent": 50}, {}],
	])
	return out


## 满血：双方都满血时损失为 0（只剩固定），当前 = 最大
static func full_hp() -> Array:
	var out: Array = []
	for of in ["max_hp", "current_hp", "missing_hp"]:
		var c := {"target": T_BOTH, "base_of": T_BOTH, "of": of, "percent": 10, "amount": 1.0}
		var made := context({}, [], OWN_MAX, FOE_MAX)
		var ctx: BattleContext = made["ctx"]
		effect(c).apply(RuleContext.create(ctx, ctx.sides[0], RuleRuntime.create(null, int(made["uid"]), null, 0)))
		var got := packets(ctx)
		var want := expect(c, {}, OWN_MAX, FOE_MAX)
		var rows: Array = []
		for r: Dictionary in want["rows"]:
			rows.append({"victim": r["victim"], "raw": r["raw"], "hp_before": r["hp_before"], "hp_after": r["hp_after"]})
		out.append({"of": of, "got": got, "want": rows, "ok": got == rows})
	return out


## 实战：每秒打对手「对手当前 10% + 固定 1」，3 秒 3 包，每包按那一包前的生命取基数
static func fight(sec: float = 3.5) -> Dictionary:
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	r.cadence = cd
	r.effects = [effect({"target": T_OPP, "of": "current_hp", "percent": 10, "amount": 1.0})] as Array[CombatEffect]
	var made := context({}, [r])
	var ctx: BattleContext = made["ctx"]
	BattleSim.run_context(ctx, sec)
	var got := packets(ctx)
	var hp := FOE_CUR * StatMath.ONE
	var want: Array = []
	for i in got.size():
		@warning_ignore("integer_division")
		var raw := StatMath.ONE + _mul(hp, 10 * StatMath.ONE / 100)
		var before := hp
		hp = maxi(0, hp - raw)
		want.append({"victim": 1, "raw": _f(raw), "hp_before": _f(before), "hp_after": _f(hp)})
	return {"got": got, "want": want, "ok": got.size() == 3 and got == want}


static func run_all() -> Dictionary:
	var rows: Array = []
	for c: Array in cases():
		var r := run_one(c[1], c[2])
		r["name"] = c[0]
		rows.append(r)
	return {"cases": rows, "full": full_hp(), "fight": fight()}


## 开关关 / 非布尔：只停明细
static func look(cfg: Mod444Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
