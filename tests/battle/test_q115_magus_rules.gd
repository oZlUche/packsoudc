extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const U := StatMath.ONE


static func _arena() -> BattleContext:
	var boss := H._spec(5000, [])
	boss.magus_mirror = true
	return H._battle(H._spec(5000,[]),boss)


static func _hit(c: BattleContext, seq: int, kind: String = "") -> DamagePacket:
	var p := DamagePacket.create(DamageTypes.PHYSICAL,8*U,c.sides[1],0,7,DamagePacket.Route.ATTACK)
	p.fire_seq = seq
	if seq >= 0:
		c.sides[1].mirror.paid[seq] = [0,7]
	match kind:
		"dot": p.route = DamagePacket.Route.DOT
		"reaction": p.route = DamagePacket.Route.REACTION
		"zero": p.raw = 0
		"immune": c.sides[1].element_body = p.type
		"": pass
		_: p.set(kind,true)
	DamageResolver.resolve(c,p)
	c.sides[1].element_body = &""
	return p


static func _run(enchanted: bool, traced: bool, twin: bool, free: bool = false, loaded: bool = false, skip: bool = false) -> Array:
	var cost := ResourceCost.new()
	cost.resource_key = &"hp"
	cost.amount = 6000 if skip else 1
	var first := H._rule(OnSchedule.new(),H._cooldown(1),[H._damage(6),H._damage(2)],[] if free else [cost])
	var weapon := H._compiled(7,"weapon",{},[first])
	if loaded:
		first.effects.clear()
		first.effects.append(FireLoaded.new())
		weapon.loaded.append({"uid":17,"id":&"sample","type":&"physical","damage":U,"true":U})
	var units := [weapon]
	if enchanted:
		var own := OnItemFired.new()
		own.self_only = true
		weapon.rules.append(H._rule(own,Always.new(),[FireEnchant.new()]))
	if twin:
		var other := OnItemFired.new()
		other.source_uids = [7]
		units.append(H._compiled(8,"linked",{},[H._rule(other,Always.new(),[H._damage(2)],[cost])]))
	var boss := H._spec(5000,[])
	boss.magus_mirror = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var fight := BattleSim.run(H._spec(5000,units),boss,rng,29,null,BattleTrace.new() if traced else null)
	var events := []
	for e in fight.log:
		if e.get_name(&"effect")==MagusMirror.EFFECT:
			events.append([e.time,e.get_name(&"phase"),e.get_int(&"actual")])
	return events


static func run(t: TestCase) -> void:
	t.begin("Q115 镜幕计时与实付")
	var c := _arena()
	var m := c.sides[1].mirror
	for i in 9:
		_hit(c,i)
	t.eq(m.count,9,"序号零有效")
	_hit(c,-1)
	t.eq(m.count,9,"无序号不计")
	_hit(c,9)
	t.eq(m.due,U,"第十次")
	c.now = U
	for k in ["pure","zero","dot","reaction","inverted","cancelled","immune"]:
		_hit(c,-1,k)
		t.check(m.active,k)
	t.eq(-_hit(c,-1).applied,4*U,"无实付附伤可在起点消幕")
	t.eq(m.count,0,"消幕不重计")
	for j in 10:
		_hit(c,10+j)
	c.now = 2*U
	m.advance(c,1)
	t.eq(m.due,4*U,"第二次两秒")
	c.now = 4*U
	t.eq(-_hit(c,-1).applied,8*U,"终点不含")
	for j in 11:
		_hit(c,20+j)
	t.eq(m.due,-1,"无第三幕")
	var events := _run(false,false,false)
	print("RULE ",events)
	t.eq(events,_run(false,true,false),"追踪一致")
	t.check(events.size()==6 and events[0][0]==10*U and events[3][0]==21*U,"多段只计一次")
	var enchant := _run(true,false,false)
	t.check(not enchant.is_empty() and enchant[0][0]==10*U,"附魔无额外计数")
	var twin := _run(false,false,true)
	t.check(not twin.is_empty() and twin[0][0]==5*U,"同根两次实付")
	t.check(_run(true,false,false,true).is_empty(),"免费攻击无幕")
	t.check(_run(false,false,false,true,true).is_empty(),"免耗轮读")
	t.check(_run(false,false,false,false,false,true).is_empty(),"资源不足")
	var staff := _run(false,false,false,false,true)
	t.check(not staff.is_empty() and staff[0][0]==10*U,"轮读含真实段不多计")
	var guarded := H._spec(5000,[H._compiled(11,"shield",{BattleStats.BLOCK:20})])
	guarded.magus_mirror = true
	var guarded_ctx := H._battle(H._spec(5000,[]),guarded)
	t.eq(_hit(guarded_ctx,0).applied,0,"格挡到零")
	t.eq(guarded_ctx.sides[1].mirror.count,1,"格挡到零也计数")
