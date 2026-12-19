extends RefCounted
## MOD-457：只受指定伤害类型时的拦截顺序。每包走真实伤害结算，对照独立模型：改型前后的类型、限制生效点、护甲与生命变化、受击后响应。

const K := preload("res://core/run/mod_457/mod457_keys.gd")
const G := preload("res://core/run/mod_457/mod457_gate.gd")
const P := preload("res://core/run/mod_457/mod457_probe.gd")

const PHY := "physical"
const FIRE := "fire"
const ICE := "ice"
const BLEED := "bleed"
const RESP_ANY := 201
const RESP_LANDED := 202


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _rule(trig: Trigger, fx: Array) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trig
	r.cadence = Always.new()
	r.effects.assign(fx)
	return r


static func _item(uid: int, rules: Array) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m457_%d" % uid)
	it.stats = StatSet.new()
	it.rules.assign(rules)
	return it


static func _before(dir: DamageTrigger.Direction, fx: CombatEffect) -> AbilityRule:
	var tr0 := OnBeforeDamage.new()
	tr0.direction = dir
	return _rule(tr0, [fx])


static func _conv(to: String) -> ConvertDamageType:
	var c := ConvertDamageType.new()
	c.to = StringName(to)
	return c


static func _response(landed: bool) -> AbilityRule:
	var od := OnDamage.new()
	od.direction = DamageTrigger.Direction.TAKEN
	od.landed_only = landed
	var g := ChangeResource.new()
	g.resource_key = BattleStats.RES_STAMINA
	g.amount = -1.0
	g.target = CombatEffect.Target.SELF
	return _rule(od, [g])


## [param c]：{only, armor（点）, conv_a, conv_v, cancel}。返回 {ctx, book}
static func _ctx(c: Dictionary) -> Dictionary:
	var book: Array = []
	var a := CombatantSpec.new()
	a.max_hp = _fp(100.0)
	if String(c.get("conv_a", "")) != "":
		a.add(_item(1, [_before(DamageTrigger.Direction.DEALT, _conv(c["conv_a"]))]))
	var v := CombatantSpec.new()
	v.max_hp = _fp(100.0)
	v.only_damage_type = StringName(c.get("only", ""))
	v.baseline = StatSet.new()
	v.baseline.ensure(BattleStats.MAX_STAMINA).base = _fp(50.0)
	if float(c.get("armor", 0.0)) > 0.0:
		v.baseline.ensure(BattleStats.MAX_ARMOR).base = _fp(float(c["armor"]))
	if String(c.get("conv_v", "")) != "":
		v.add(_item(101, [_before(DamageTrigger.Direction.TAKEN, _conv(c["conv_v"]))]))
	if bool(c.get("cancel", false)):
		var md := ModifyDamage.new()
		md.cancel = true
		v.add(_item(102, [_before(DamageTrigger.Direction.TAKEN, md)]))
	v.add(_item(RESP_ANY, [_response(false)]))
	v.add(_item(RESP_LANDED, [_response(true)]))
	var probe := P.new()
	probe.book = book
	v.add(_item(199, [_rule(probe, [_conv(FIRE)])]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(v, 1), rng)
	return {"ctx": ctx, "book": book}


static func _pair(rt: CombatantRuntime) -> Array:
	return [rt.resources.current(BattleStats.RES_ARMOR), rt.resources.current(BattleStats.RES_HP)]


## 打一包：返回 {got, responses: [any, landed], event}
static func _hit(env: Dictionary, type: String, raw: float, origin: String) -> Dictionary:
	var ctx: BattleContext = env["ctx"]
	var v: CombatantRuntime = ctx.sides[1]
	var log_from := ctx.log.size()
	var before := _pair(v)
	var p := DamagePacket.create(StringName(type), _fp(raw), v, 0, 1, DamagePacket.Route.ATTACK)
	p.origin = origin
	DamageResolver.resolve(ctx, p)
	var after := _pair(v)
	ctx.drain()
	var any := 0
	var landed := 0
	var ev: Dictionary = {}
	for e in ctx.log.slice(log_from):
		var be := e as BattleEvent
		if be.name == BattleEvent.ITEM_FIRED:
			if be.get_int(&"uid") == RESP_ANY:
				any += 1
			elif be.get_int(&"uid") == RESP_LANDED:
				landed += 1
		elif be.name == BattleEvent.DAMAGE:
			ev = be.payload
	return {"got": G.actual(p, env["book"], before, after), "responses": [any, landed], "event": ev}


## 一个场景：模型 vs 实际
static func _case(t: TestCase, label: String, c: Dictionary, type: String, raw: float = 10.0) -> Dictionary:
	var env := _ctx(c)
	var r := _hit(env, type, raw, label)
	var m := G.model({"only": c.get("only", ""), "type": type, "raw": _fp(raw), "armor": _fp(float(c.get("armor", 0.0))),
		"conv_a": c.get("conv_a", ""), "conv_v": c.get("conv_v", ""), "cancel": c.get("cancel", false)})
	t.eq(G.compare(m, r["got"]), [], label + "：最终类型、生效点、取消、护甲与生命变化都与模型一致")
	r["m"] = m
	r["env"] = env
	return r


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-457 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var env := _ctx({"only": FIRE})
	var r := _hit(env, PHY, 10.0, "k")
	var m := G.model({"only": FIRE, "type": PHY, "raw": _fp(10.0)})
	t.eq(G.detail(m, r["got"], {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(G.detail(m, r["got"])["bad"], [], "缺键：照常出明细")


static func run_plain(t: TestCase) -> void:
	t.begin("MOD-457 · 空限制、类型相同、类型不同")
	var none := _case(t, "空限制", {}, PHY)
	t.eq([none["got"]["hp"], none["responses"]], [-_fp(10.0), [1, 1]], "不限：物理 10 全落血，两种受击响应都触发")
	var same := _case(t, "相同", {"only": FIRE}, FIRE)
	t.eq([same["got"]["at"], same["got"]["hp"]], ["none", -_fp(10.0)], "只受火、挨火：放行")
	var diff := _case(t, "不同", {"only": FIRE, "armor": 5.0}, PHY)
	t.eq([diff["got"]["at"], diff["got"]["armor"], diff["got"]["hp"]], ["gate", 0, 0], "只受火、挨物理：在限制处拦下，护甲 5 一点没扣（拦在护甲之前）")
	t.eq([diff["event"]["cancelled"], diff["event"]["amount"], diff["responses"]], [true, 0, [1, 0]], "仍发伤害事件（带取消标记、量 0）：不限落地的响应触发，只认落地的不触发")


static func run_convert(t: TestCase) -> void:
	t.begin("MOD-457 · 改型后匹配 / 不匹配：限制按改型之后的类型判")
	var a := _case(t, "出手方改火", {"only": FIRE, "conv_a": FIRE}, PHY)
	t.eq([a["got"]["type"], a["got"]["at"], a["got"]["seen_type"]], [FIRE, "none", FIRE], "物理被出手方改成火：限制前已是火，放行")
	var v := _case(t, "受击方改火", {"only": FIRE, "conv_v": FIRE}, PHY)
	t.eq([v["got"]["type"], v["got"]["at"]], [FIRE, "none"], "受击方自己的受伤前效果改成火：同样放行")
	var miss := _case(t, "改后不匹配", {"only": PHY, "conv_a": FIRE}, PHY)
	t.eq([miss["got"]["type"], miss["got"]["at"], miss["got"]["hp"]], [FIRE, "gate", 0], "只受物理，物理被改成火：原类型匹配也照拦")
	var both := _case(t, "先改火再改冰", {"only": FIRE, "conv_a": FIRE, "conv_v": ICE}, PHY)
	t.eq([both["got"]["type"], both["got"]["at"]], [ICE, "gate"], "出手方改火、受击方再改冰：按最后的冰判，拦下")


static func run_pure(t: TestCase) -> void:
	t.begin("MOD-457 · 真实伤害：有限制就拦，限制写成同类型也拦")
	var free := _case(t, "真实不限", {"armor": 5.0}, BLEED)
	t.eq([free["got"]["armor"], free["got"]["hp"]], [0, -_fp(10.0)], "不限：流血 10 无视护甲，全落血")
	var same := _case(t, "真实同类型", {"only": BLEED}, BLEED)
	t.eq([same["got"]["at"], same["got"]["hp"]], ["gate", 0], "只受流血、挨流血：真实伤害一律拦下")
	var conv := _case(t, "真实不改型", {"only": FIRE, "conv_v": FIRE}, BLEED)
	t.eq([conv["got"]["type"], conv["got"]["at"]], [BLEED, "gate"], "受击方的改型对真实伤害无效，类型留在流血，拦下")
	t.eq(same["responses"], [0, 0], "流血不招致默认受击响应：被拦下时两种响应都不触发")


static func run_cancelled(t: TestCase) -> void:
	t.begin("MOD-457 · 受伤前已取消")
	var c := _case(t, "已取消且类型匹配", {"only": FIRE, "cancel": true}, FIRE)
	t.eq([c["got"]["at"], c["got"]["cancelled"], c["got"]["hp"]], ["before", true, 0], "受伤前效果先取消：生效点在限制之前，不算限制拦的")
	var c2 := _case(t, "已取消且类型不符", {"only": FIRE, "cancel": true}, PHY)
	t.eq(c2["got"]["at"], "before", "类型不符也一样：先取消的记在受伤前")


static func run_two(t: TestCase) -> void:
	t.begin("MOD-457 · 连续两包互不影响")
	var env := _ctx({"only": FIRE, "armor": 5.0})
	var a := _hit(env, FIRE, 10.0, "a")
	var b := _hit(env, PHY, 10.0, "b")
	var c := _hit(env, FIRE, 4.0, "c")
	t.eq([a["got"]["at"], a["got"]["armor"], a["got"]["hp"]], ["none", -_fp(5.0), -_fp(5.0)], "第一包火 10：放行，护甲扣 5、生命扣 5")
	t.eq([b["got"]["at"], b["got"]["armor"], b["got"]["hp"]], ["gate", 0, 0], "第二包物理：拦下，不受上一包影响")
	t.eq([c["got"]["at"], c["got"]["armor"], c["got"]["hp"]], ["none", 0, -_fp(4.0)], "第三包火 4：放行，护甲已空，全落血；拦下的那包没留下取消状态")


static func run_absorbed(t: TestCase) -> void:
	t.begin("MOD-457 · 被拦下与被护甲吸收的区别")
	var ab := _case(t, "吸收", {"armor": 20.0}, PHY)
	var gt := _case(t, "拦下", {"only": FIRE, "armor": 20.0}, PHY)
	t.eq([ab["got"]["cancelled"], ab["got"]["armor"], ab["got"]["hp"], ab["event"]["absorbed"]], [false, -_fp(10.0), 0, _fp(10.0)], "吸收：没取消，护甲扣 10，生命不变，事件记吸收 10")
	t.eq([gt["got"]["cancelled"], gt["got"]["armor"], gt["got"]["hp"], gt["event"]["absorbed"]], [true, 0, 0, 0], "拦下：取消，护甲不动，生命不变，事件不记吸收")
	t.eq([ab["responses"], gt["responses"]], [[1, 1], [1, 0]], "只认落地的响应：吸收算落地（触发），拦下不算")
