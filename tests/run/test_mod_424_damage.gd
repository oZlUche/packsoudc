extends RefCounted
## MOD-424：伤害前后事件的方向与来源筛选。构造项（手写事件载荷，独立判定对宿主 matches）与实战（内部日志，独立判定对实际发动）分列。
## 不重算伤害，不派发。

const K := preload("res://core/run/mod_424/mod424_keys.gd")
const D := preload("res://core/run/mod_424/mod424_damage.gd")
const R := DamagePacket.Route


#region 构造
static func _gain() -> ChangeResource:
	var e := ChangeResource.new()
	e.resource_key = BattleStats.RES_STAMINA
	e.amount = 1.0
	return e


static func _rule(before: bool, dir: int = DamageTrigger.Direction.TAKEN, route: int = DamageTrigger.RouteFilter.DEFAULT,
		src: int = DamageTrigger.SourceFilter.ANY, type: StringName = &"", extra: Dictionary = {}) -> AbilityRule:
	var trig: DamageTrigger = null
	if before:
		trig = OnBeforeDamage.new()
	else:
		trig = OnDamage.new()
	trig.direction = dir as DamageTrigger.Direction
	trig.route_filter = route as DamageTrigger.RouteFilter
	trig.source_filter = src as DamageTrigger.SourceFilter
	trig.damage_type = type
	for k in extra:
		trig.set(k, extra[k])
	var r := AbilityRule.new()
	r.trigger = trig
	r.cadence = Always.new()
	r.effects.assign([_gain()])
	return r


static func _ev(after: bool, victim: int, payload: Dictionary) -> BattleEvent:
	var p := {"type": "physical", "amount": StatMath.from_float(5.0), "provokes": true}
	p.merge(payload, true)
	return BattleEvent.make(BattleEvent.DAMAGE if after else BattleEvent.BEFORE_DAMAGE, 0, victim, p)


static func _ctx() -> BattleContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(100.0)
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(100.0)
	return BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)


## [[why, host], ...]；顺带断言独立与宿主一致
static func _whys(t: TestCase, ev: BattleEvent, rules: Array, tag: String) -> Array:
	var rows := D.judge(_ctx(), ev, rules)
	var bad := rows.filter(func(r: Dictionary) -> bool: return r["expect"] != r["host"])
	t.eq(bad, [], "%s：独立判定与宿主一致" % tag)
	return rows.map(func(r: Dictionary) -> String: return r["why"])
#endregion


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-424 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var ctx := _ctx()
	ctx.trace = BattleTrace.new()
	t.eq(D.detail(ctx, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(D.detail(ctx)["rows"], [], "缺键：照常出表（空战斗无行）")


static func run_self_hit(t: TestCase) -> void:
	t.begin("MOD-424 · 己方自伤（效果途径）：默认只认攻击挡下；造成方向打到自己不算")
	var ev := _ev(true, 0, {"source_side": 0, "uid": 0, "route": R.EFFECT})
	t.eq(_whys(t, ev, [[0, 1, _rule(false)], [0, 1, _rule(false, 0, DamageTrigger.RouteFilter.ANY)],
		[0, 1, _rule(false, DamageTrigger.Direction.DEALT, DamageTrigger.RouteFilter.ANY)],
		[0, 1, _rule(false, 0, DamageTrigger.RouteFilter.ANY, DamageTrigger.SourceFilter.SELF)], [0, 1, _rule(true)]], "自伤"),
		["route", "ok", "self_hit", "ok", "not_subscribed"], "默认挡在途径；不限途径命中；造成→打到自己；来源=自己命中；受伤前没订这条")


static func run_dot(t: TestCase) -> void:
	t.begin("MOD-424 · 对方无来源持续伤：写明类型不限途径；来源=敌人挡下、无来源命中；对手承受也认")
	var ev := _ev(true, 0, {"source_side": -1, "uid": 0, "route": R.DOT, "type": "poison", "provokes": false})
	t.eq(_whys(t, ev, [[0, 1, _rule(false)], [0, 1, _rule(false, 0, 0, 0, &"poison")],
		[0, 1, _rule(false, 0, DamageTrigger.RouteFilter.ANY, DamageTrigger.SourceFilter.ENEMY)],
		[0, 1, _rule(false, 0, DamageTrigger.RouteFilter.ANY, DamageTrigger.SourceFilter.NONE)],
		[1, 9, _rule(false, DamageTrigger.Direction.FOE_TAKEN, 0, 0, &"poison")],
		[0, 1, _rule(false, 0, DamageTrigger.RouteFilter.ANY)]], "持续伤"),
		["route", "ok", "source", "ok", "ok", "ok"], "默认挡在途径；类型 poison 命中；敌人挡；无来源命中；对手承受命中；不限途径不看 provokes")


static func run_attack(t: TestCase) -> void:
	t.begin("MOD-424 · 普通攻击：自己这件 / 别的件；承受方与造成方各一边")
	var ev := _ev(true, 1, {"source_side": 0, "uid": 1, "route": R.ATTACK})
	t.eq(_whys(t, ev, [[0, 1, _rule(false, DamageTrigger.Direction.DEALT, 0, 0, &"", {"own_only": true})],
		[0, 2, _rule(false, DamageTrigger.Direction.DEALT, 0, 0, &"", {"own_only": true})], [1, 5, _rule(false)],
		[0, 1, _rule(false)], [1, 5, _rule(false, 0, 0, DamageTrigger.SourceFilter.ENEMY)], [0, 1, _rule(false, DamageTrigger.Direction.FOE_TAKEN)]], "攻击"),
		["ok", "own_only", "ok", "dir", "ok", "ok"], "只认自己：1 命中、2 挡；对方承受命中；本方承受挡在方向；敌人来源命中；对手承受命中")


static func run_effect_reaction(t: TestCase) -> void:
	t.begin("MOD-424 · 效果与反应：默认都不认，按途径点名才认")
	var fx := _ev(true, 1, {"source_side": 0, "uid": 0, "route": R.EFFECT})
	var re := _ev(true, 1, {"source_side": 0, "uid": 0, "route": R.REACTION, "reaction": "melt"})
	var rules := [[1, 5, _rule(false)], [1, 5, _rule(false, 0, DamageTrigger.RouteFilter.EFFECT)], [1, 5, _rule(false, 0, DamageTrigger.RouteFilter.REACTION)]]
	t.eq([_whys(t, fx, rules, "效果"), _whys(t, re, rules, "反应")], [["route", "ok", "route"], ["route", "route", "ok"]], "效果 / 反应各只被自己的途径认")


static func run_cancel_block(t: TestCase) -> void:
	t.begin("MOD-424 · 取消与格挡")
	var cut := _ev(true, 1, {"source_side": 0, "uid": 1, "route": R.ATTACK, "cancelled": true, "amount": 0})
	t.eq(_whys(t, cut, [[0, 1, _rule(false, DamageTrigger.Direction.DEALT, 0, 0, &"", {"landed_only": true})],
		[0, 1, _rule(false, DamageTrigger.Direction.DEALT)]], "取消"), ["cancelled", "ok"], "只认打中的挡；不勾的照认被取消的一下（点数 0 也过门槛 0）")
	var rules := [[1, 5, _rule(false, 0, 0, 0, &"", {"blocked_only": true})]]
	var b1 := _whys(t, _ev(true, 1, {"source_side": 0, "uid": 1, "route": R.ATTACK, "block": 3}), rules, "格挡攻击")
	var b2 := _whys(t, _ev(true, 1, {"source_side": 0, "uid": 0, "route": R.EFFECT, "block": 3}), [[1, 5, _rule(false, 0, DamageTrigger.RouteFilter.ANY, 0, &"", {"blocked_only": true})]], "格挡效果")
	var b3 := _whys(t, _ev(true, 1, {"source_side": 0, "uid": 1, "route": R.ATTACK, "block": 0}), rules, "没格挡")
	t.eq([b1, b2, b3], [["ok"], ["blocked"], ["blocked"]], "格挡后：攻击且减了 ≥1 点才认")


static func run_threshold(t: TestCase) -> void:
	t.begin("MOD-424 · 恰达门槛：按定点比，等于即过")
	var rules := [[1, 5, _rule(false, 0, 0, 0, &"", {"min_amount": 5.0})]]
	var at := _whys(t, _ev(true, 1, {"source_side": 0, "uid": 1, "route": R.ATTACK, "amount": StatMath.from_float(5.0)}), rules, "恰等")
	var under := _whys(t, _ev(true, 1, {"source_side": 0, "uid": 1, "route": R.ATTACK, "amount": StatMath.from_float(5.0) - 1}), rules, "差一")
	t.eq([at, under], [["ok"], ["amount"]], "5 点过 5 的门槛；差最小一格挡下")


static func run_payload(t: TestCase) -> void:
	t.begin("MOD-424 · 显式类型与默认途径；旧载荷仅 direct 与新载荷 route")
	var rules := [[1, 5, _rule(false)], [1, 5, _rule(false, 0, 0, 0, &"physical")]]
	var old_d := _ev(true, 1, {"source_side": 0, "uid": 1, "direct": true})
	var old_i := _ev(true, 1, {"source_side": 0, "uid": 1, "direct": false})
	var bare := _ev(true, 1, {"source_side": 0, "uid": 1})
	var both := _ev(true, 1, {"source_side": 0, "uid": 1, "direct": true, "route": R.DOT})
	t.eq([_whys(t, old_d, rules, "旧直接"), _whys(t, old_i, rules, "旧非直接"), _whys(t, bare, rules, "都没有"), _whys(t, both, rules, "两个都有")],
		[["ok", "ok"], ["route", "ok"], ["route", "ok"], ["route", "ok"]], "旧载荷 direct 真 = 攻击；假或缺 = 效果；route 在就以 route 为准；写明类型的不看途径")
	t.eq([D.facts(old_d)["route_from"], D.facts(bare)["route_from"], D.facts(both)["route_from"]], ["direct", "none", "route"], "途径来源分列")
	var np := _ev(true, 1, {"source_side": 0, "uid": 1, "route": R.ATTACK, "provokes": false})
	t.eq(_whys(t, np, rules, "攻击不招致反应"), ["provokes", "ok"], "默认途径还要 provokes；写明类型不看")


static func run_before(t: TestCase) -> void:
	t.begin("MOD-424 · 受伤前：真实伤害只让带取消的规则碰")
	var ev := _ev(false, 1, {"source_side": 0, "uid": 1, "route": R.ATTACK, "pure": true})
	var guard := _rule(true)
	var cut := ModifyDamage.new()
	cut.cancel = true
	guard.effects.assign([cut])
	t.eq(_whys(t, ev, [[1, 5, _rule(true)], [1, 5, guard], [1, 5, _rule(false)]], "受伤前真实"), ["pure", "ok", "not_subscribed"], "普通受伤前挡；带取消的命中；受伤后没订")


#region 实战
static func _item(uid: int, rules: Array) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m424_%d" % uid)
	it.stats = StatSet.new()
	it.rules.assign(rules)
	return it


static func _sched(effects: Array) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var c := CooldownCadence.new()
	c.seconds = 1.0
	r.cadence = c
	r.effects.assign(effects)
	return r


static func _battle() -> BattleContext:
	var hit := DealDamage.new()
	hit.damage_stat = &""
	hit.amount = 5.0
	var poison := ApplyStatus.new()
	poison.buff = ContentLibrary.buffs().get(&"poison", null)
	var fx := DealDamage.new()
	fx.damage_stat = &""
	fx.amount = 2.0
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(1000.0)
	a.add(_item(1, [_sched([hit, poison])]))
	a.add(_item(2, [_rule(false, DamageTrigger.Direction.FOE_TAKEN, 0, 0, &"poison")]))
	a.set_rules.assign([_sched([fx])])
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(1000.0)
	b.add(_item(11, [_rule(false)]))
	b.add(_item(12, [_rule(false, 0, DamageTrigger.RouteFilter.ANY)]))
	b.add(_item(13, [_rule(false, 0, DamageTrigger.RouteFilter.ANY, DamageTrigger.SourceFilter.NONE)]))
	b.add(_item(14, [_rule(true)]))
	b.add(_item(15, [_rule(false, 0, DamageTrigger.RouteFilter.EFFECT)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 3.05)
	return ctx


static func _count(tb: Dictionary, name: String) -> Dictionary:
	var out := {}
	for r in tb["rows"]:
		if String(r["name"]) == name and r["acted"]:
			out[r["uid"]] = int(out.get(r["uid"], 0)) + 1
	return out
#endregion


static func run_real(t: TestCase) -> void:
	t.begin("MOD-424 · 实战（与构造项分列）：攻击 + 中毒持续伤 + 套装效果伤；受伤后三方；受伤前途径与阶段标未知，只记实际发动")
	var ctx := _battle()
	var tb := D.table(ctx)
	t.eq(tb["bad"], [], "受伤后：独立、宿主、实际一致")
	var routes := {}
	for ev in D.events(ctx.trace):
		if ev.name == BattleEvent.DAMAGE:
			var k := "%d:%d" % [ev.side, int(ev.payload.get("route", -1))]
			routes[k] = int(routes.get(k, 0)) + 1
	t.check(routes.get("1:%d" % R.ATTACK, 0) == 3 and routes.get("1:%d" % R.EFFECT, 0) == 3 and routes.get("1:%d" % R.DOT, 0) >= 2,
		"对手承受：攻击 3、效果 3、持续伤 ≥2（%s）" % str(routes))
	var after := _count(tb, "damage")
	var dot := int(routes.get("1:%d" % R.DOT, 0))
	t.eq(after, {2: dot, 11: 3, 12: 6 + dot, 13: dot, 15: 3}, "发动次数：本方听对手中毒 = 持续伤；默认只认攻击 3；不限途径全认；无来源只认持续伤；效果途径 3")
	t.eq(_count(tb, "before_damage"), {14: 3}, "受伤前默认：实际发动 3 次（日志看得到的）")
	var marks := {}
	for r in tb["rows"]:
		if String(r["name"]) == "before_damage":
			var k := "%s/%s/%s" % [r["route"], r["pass"], r["why"]]
			marks[k] = int(marks.get(k, 0)) + 1
	t.eq(marks.keys(), ["unknown/unknown/unknown"], "受伤前每行：途径、阶段、独立判定都标未知，不按条数推")
	var seqs: Array = tb["before_seqs"]
	t.eq([seqs.size(), seqs.size() == {}.merged(Array(seqs).reduce(func(acc: Dictionary, x: int) -> Dictionary: acc[x] = true; return acc, {})).size()], [12 + dot, true],
		"受伤前事件 %d 条，各占一个序号、不重复" % seqs.size())
	t.eq(D.table(_battle())["rows"].size(), tb["rows"].size(), "隔离复跑：行数相同")
