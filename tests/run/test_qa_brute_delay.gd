## QA-Brute-Delay（修复线）：压怒的发现看同一击的实际差额；敌方持续伤害与双方怒气的归属；恨意那一层；不在节拍上的入场。
## 裁定见 acceptance.md#brute-rules 第 1、4、7 条
extends RefCounted

const P := preload("res://core/run/faith/p07_brute_delay_practice.gd")
const C := preload("res://core/run/faith/p07_brute_delay.gd")
const E := preload("res://core/run/faith/p07_brute_delay_effect.gd")
const W := preload("res://ui/game/p07_brute_delay_window.gd")

const UID_ME := 1_900_000_000
const UID_FOE := 1_900_000_500
const BLEED := "res://data/buffs/bleed.tres"


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


#region builders
## The brute's rage with card ids {id: count}; [param dur] > 0 puts in another duration (a clock that is not on the beat)
static func _rage(ids: Dictionary, dur: float = 0.0) -> AbilityRule:
	var state := RunState.new()
	var lv := LevelModule.new()
	lv.install(state)
	for k in ids:
		lv.taken[String(k)] = int(ids[k])
	var r := BruteRagePerk.new().rule_for(lv)
	if dur > 0.0:
		P.rage_in(r).duration_sec = dur
	return r


## A rule that puts [param n] stacks of bleed on the other side at [param at] seconds, once
static func _bleed_at(at: float, n: int) -> AbilityRule:
	var cd := CooldownCadence.new()
	cd.seconds = at
	cd.use_haste = false
	var once := UsesCost.new()
	once.max_uses = 1
	var fx := ApplyStatus.new()
	fx.target = CombatEffect.Target.OPPONENT
	fx.buff = load(BLEED) as BuffDef
	fx.stacks = n
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	r.cadence = cd
	r.costs.append(once)
	r.effects.append(fx)
	return r


static func _board(def: ItemDef, base: int) -> Dictionary:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	var b := GridInventory.new(Vector2i(4, 4), 1, false)
	var uid := 0
	if def != null:
		var inst := ItemInstance.create(def)
		b.place(inst, Vector2i(0, 0), 0)
		uid = inst.uid
	ItemInstance._next_uid = saved
	return {"board": b, "uid": uid}


## row: me [damage, cd], ids (my cards), dur, blows [[t, dmg]], bleed [t, n], foe_hp, foe_armor, foe_drain (armour taken
## off before the fight), foe_block, foe_ids (the foe's rage cards), only (the foe takes only this type), seconds
static func _fight(row: Dictionary, held: bool) -> Dictionary:
	var nums: Array = row.get("me", [20.0, 1.0])
	var mine := _board(P.borrowed(float(nums[0]), float(nums[1])), UID_ME)
	var rules: Array[AbilityRule] = [_rage(row.get("ids", {"god_brute_damage": 1}), float(row.get("dur", 0.0)))]
	if held:
		C.attach(rules)
	rules.append(P.watch_rule())
	var me_spec := BattleCompiler.compile_board(mine["board"], CombatantBaseline.with_hp(float(row.get("hp", 400.0))), [] as Array[StatModifier], rules)
	var blows: Array = row.get("blows", [])
	var theirs := _board(P.striker(blows) if not blows.is_empty() else null, UID_FOE)
	var base := CombatantBaseline.with_hp(float(row.get("foe_hp", 5000.0)))
	if row.has("foe_armor"):
		base.base_stats[String(BattleStats.MAX_ARMOR)] = float(row["foe_armor"])
	if row.has("foe_block"):
		base.base_stats[String(BattleStats.BLOCK)] = float(row["foe_block"])
	var foe_rules: Array[AbilityRule] = []
	if row.has("foe_ids"):
		foe_rules.append(_rage(row["foe_ids"]))
	if row.has("bleed"):
		foe_rules.append(_bleed_at(float(row["bleed"][0]), int(row["bleed"][1])))
	var foe_spec := BattleCompiler.compile_board(theirs["board"], base, [] as Array[StatModifier], foe_rules)
	var rng := RandomNumberGenerator.new()
	rng.seed = P.SEED
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me_spec, 0), CombatantRuntime.from_spec(foe_spec, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	if row.has("only"):
		ctx.sides[1].only_damage_type = StringName(String(row["only"]))
	if float(row.get("foe_drain", 0.0)) > 0.0:
		ctx.sides[1].resources.change(BattleStats.RES_ARMOR, -_fp(float(row["foe_drain"])), BattleEvent.REASON_ABSORBED)
	var res := BattleSim.run_context(ctx, float(row.get("seconds", 8.0)))
	var stacks: Array = []
	var dealt: Array = []
	for raw in ctx.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P.WATCH:
			stacks.append([e.time, int(e.payload.get("stacks", 0))])
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"source_side", -1) == 0:
			dealt.append([e.time, e.get_int(&"amount"), e.get_int(&"absorbed")])
	return {"lines": C.lines_of(ctx.log), "log": ctx.log, "end": res.duration, "winner": res.winner, "stacks": stacks, "dealt": dealt,
		"gains": [C.gains_of(ctx.log, 0), C.gains_of(ctx.log, 1)], "uid": mine["uid"]}


static func _line(out: Dictionary, act: String) -> Dictionary:
	return P.line(out, act)


static func _lines(out: Dictionary, act: String) -> Array[Dictionary]:
	return P.lines(out, act)


## Damage dealt to the foe before [param t] (Health only)
static func _dealt_before(out: Dictionary, t: float) -> int:
	var sum := 0
	for d in out["dealt"]:
		if int(d[0]) < _fp(t):
			sum += int(d[1])
	return sum
#endregion


#region the same hit, against the real resolver
## A victim as the test wants it: Health, armour (-1 none, else max then [param drain] taken off), block, damage-taken stacks
static func _victim(hp: float, armor: float, drain: float, block: float, taken: int) -> BattleContext:
	var base := CombatantBaseline.with_hp(hp)
	if armor >= 0.0:
		base.base_stats[String(BattleStats.MAX_ARMOR)] = armor
	if block > 0.0:
		base.base_stats[String(BattleStats.BLOCK)] = block
	var empty := GridInventory.new(Vector2i(2, 2), 1, false)
	var spec := BattleCompiler.compile_board(empty, base, [] as Array[StatModifier], [] as Array[AbilityRule])
	var me := BattleCompiler.compile_board(GridInventory.new(Vector2i(2, 2), 1, false), CombatantBaseline.with_hp(100.0),
		[] as Array[StatModifier], [] as Array[AbilityRule])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(spec, 1), rng)
	if drain > 0.0:
		ctx.sides[1].resources.change(BattleStats.RES_ARMOR, -_fp(drain), BattleEvent.REASON_ABSORBED)
	if taken != 0:
		ctx.sides[1].shift_axis(StatAxes.DAMAGE_TAKEN, taken)
	return ctx


static func _packet(ctx: BattleContext, raw: float, bonus: int, percent: float, flat: float) -> DamagePacket:
	var p := DamagePacket.create(DamageTypes.PHYSICAL, _fp(raw), ctx.sides[1], 0, 77, DamagePacket.Route.ATTACK)
	p.armor_bonus = bonus
	p.percent = _fp(percent)
	p.flat = _fp(flat)
	return p


static func run_replica(t: TestCase) -> void:
	t.begin("QA-Brute-Delay · 同一击复算：与真实结算逐项一致，去掉延后层的差额等于两次真实结算之差")
	# [label, hp, armor, drain, block, taken stacks, raw, bonus, percent, flat, delta, cut]
	var cases := [
		["对手只剩 1 血、两边都打死", 1.0, -1.0, 0.0, 0.0, 0, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["剩 20.2 血：多打的只多扣 0.2", 20.2, -1.0, 0.0, 0.0, 0, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["余量足：多扣 0.4", 500.0, -1.0, 0.0, 0.0, 0, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["厚甲：整击进护甲，多扣护甲 0.4", 500.0, 500.0, 0.0, 0.0, 0, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["甲刚好在这一击耗尽", 500.0, 40.0, 19.8, 0.0, 0, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["空甲：全落生命", 500.0, 30.0, 30.0, 0.0, 0, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["格挡全抵", 500.0, -1.0, 0.0, 25.0, 0, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["格挡抵一部分", 500.0, -1.0, 0.0, 10.0, 0, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["格挡正好抵到原伤", 500.0, -1.0, 0.0, 20.0, 0, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["易伤两层加护甲", 500.0, 100.0, 0.0, 0.0, 2, 20.4, 0, 0.0, 0.0, 0.4, 0],
		["百分比减伤与固定减伤", 500.0, -1.0, 0.0, 0.0, 0, 20.4, 0, -0.3, -2.0, 0.4, 0],
		["破甲：甲多扣、血不变", 500.0, 500.0, 0.0, 0.0, 0, 20.4, 40, 0.0, 0.0, 0.4, 20],
		["破甲：甲见底，血也多扣", 500.0, 40.0, 26.0, 0.0, 0, 20.4, 40, 0.0, 0.0, 0.4, 20],
	]
	for c in cases:
		var label := String(c[0])
		var real_ctx := _victim(float(c[1]), float(c[2]), float(c[3]), float(c[4]), int(c[5]))
		var p := _packet(real_ctx, float(c[6]), int(c[7]), float(c[8]), float(c[9]))
		var look := C.look_of(p)
		DamageResolver.resolve(real_ctx, p)
		var mine := C.hit_of(p, look, p.raw, p.armor_bonus)
		t.eq([mine["final"], mine["armor"], mine["hp"]], [p.final, p.absorbed, -p.applied], "%s：复算这一击 = 真实结算" % label)
		var twin := _victim(float(c[1]), float(c[2]), float(c[3]), float(c[4]), int(c[5]))
		var q := _packet(twin, float(c[6]) - float(c[10]), int(c[7]) - int(c[11]), float(c[8]), float(c[9]))
		DamageResolver.resolve(twin, q)
		var same := C.same_hit(p, look, _fp(float(c[10])), int(c[11]))
		t.eq([same["sure"], same["hp"], same["armor"], same["whole"]],
			[true, maxi(0, -p.applied + q.applied), maxi(0, p.absorbed - q.absorbed), -p.applied + p.absorbed],
			"%s：差额 = 同一对手两次真实结算之差（生命 %s，护甲 %s）" % [label, StatMath.to_float(-p.applied + q.applied), StatMath.to_float(p.absorbed - q.absorbed)])

	# hand-checked numbers for the four boundary rows
	var hand := [[1.0, -1.0, 0.0, 0.0, 0.0], [20.2, -1.0, 0.0, 0.2, 0.0], [500.0, 40.0, 19.8, 0.2, 0.2], [500.0, 500.0, 0.0, 0.0, 0.4]]
	for h in hand:
		var ctx := _victim(float(h[0]), float(h[1]), float(h[2]), 0.0, 0)
		var p := _packet(ctx, 20.4, 0, 0.0, 0.0)
		var look := C.look_of(p)
		DamageResolver.resolve(ctx, p)
		var same := C.same_hit(p, look, _fp(0.4), 0)
		t.eq([same["hp"], same["armor"]], [_fp(float(h[3])), _fp(float(h[4]))],
			"手算：血 %s、甲 %s（扣 %s）→ 多扣生命 %s、护甲 %s" % [h[0], h[1], h[2], h[3], h[4]])

	# not worked out: a heal, a type changed, a part of the Health that comes later, a target held at 0 Health
	var ctx2 := _victim(500.0, -1.0, 0.0, 0.0, 0)
	var p2 := _packet(ctx2, 20.4, 0, 0.0, 0.0)
	var look2 := C.look_of(p2)
	p2.defer_percent = 30
	DamageResolver.resolve(ctx2, p2)
	t.eq(C.same_hit(p2, look2, _fp(0.4), 0)["sure"], false, "痛觉残留挪走一部分：算不准，不认")
	var ctx3 := _victim(500.0, -1.0, 0.0, 0.0, 0)
	var p3 := _packet(ctx3, 20.4, 0, 0.0, 0.0)
	var look3 := C.look_of(p3)
	p3.type = DamageTypes.FIRE
	DamageResolver.resolve(ctx3, p3)
	t.eq(C.same_hit(p3, look3, _fp(0.4), 0)["sure"], false, "受伤前改了类型：算不准，不认")
	t.eq(C.same_hit(p3, {}, _fp(0.4), 0)["sure"], false, "没有受击前记录：不认")
#endregion


#region in a fight (A2 edge timing: you hit every 1 s for 20; one blow of 16 at 1 s → 8 stacks, 4 held, in 3 s to 7 s)
const EDGE := {"me": [20.0, 1.0], "blows": [[1.0, 16.0]]}


static func _row(extra: Dictionary) -> Dictionary:
	var r := EDGE.duplicate(true)
	r.merge(extra, true)
	return r


static func run_same_hit(t: TestCase) -> void:
	t.begin("QA-Brute-Delay · 实战推进：原段散后那一击，按同一击实际差额判发现（1 血、余量、耗尽、有甲、空甲、抵消、取消、算不准）")
	var big := _fight(_row({}), true)
	var f := _line(big, E.A_FOUND)
	t.eq([f.get("at"), f.get("delta"), f.get("lost"), f.get("shield")], [_fp(6.0), _fp(0.4), _fp(0.4), 0], "余量足：6 秒那一击多扣生命 0.4")
	var before6 := _dealt_before(big, 6.0)
	t.check(before6 > 0, "1～5 秒共打了 %s" % StatMath.to_float(before6))

	var one := _fight(_row({"foe_hp": StatMath.to_float(before6) + 1.0}), true)
	var n1 := _line(one, E.A_NO_EFFECT)
	t.eq([n1.get("at"), n1.get("why"), n1.get("lost"), n1.get("shield"), n1.get("amount")], [_fp(6.0), E.W_SAME, 0, 0, _fp(1.0)],
		"对手只剩 1 血：有没有暂存层都打死，同样只扣 1：不算")
	t.eq([_line(one, E.A_FOUND), String(_line(one, E.A_END).get("why")), int(one["winner"]), int(one["end"])], [{}, E.E_NO_HIT, 0, _fp(6.0)],
		"没有发现；6 秒对手倒下")

	var margin := _fight(_row({"foe_hp": StatMath.to_float(before6) + 20.2}), true)
	var fm := _line(margin, E.A_FOUND)
	t.eq([fm.get("at"), fm.get("lost"), fm.get("shield"), fm.get("amount")], [_fp(6.0), _fp(0.2), 0, _fp(20.2)],
		"剩 20.2：带暂存层打死（扣 20.2），去掉只扣 20：实际多扣 0.2，整击 20.2")

	var thick := _fight(_row({"foe_armor": 1000.0}), true)
	var ft := _line(thick, E.A_FOUND)
	t.eq([ft.get("at"), ft.get("lost"), ft.get("shield")], [_fp(6.0), 0, _fp(0.4)], "厚甲：整击进护甲，实际多扣护甲 0.4，生命不变")

	var bare := _fight(_row({"foe_armor": 30.0, "foe_drain": 30.0}), true)
	var fb := _line(bare, E.A_FOUND)
	t.eq([fb.get("at"), fb.get("lost"), fb.get("shield")], [_fp(6.0), _fp(0.4), 0], "空甲：全落生命，多扣生命 0.4")

	var thin_left := _fight(_row({"foe_armor": 1000.0}), true)
	var armor_before6 := 0
	for d in thin_left["dealt"]:
		if int(d[0]) < _fp(6.0):
			armor_before6 += int(d[2])
	var ran_out := _fight(_row({"foe_armor": 1000.0, "foe_drain": 1000.0 - StatMath.to_float(armor_before6) - 20.2}), true)
	var fr := _line(ran_out, E.A_FOUND)
	t.eq([fr.get("lost"), fr.get("shield")], [_fp(0.2), _fp(0.2)], "甲在这一击耗尽（剩 20.2）：多扣护甲 0.2、生命 0.2，合计 0.4 不重复算")

	var wall := _fight(_row({"foe_block": 25.0}), true)
	var nw := _line(wall, E.A_NO_EFFECT)
	t.eq([nw.get("at"), nw.get("why")], [_fp(6.0), E.W_NOTHING], "格挡 25：6 秒那一击 20.4 全被抵掉，什么也没扣，不算")
	var fw := _line(wall, E.A_FOUND)
	t.eq([fw.get("at"), fw.get("delta"), fw.get("lost"), fw.get("amount")], [_fp(7.0), _fp(0.6), _fp(0.6), _fp(5.6)],
		"7 秒那一击暴击 30.6，抵掉 25 剩 5.6；去掉暂存层是 30 剩 5：实际多扣 0.6")

	var gone := _fight(_row({"only": "fire"}), true)
	t.eq([String(_line(gone, E.A_NO_EFFECT).get("why")), _line(gone, E.A_FOUND)], [E.W_CANCELLED, {}], "只受火焰：这一击被取消，不算")

	var pain := _fight(_row({"foe_ids": {"god_brute_pain": 1}}), true)
	var np := _line(pain, E.A_NO_EFFECT)
	t.eq([np.get("at"), np.get("why"), np.get("delta"), _line(pain, E.A_FOUND)], [_fp(6.0), E.W_UNSURE, _fp(0.4), {}],
		"对手有痛觉残留：生命一部分之后才扣，差额算不准，只留计算值 +0.4，不算发现")

	for lang in ["zh", "en"]:
		UiText.lang = lang
		t.eq(W.really({"lost": _fp(0.2), "shield": _fp(0.2)}), W.tx("p_hp") % "0.2" + W.tx("p_and") + W.tx("p_armor") % "0.2", "%s：实际多扣写生命与护甲两项" % lang)
		t.eq(W.really({"lost": 0, "shield": _fp(0.4)}), W.tx("p_armor") % "0.4", "%s：只多扣护甲时只写护甲" % lang)
		t.eq(W.reckoned({"delta": 0, "armor": 4}), W.tx("p_bonus") % 4, "%s：只有破甲时写按层多削的百分比" % lang)
	UiText.lang = "zh"
#endregion


#region whose rage
static func run_dot_and_both(t: TestCase) -> void:
	t.begin("QA-Brute-Delay · 归属：敌方持续伤害得的一笔也拆；双方都有怒气时只拆自己的，对手的得层与出手不变；进入不重发获得")
	var dot := {"me": [20.0, 1.0], "bleed": [0.5, 16]}
	var hd := _fight(dot, true)
	var bd := _fight(dot, false)
	var sp := _line(hd, E.A_SPLIT)
	var g0: Array = (hd["gains"][0] as Array)[0] if not (hd["gains"][0] as Array).is_empty() else []
	t.eq([sp.get("src"), sp.get("t"), sp.get("n")], ["dot", _fp(1.5), int(g0[1]) if not g0.is_empty() else -1], "流血 0.5 秒挂上、1.5 秒第一跳：拆这一跳得的那一笔，来源写持续伤害")
	t.eq([hd["gains"], _lines(hd, E.A_SPLIT).size()], [bd["gains"], 1], "两场得层一样；只拆一笔")

	# my own hits must not change with the held stacks here (no per-stack damage on my side), so the foe's own gains can be
	# compared one by one between the two fights
	var both := _row({"ids": {}, "foe_ids": {"god_brute_damage": 1}})
	var hb := _fight(both, true)
	var bb := _fight(both, false)
	t.check(not (hb["gains"][1] as Array).is_empty(), "对手也在积怒气（%d 笔）" % (hb["gains"][1] as Array).size())
	t.eq(hb["gains"][1], bb["gains"][1], "对手的得层逐笔相同：压怒不碰对手那一份")
	var foe_hits_h: Array = []
	var foe_hits_b: Array = []
	for pair in [[hb, foe_hits_h], [bb, foe_hits_b]]:
		for raw in (pair[0] as Dictionary)["log"]:
			var e := raw as BattleEvent
			if e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"source_side", -1) == 1:
				(pair[1] as Array).append([e.time, e.get_int(&"raw")])
	t.eq(foe_hits_h, foe_hits_b, "对手打我的那一击原样")
	var sb := _line(hb, E.A_SPLIT)
	var mine0: Array = (hb["gains"][0] as Array)[0]
	t.eq([sb.get("t"), sb.get("src"), sb.get("n"), _lines(hb, E.A_SPLIT).size()], [_fp(1.0), "hit", int(mine0[1]), 1], "我拆的是自己 1 秒挨打那一笔")
	var sides := {}
	for raw in hb["log"]:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == C.KEY:
			sides[e.side] = true
	t.eq(sides.keys(), [0], "压怒的记录只在我这一侧")
	var at_enter := 0
	for g in hb["gains"][0]:
		if int(g[0]) == _fp(3.0):
			at_enter += 1
	t.eq([hb["gains"][0], at_enter], [bb["gains"][0], 0], "我的得层两场相同；3 秒进入时没有新的获得")
#endregion


#region hatred and the beat
static func run_hate(t: TestCase) -> void:
	t.begin("QA-Brute-Delay · 恨意：持续伤害每跳不计上限的 +1 不占本战那一笔；之后真实受伤 8 层才拆")
	var ids := {"god_brute_damage": 1, "god_brute_hate": 1, "god_brute_hate_up": 1}
	var row := {"me": [20.0, 1.0], "ids": ids, "bleed": [0.5, 1], "blows": [[2.0, 16.0]]}
	var h := _fight(row, true)
	var skip := _line(h, E.A_SKIP)
	t.eq([skip.get("t"), skip.get("n"), skip.get("why")], [_fp(1.5), 1, C.G_HATE], "1.5 秒流血一跳：恨意 +1，写「不封顶」而不是「只有 1 层」")
	var sp := _line(h, E.A_SPLIT)
	t.eq([sp.get("t"), sp.get("n"), sp.get("now"), sp.get("later"), sp.get("src")], [_fp(2.0), 8, 4, 4, "hit"], "2 秒挨打 8 层：这一笔才拆 4 / 4")
	var plain := _fight({"me": [20.0, 1.0], "bleed": [0.5, 1], "blows": [[2.0, 16.0]]}, true)
	t.eq([_lines(plain, E.A_SKIP).size(), _line(plain, E.A_SPLIT).get("t")], [0, _fp(2.0)], "对照：没有恨意时 1.5 秒那一跳不足一层，不写；同样 2 秒拆")
	t.eq(h["gains"], _fight(row, false)["gains"], "两场得层相同（恨意那一层不算获得行）")


static func run_off_beat(t: TestCase) -> void:
	t.begin("QA-Brute-Delay · 不在节拍上：1.1 秒得层，应到 3.1、实到 3.2（首个原节拍），到期按 7.1 算不顺延；提前战终")
	var row := {"me": [20.0, 1.0], "blows": [[1.1, 16.0]]}
	var h := _fight(row, true)
	var b := _fight(row, false)
	var sp := _line(h, E.A_SPLIT)
	t.eq([sp.get("t"), sp.get("due"), sp.get("end"), sp.get("now_end")], [_fp(1.1), _fp(3.1), _fp(7.1), _fp(5.1)], "拆：应到 3.1，到期 7.1，即时那部分 5.1")
	var en := _line(h, E.A_ENTER)
	t.eq([en.get("t"), en.get("due"), en.get("end"), en.get("late")], [_fp(3.2), _fp(3.1), _fp(7.1), _fp(0.1)], "3.2 秒节拍进入，晚 0.1，到期仍是 7.1")
	t.eq([b["stacks"], h["stacks"]],
		[[[_fp(1.0), 0], [_fp(2.0), 8], [_fp(3.0), 8], [_fp(4.0), 8], [_fp(5.0), 8], [_fp(6.0), 0], [_fp(7.0), 0], [_fp(8.0), 0]],
		 [[_fp(1.0), 0], [_fp(2.0), 4], [_fp(3.0), 4], [_fp(4.0), 8], [_fp(5.0), 8], [_fp(6.0), 4], [_fp(7.0), 4], [_fp(8.0), 0]]],
		"每秒一击：3 秒还没进；5 秒原段还在（5.2 拍才散）；7 秒暂存还在（7.2 拍才散）")
	t.eq(h["gains"], b["gains"], "得层相同")

	var early := _fight({"me": [20.0, 1.0], "blows": [[1.1, 16.0]], "seconds": 3.15}, true)
	t.eq([_line(early, E.A_ENTER), String(_line(early, E.A_LAPSE).get("why")), int(_line(early, E.A_LAPSE).get("later", -1))], [{}, C.L_END, 4],
		"3.15 秒结束：过了应到 3.1，可下一拍 3.2 还没到：没进入，作废 4 层")

	# a clock that is not on the beat either (4.1 s): the held part's end is the gain's own (3.15 + 4.1 = 7.25), not entry + T
	var odd := _fight({"me": [20.0, 2.45], "blows": [[1.05, 16.0]], "dur": 4.1}, true)
	var so := _line(odd, E.A_SPLIT)
	t.eq([so.get("due"), so.get("end"), _line(odd, E.A_ENTER).get("t")], [_fp(3.1), _fp(7.2), _fp(3.2)], "怒气 4.1 秒：1.05 得层，应到 3.1、实到 3.2，到期 7.2")
	t.eq(odd["stacks"], [[_fp(2.45), 4], [_fp(4.9), 8], [_fp(7.35), 0]], "7.35 秒那一击暂存已散（7.2 拍）；若按进入算到 7.3 会留到 7.4 拍")
#endregion
