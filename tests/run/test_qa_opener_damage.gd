## QA-Faithless-Choice · P07-L2-03 伤害覆盖补充（acceptance.md#opener-rules 第 3～6 条）：二线演练只用了物理武器，没有单列敌方反击与反伤。
## 这里用真实 [BattleSim] 补非物理、有倍率和防御的首击，以及反击、反伤、付生命、全挡、护甲吸尽各一场：
## - 第 3 条：先手 3/6/9、假退 12/20 加到同一命中的原始伤害，沿用原类型、倍率与防御；不绕过格挡，不另起伤害事件。
## - 第 4 条：实际掉血才断先手（直接、反应、付生命都算）；全挡、护甲吸尽、只付耐力不断。
## - 第 6 条：认对方攻击途径的首次直接攻击，含按攻击结算的反击；反伤、付血不能触发假退。先手与假退各判各的。
## 我方是安德烈乌斯本人的数（[method P07AndreusOpenerPractice.baseline_of]），武器是短剑的借数副本；对方的反击件、反伤件也是短剑副本改了扳机。
extends RefCounted

const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const E := preload("res://core/run/faith/p07_andreus_opener_effect.gd")
const P := preload("res://core/run/faith/p07_andreus_opener_practice.gd")
const W := preload("res://ui/game/p07_andreus_opener_window.gd")

const SECONDS := 8.0
const FOE_HP := 500.0


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


## 短剑借数副本：{dmg, cd, cost, type（伤害类型）, hp_cost（改成付生命）, self_hit（出手时先以效果途径伤自己这么多，再打对方）,
## self_attack（同上，但走攻击途径）, self_only（这件只打自己，攻击途径）}
static func _weapon(nums: Dictionary) -> ItemDef:
	var d := P.borrowed(P.BORROW, {"dmg": float(nums.get("dmg", 10.0)), "cd": float(nums.get("cd", 1.0)), "cost": float(nums.get("cost", 5.0))})
	for r in d.combat.rules:
		var rr := r as AbilityRule
		if nums.has("type"):
			var fx: Array[CombatEffect] = []
			for f in rr.effects:
				if f is DealDamage:
					var dd := (f as DealDamage).duplicate() as DealDamage
					dd.damage_type = StringName(String(nums["type"]))
					fx.append(dd)
				else:
					fx.append(f as CombatEffect)
			rr.effects = fx
		if nums.has("hp_cost"):
			var costs: Array[Cost] = []
			for c in rr.costs:
				if c is ResourceCost:
					var cc := (c as ResourceCost).duplicate() as ResourceCost
					cc.resource_key = BattleStats.RES_HP
					cc.amount = float(nums["hp_cost"])
					cc.amount_stat = &""
					costs.append(cc)
				else:
					costs.append(c as Cost)
			rr.costs = costs
		if nums.has("self_hit"):
			var hurt := DealDamage.new()
			hurt.target = CombatEffect.Target.SELF
			hurt.damage_stat = &""
			hurt.amount = float(nums["self_hit"])
			hurt.direct_override = 0     # 效果途径（不是攻击）：不算一次命中
			var fx: Array[CombatEffect] = [hurt]
			fx.append_array(rr.effects)
			rr.effects = fx
		if nums.has("self_attack"):
			var hit_me := DealDamage.new()
			hit_me.target = CombatEffect.Target.SELF
			hit_me.damage_stat = &""
			hit_me.amount = float(nums["self_attack"])
			hit_me.direct_override = 1     # 攻击途径：hunt-route-target 要对照的那种
			var fx2: Array[CombatEffect] = [hit_me]
			fx2.append_array(rr.effects)
			rr.effects = fx2
		if bool(nums.get("self_only", false)):
			var only: Array[CombatEffect] = []
			for f in rr.effects:
				if f is DealDamage:
					var dd := (f as DealDamage).duplicate() as DealDamage
					dd.target = CombatEffect.Target.SELF
					dd.direct_override = 1
					only.append(dd)
				else:
					only.append(f as CombatEffect)
			rr.effects = only
	return d


## 挨了敌方攻击就回一下的件（按攻击结算的反击：道具规则、连带出手）
static func _counter(dmg: float) -> ItemDef:
	var d := P.borrowed(P.BORROW, {"dmg": dmg, "cd": 1.0, "cost": 0.0})
	var r := d.combat.rules[0] as AbilityRule
	var trig := OnDamage.new()
	trig.direction = DamageTrigger.Direction.TAKEN
	trig.source_filter = DamageTrigger.SourceFilter.ENEMY
	trig.route_filter = DamageTrigger.RouteFilter.ATTACK
	r.trigger = trig
	r.cadence = Always.new()
	r.costs = [] as Array[Cost]
	return d


## 挨打前把固定 [param flat] 弹回去的件（反伤：效果途径、reflect 类型）
static func _thorns(flat: float) -> ItemDef:
	var d := P.borrowed(P.BORROW, {"dmg": 1.0, "cd": 1.0, "cost": 0.0})
	var r := d.combat.rules[0] as AbilityRule
	var trig := OnBeforeDamage.new()
	trig.direction = DamageTrigger.Direction.TAKEN
	trig.source_filter = DamageTrigger.SourceFilter.ENEMY
	trig.route_filter = DamageTrigger.RouteFilter.ATTACK
	r.trigger = trig
	r.cadence = Always.new()
	r.costs = [] as Array[Cost]
	var fx := ReflectDamage.new()
	fx.percent = 0
	fx.flat = flat
	r.effects = [fx] as Array[CombatEffect]
	return d


## 开战时改一条轴
static func _axis(axis: StringName, delta: int, target: CombatEffect.Target) -> AbilityRule:
	var fx := ShiftAxis.new()
	fx.axis = axis
	fx.delta = delta
	fx.target = target
	var rule := AbilityRule.new()
	rule.trigger = OnBattleStart.new()
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


## 一方：[param items] = [[key, ItemDef], ...]；[param stats] 写进底子；[param rules] 单位规则；[param opener] = {prep, rush, feint}（武器写 key）
static func _side(items: Array, base: CombatantBaseline, stats: Dictionary, rules: Array, opener: Dictionary, uid_base: int) -> Dictionary:
	return P._guarded(func() -> Dictionary:
		var b := GridInventory.new(Vector2i(8, 6), 1, false)
		var uids := {}
		var i := 0
		for row in items:
			var inst := ItemInstance.create(row[1] as ItemDef)
			b.place(inst, Vector2i(i * 2, 0), 0)
			uids[String(row[0])] = inst.uid
			i += 1
		for k in stats:
			base.base_stats[k] = stats[k]
		var all: Array[AbilityRule] = []
		for r in rules:
			all.append(r as AbilityRule)
		if not opener.is_empty():
			var rule := E.rule_for(bool(opener.get("prep", false)), int(uids.get(String(opener.get("rush", "")), 0)), int(uids.get(String(opener.get("feint", "")), 0)))
			if rule != null:
				all.append(rule)
		return {"spec": BattleCompiler.compile_board(b, base, [] as Array[StatModifier], all), "uids": uids}, uid_base) as Dictionary


## 打一场：mine / foe = {items, stats, rules, opener}。返回 [method P07AndreusOpenerPractice.read] 的结果，另加 dmg（对方挨的每一包：{t, uid_key, type, raw, amount, absorbed, block, aegis, route}）
static func _fight(mine: Dictionary, foe: Dictionary) -> Dictionary:
	var me := _side(mine.get("items", []), P.baseline_of({}), mine.get("stats", {}), mine.get("rules", []), mine.get("opener", {}), P.UID_BASE)
	var them := _side(foe.get("items", []), CombatantBaseline.with_hp(FOE_HP), foe.get("stats", {}), foe.get("rules", []), {}, P.FOE_UID_BASE)
	var rng := RandomNumberGenerator.new()
	rng.seed = P.SEED
	var foe_spec := them["spec"] as CombatantSpec
	var res := BattleSim.run(me["spec"] as CombatantSpec, foe_spec, rng, SECONDS)
	var out := P.read(res, me["uids"], them["uids"], foe_spec.max_hp, foe_spec.max_hp)
	var keys := {}
	for k in me["uids"]:
		keys[int(me["uids"][k])] = String(k)
	var dmg: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"source_side", -1) == 0:
			dmg.append({"t": e.time, "key": String(keys.get(e.get_int(&"uid"), "?")), "type": String(e.payload.get("type", "")),
				"raw": e.get_int(&"raw"), "amount": e.get_int(&"amount"), "absorbed": e.get_int(&"absorbed"), "block": e.get_int(&"block"),
				"aegis": e.get_int(&"aegis"), "route": e.get_int(&"route")})
	out["dmg"] = dmg
	return out


## [param out] 里 [param key] 打出的第 [param n] 包（{} = 没有）
static func _nth(out: Dictionary, key: String, n: int = 0) -> Dictionary:
	var seen := 0
	for d in out["dmg"]:
		if String((d as Dictionary)["key"]) == key:
			if seen == n:
				return d
			seen += 1
	return {}


## 同一刻 [param key] 打出几包
static func _count_at(out: Dictionary, key: String, t: int) -> int:
	var n := 0
	for d in out["dmg"]:
		if String((d as Dictionary)["key"]) == key and int((d as Dictionary)["t"]) == t:
			n += 1
	return n


static func _feint_me(b: Dictionary, stats: Dictionary = {}, b_first: bool = false) -> Dictionary:
	var a := ["a", _weapon({"dmg": 10.0, "cd": 2.4})]
	var bb := ["b", _weapon(b)]
	return {"items": [bb, a] if b_first else [a, bb], "stats": stats, "opener": {"prep": true, "feint": "a"}}


## 对方：6 秒才出手的一件，外加 [param extra]
static func _late_foe(extra: Array = []) -> Dictionary:
	var items: Array = [["e1", _weapon({"dmg": 15.0, "cd": 6.0})]]
	items.append_array(extra)
	return {"items": items}


## 第 3 条：非物理、有倍率和防御的首击，加值进原始伤害，只结算一次
static func run_bonus_raw(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · L2-03 第 3 条：火焰首击（对方易伤、护甲）与物理首击（对方格挡），先手 +3、假退超时 +12 都等于原伤加那么多的一下：同类型、同一包、同样吃易伤和防御")
	var vul: Array = [_axis(StatAxes.DAMAGE_TAKEN, 2, CombatEffect.Target.OPPONENT)]
	var armored := {"items": [["e1", _weapon({"dmg": 15.0, "cd": 6.0})]], "stats": {"max_armor": 4.0}}
	var on := _fight({"items": [["a", _weapon({"dmg": 10.0, "type": "fire"})]], "rules": vul, "opener": {"prep": true}}, armored)
	var ref := _fight({"items": [["a", _weapon({"dmg": 13.0, "type": "fire"})]], "rules": vul}, armored)
	var h := _nth(on, "a")
	var r := _nth(ref, "a")
	t.eq([h.get("type"), int(h.get("t", -1))], ["fire", _fp(1.0)], "火焰短剑 1 秒第一下，类型仍是火焰")
	t.eq(int(P.line(on, E.A_PREP).get("bonus", 0)), 3, "先手第一下 +3")
	t.eq([int(h["raw"]), int(h["amount"]), int(h["absorbed"])], [int(r["raw"]), int(r["amount"]), int(r["absorbed"])], "和原伤 13 的那一下一样：原始 13，易伤 +10% 后护甲吃 4、掉 10.3")
	t.eq([int(h["absorbed"]), int(h["amount"])], [_fp(4.0), _fp(10.3)], "数值：护甲 4，生命 10.3")
	t.eq(_count_at(on, "a", _fp(1.0)), 1, "这一下只有一包伤害，没有另起一包")

	var feint := _fight({"items": [["a", _weapon({"dmg": 10.0, "cd": 2.4, "type": "fire"})]], "rules": vul, "opener": {"prep": true, "feint": "a"}}, armored)
	var ref25 := _fight({"items": [["a", _weapon({"dmg": 25.0, "cd": 2.4, "type": "fire"})]], "rules": vul}, armored)
	var fh := _nth(feint, "a")
	var fr := _nth(ref25, "a")
	t.eq([P.line(feint, E.A_HIT).get("by"), int(P.line(feint, E.A_HIT).get("bonus", 0)), int(fh.get("t", -1))], [E.BY_TIME, 12, _fp(3.0)], "没人来打：3 秒超时出手 +12")
	t.eq([fh.get("type"), int(fh["raw"]), int(fh["amount"]), int(fh["absorbed"])], [fr.get("type"), int(fr["raw"]), int(fr["amount"]), int(fr["absorbed"])],
		"10 + 12 + 3 = 25：和原伤 25 的火焰那一下一样吃易伤与护甲")
	t.eq(_count_at(feint, "a", _fp(3.0)), 1, "假退加伤也在同一包里")

	var blocking := {"items": [["e1", _weapon({"dmg": 15.0, "cd": 6.0})]], "rules": [_axis(StatAxes.BLOCK, 5, CombatEffect.Target.SELF)]}
	var pb := _fight({"items": [["a", _weapon({"dmg": 10.0})]], "opener": {"prep": true}}, blocking)
	var rb := _fight({"items": [["a", _weapon({"dmg": 13.0})]]}, blocking)
	var ph := _nth(pb, "a")
	var rh := _nth(rb, "a")
	t.eq([int(ph["raw"]), int(ph["block"]), int(ph["amount"])], [int(rh["raw"]), int(rh["block"]), int(rh["amount"])], "物理 10 + 3 对格挡 5：和原伤 13 一样挡 5、掉 8，不绕过格挡")
	t.eq([int(ph["block"]), int(ph["amount"])], [_fp(5.0), _fp(8.0)], "数值：挡 5，掉 8")

	# damage-labels 裁定 A：牌面固定点数在武器与攻方增伤之后加入，再一起过守方倍率与防御
	var blaze: Array = vul.duplicate()
	blaze.append(_axis(StatAxes.FIRE_DAMAGE, 5, CombatEffect.Target.SELF))
	var bon := _fight({"items": [["a", _weapon({"dmg": 10.0, "type": "fire"})]], "rules": blaze, "opener": {"prep": true}}, armored)
	var bref := _fight({"items": [["a", _weapon({"dmg": 13.0, "type": "fire"})]], "rules": blaze}, armored)
	t.eq([int(_nth(bon, "a")["raw"]), int(_nth(bref, "a")["raw"])], [_fp(14.5), _fp(14.95)], "裁定 A：【炽烈】15% 只放大原伤 10，+3 在其后加入：守方前 14.5（原伤 13 是 14.95）")
	var bh := _nth(bon, "a")
	t.eq([int(bh["absorbed"]), int(bh["amount"])], [_fp(4.0), _fp(11.95)], "之后照常过易伤 +10% 与护甲 4：掉 11.95")


## 第 4、6 条：反击按攻击途径能放出假退；掉没掉血定 +12 / +20；先手只看实际掉血，两者各判各的
static func run_counter(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · L2-03 第 4、6 条：第二件 0.5 秒打中招来反击；反击见血 +12 且先手中断，被护甲吸尽或被格挡全挡 +20 且先手不断")
	var counter := [["c1", _counter(6.0)]]
	var hurt := _fight(_feint_me({"dmg": 4.0, "cd": 0.5, "cost": 2.0}), _late_foe(counter))
	var go := P.line(hurt, E.A_GO)
	t.eq([go.get("by"), int(go.get("t", -1)), go.get("safe"), int(go.get("amount", -1)), int(go.get("src_uid", 0))],
		[E.BY_HIT, _fp(0.5), false, _fp(6.0), int(hurt["foe_uids"]["c1"])], "反击（按攻击结算）是对方的首次直接攻击：0.5 秒放手，掉了 6")
	t.eq([int(P.line(hurt, E.A_HIT).get("bonus", 0)), int(_nth(hurt, "a")["raw"])], [12, _fp(22.0)], "见血：+12，10 + 12 = 22（先手已断，不再 +6）")
	var he := P.line(hurt, E.A_PREP_END)
	t.eq([he.get("why"), int(he.get("t", -1)), int(he.get("used", -1))], [E.E_HIT, _fp(0.5), 1], "同一下反击让先手中断：第二件那一下用了 +3")
	t.eq(int(_nth(hurt, "b")["raw"]), _fp(7.0), "第二件 4 + 3")

	var soak := _fight(_feint_me({"dmg": 4.0, "cd": 0.5, "cost": 2.0}, {"max_armor": 10.0}), _late_foe(counter))
	var sg := P.line(soak, E.A_GO)
	t.eq([sg.get("by"), sg.get("safe"), int(sg.get("amount", -1)), int(sg.get("absorbed", -1))], [E.BY_HIT, true, 0, _fp(6.0)], "护甲吸尽反击：放手，记未掉血")
	t.eq([int(P.line(soak, E.A_HIT).get("bonus", 0)), int(_nth(soak, "a")["raw"])], [20, _fp(36.0)], "+20，先手不断：10 + 20 + 6 = 36")
	var se := P.line(soak, E.A_PREP_END)
	t.eq([se.get("why"), int(se.get("used", -1)), int(se.get("amount", -1))], [E.E_HIT, 2, _fp(2.0)], "护甲吸尽那下没断先手；第二次反击只剩 4 护甲，掉 2 才断")

	var guard := _fight({"items": _feint_me({"dmg": 4.0, "cd": 0.5, "cost": 2.0})["items"], "rules": [_axis(StatAxes.BLOCK, 8, CombatEffect.Target.SELF)],
		"opener": {"prep": true, "feint": "a"}}, _late_foe(counter))
	var gg := P.line(guard, E.A_GO)
	t.eq([gg.get("safe"), int(gg.get("blocked", -1)), int(P.line(guard, E.A_HIT).get("bonus", 0))], [true, _fp(6.0), 20], "格挡 8 全挡反击：+20")
	var ge := P.line(guard, E.A_PREP_END)
	t.eq([ge.get("why"), int(ge.get("used", -1))], [E.E_DONE, 3], "全挡不断先手：三次都用上")


## 第 4、6 条：反伤、付生命都断先手，但都不能放出假退
static func run_reflect_and_cost(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · L2-03 第 4、6 条：反伤见血断先手但不放假退（3 秒超时 +12）；第二件用生命付代价断先手，假退仍等敌方攻击；只付耐力不断")
	var thorn := _fight(_feint_me({"dmg": 4.0, "cd": 0.5, "cost": 2.0}), _late_foe([["r1", _thorns(5.0)]]))
	var te := P.line(thorn, E.A_PREP_END)
	t.eq([te.get("why"), int(te.get("t", -1)), int(te.get("amount", -1))], [E.E_OTHER, _fp(0.5), _fp(5.0)], "0.5 秒反伤 5：先手中断（反应伤害）")
	t.check(int(te.get("route", 0)) != DamagePacket.Route.ATTACK, "反伤不是攻击途径")
	t.check(P.line(thorn, E.A_GO).is_empty(), "反伤不能放出假退")
	var th := P.line(thorn, E.A_HIT)
	t.eq([th.get("by"), int(th.get("bonus", 0)), int(thorn["first"]["a"])], [E.BY_TIME, 12, _fp(3.0)], "一直等到 3 秒超时：+12")

	var paid := _fight(_feint_me({"dmg": 4.0, "cd": 0.5, "hp_cost": 3.0}), {"items": [["e1", _weapon({"dmg": 15.0, "cd": 1.2})]]})
	var pe := P.line(paid, E.A_PREP_END)
	t.eq([int(pe.get("t", -1)), int(pe.get("used", -1)), int(pe.get("amount", -1))], [_fp(0.5), 0, _fp(3.0)], "0.5 秒付 3 生命：先手中断，一次没用")
	t.eq(String(pe.get("why", "")), E.E_COST, "扣血当刻就认得出是支付（不等后到的事件）")
	t.eq(P.lines(paid, E.A_PREP_END).size(), 1, "只中断一次，不重复提示")
	t.eq([P.lines(paid, E.A_PREP).size(), int(_nth(paid, "b")["raw"])], [0, _fp(4.0)], "付了生命之后的那一下不加")
	var pg := P.line(paid, E.A_GO)
	t.eq([int(pg.get("t", -1)), int(pg.get("src_uid", 0)), pg.get("safe")], [_fp(1.2), int(paid["foe_uids"]["e1"]), false], "付生命不放假退：等到 1.2 秒敌方首击")
	t.eq(int(P.line(paid, E.A_HIT).get("bonus", 0)), 12, "那一下见血：+12")

	var stam := _fight(_feint_me({"dmg": 4.0, "cd": 0.5, "cost": 2.0}), {"items": [["e1", _weapon({"dmg": 15.0, "cd": 1.2})]]})
	var bonus: Array = []
	for l in P.lines(stam, E.A_PREP):
		bonus.append([int(l["t"]), int(l["bonus"])])
	t.eq(bonus, [[_fp(0.5), 3], [_fp(1.0), 6]], "只付耐力：先手照常 +3、+6")
	t.eq([P.line(stam, E.A_PREP_END).get("why"), int(P.line(stam, E.A_PREP_END).get("t", -1))], [E.E_HIT, _fp(1.2)], "到 1.2 秒挨打才断")


## 第 5 条：恰好 3 秒先走超时 +12，不二次触发 —— 同一刻排在假退之前的另一件引来反击，也不算「等到了」
static func run_edge_3s(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · L2-03 第 5 条：第二件也在 3 秒出手并招来反击——不论它排在假退前后、反击见血与否，都按超时 +12，不再放手")
	var counter := [["c1", _counter(6.0)]]
	for b_first in [false, true]:
		for stats in [{}, {"max_armor": 10.0}]:
			var tag := "%s，%s" % ["第二件排在前" if b_first else "假退排在前", "反击被护甲吸尽" if not stats.is_empty() else "反击见血"]
			var out := _fight(_feint_me({"dmg": 4.0, "cd": 3.0, "cost": 2.0}, stats, b_first), _late_foe(counter))
			var hit := P.line(out, E.A_HIT)
			t.eq([hit.get("by"), int(hit.get("bonus", 0)), int(out["first"]["a"])], [E.BY_TIME, 12, _fp(3.0)], "%s：3 秒超时出手 +12" % tag)
			t.check(P.line(out, E.A_GO).is_empty(), "%s：3 秒那一下反击不放手" % tag)
			t.eq(P.lines(out, E.A_HIT).size(), 1, "%s：假退只加一次" % tag)


## damage-labels「付生命」：扣血当刻中断，能确定是支付写「支付生命，先手中断」；只有生命差（同一下先打了自己）写「生命减少，先手中断」
static func run_paid_or_lost(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · damage-labels：付生命当刻中断并写「支付生命」；同一下先伤到自己只看得出生命差，写「生命减少」，不猜来源、不重复")
	var lost := _fight(_feint_me({"dmg": 4.0, "cd": 0.5, "cost": 2.0, "self_hit": 2.0}), {"items": [["e1", _weapon({"dmg": 15.0, "cd": 1.2})]]})
	var le := P.line(lost, E.A_PREP_END)
	t.eq([le.get("why"), int(le.get("t", -1)), int(le.get("amount", -1)), int(le.get("used", -1))], [E.E_SEEN, _fp(0.5), _fp(2.0), 0],
		"第二件出手先伤自己 2 再打：受伤前只看得出少了 2，记生命减少")
	t.eq(P.lines(lost, E.A_PREP_END).size(), 1, "后到的伤害事件不再提示")
	t.eq(P.lines(lost, E.A_PREP).size(), 0, "那一下不加")
	var paid := _fight(_feint_me({"dmg": 4.0, "cd": 0.5, "hp_cost": 3.0}), {"items": [["e1", _weapon({"dmg": 15.0, "cd": 1.2})]]})
	var w = W.new()
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var p_text: String = w._line(_as_line(P.line(paid, E.A_PREP_END)))
		var l_text: String = w._line(_as_line(le))
		t.eq([p_text, l_text], [W.tx("l_prep_paid") % [W.secs(_fp(0.5)), 3], W.tx("l_prep_lost") % [W.secs(_fp(0.5)), 3]], "%s：演练写法" % lang)
	UiText.lang = "zh"
	t.check(String(w._line(_as_line(P.line(paid, E.A_PREP_END)))).contains("支付生命，先手中断") and String(w._line(_as_line(le))).contains("生命减少，先手中断"), "中文用裁定原句")
	UiText.lang = "en"
	t.check(String(w._line(_as_line(P.line(paid, E.A_PREP_END)))).contains("Health spent. First Strike interrupted.") and String(w._line(_as_line(le))).contains("Health lost. First Strike interrupted."), "英文用裁定原句")
	UiText.lang = was
	w.free()


## 一条开场记录当作演练时间线的一行
static func _as_line(l: Dictionary) -> Dictionary:
	var o := l.duplicate()
	o["what"] = "line"
	return o


## 我方挨的、我方自己打的那几包（自伤）
static func _self_hits(out: Dictionary) -> Array:
	return (out["taken"] as Array).filter(func(h: Dictionary) -> bool: return int(h["src"]) == 0)


## hunt-route-target：先手与佯退只给该次自主出手打到对手的有效命中；自伤不加伤、不占位置，实扣仍断先手，不放佯退
static func run_self_hit(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · hunt-route-target：同一下先用攻击打自己再打对手——自伤不拿加值、不占对敌首段；自伤全挡先手不断、实扣即断；只打到自己时佯退加值作废，不挪到下一次")
	var foe_hit := {"items": [["e1", _weapon({"dmg": 15.0, "cd": 1.2})]]}
	var guard := _fight({"items": _feint_me({"dmg": 4.0, "cd": 0.5, "cost": 2.0, "self_attack": 2.0})["items"],
		"rules": [_axis(StatAxes.BLOCK, 8, CombatEffect.Target.SELF)], "opener": {"prep": true, "feint": "a"}}, foe_hit)
	var gs := _self_hits(guard)
	t.check(not gs.is_empty() and int(gs[0]["t"]) == _fp(0.5) and int(gs[0]["raw"]) == _fp(2.0) and int(gs[0]["block"]) == _fp(2.0) and int(gs[0]["amount"]) == 0,
		"0.5 秒自伤 2 走攻击途径、被格挡全挡，原始仍是 2（没加先手）")
	var gp := P.line(guard, E.A_PREP)
	t.eq([int(gp.get("uid", 0)), int(gp.get("bonus", 0)), int(gp.get("t", -1)), int(_nth(guard, "b")["raw"])], [int(guard["uids"]["b"]), 3, _fp(0.5), _fp(7.0)], "对敌那一段照拿先手 +3（4 + 3）")
	t.check(P.line(guard, E.A_PREP_END).is_empty() or int(P.line(guard, E.A_PREP_END)["t"]) > _fp(0.5), "自伤全挡：先手不断")
	t.check(P.line(guard, E.A_GO).is_empty() or int(P.line(guard, E.A_GO)["t"]) == _fp(1.2), "自伤不是对手攻击：不放佯退（等到 1.2 秒敌方首击）")

	var hurt := _fight(_feint_me({"dmg": 4.0, "cd": 0.5, "cost": 2.0, "self_attack": 2.0}), foe_hit)
	var he := P.line(hurt, E.A_PREP_END)
	t.eq([he.get("why"), int(he.get("t", -1)), int(he.get("amount", -1)), int(he.get("used", -1))], [E.E_SEEN, _fp(0.5), _fp(2.0), 0], "自伤实扣 2：对敌那一段之前就断（生命减少），一次没用")
	t.eq([P.lines(hurt, E.A_PREP).size(), int(_nth(hurt, "b")["raw"]), int(_self_hits(hurt)[0]["raw"])], [0, _fp(4.0), _fp(2.0)], "对敌段无先手，自伤也没加")
	t.eq(P.lines(hurt, E.A_PREP_END).size(), 1, "后到的自伤事件不再提示")
	t.eq(int(P.line(hurt, E.A_GO).get("t", -1)), _fp(1.2), "自伤不放佯退：等到 1.2 秒敌方首击")

	var feint := _fight(_feint_me({"dmg": 4.0, "cd": 9.0, "cost": 2.0}).merged({"items": [["a", _weapon({"dmg": 10.0, "cd": 2.4, "self_attack": 2.0})]]}, true), _late_foe())
	var fh := P.lines(feint, E.A_HIT)
	t.eq([fh.size(), fh[0].get("by") if not fh.is_empty() else "", int(fh[0].get("bonus", 0)) if not fh.is_empty() else 0], [1, E.BY_TIME, 12], "佯退那件 3 秒超时出手：只加一次 +12")
	t.eq([int(_nth(feint, "a")["raw"]), int(_self_hits(feint)[0]["raw"])], [_fp(22.0), _fp(2.0)], "+12 落在对敌那一段（10 + 12），自伤那一下仍是 2")
	t.check(P.line(feint, E.A_GO).is_empty(), "自伤不放手")

	var only := _fight(_feint_me({"dmg": 4.0, "cd": 9.0, "cost": 2.0}).merged({"items": [["a", _weapon({"dmg": 10.0, "cd": 2.4, "self_only": true})]]}, true), _late_foe())
	var of := P.line(only, E.A_FAIL)
	t.eq([of.get("why"), of.get("by"), int(of.get("t", -1))], [E.F_NO_HIT, E.BY_TIME, _fp(3.0)], "这件只打到自己：3 秒那次没有对敌命中，佯退加值作废")
	t.eq([P.lines(only, E.A_HIT).size(), P.lines(only, E.A_GO).size()], [0, 0], "没有加值，也没有被自己放手")
	var later: Array = _self_hits(only).filter(func(h: Dictionary) -> bool: return int(h["t"]) > _fp(3.0))
	t.check(not later.is_empty() and int(later[0]["raw"]) == _fp(10.0), "下一次出手原样 10，作废的加值不挪过去")

