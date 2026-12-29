## ELITE-MOD-01：有来头的精英（设计稿 docs/plans/2026-12-24-prefixed-elites.md）——
## 抽取只用自己的种子、六种各改什么、名字和敌情处处一致、多给的经验和掉落、读档不重抽
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Elite := preload("res://tests/enemies/test_elite_01.gd")
const Nature := preload("res://tests/battle/test_faith_nature.gd")
const Icy := preload("res://tests/enemies/test_elite_02.gd")
const SLOT := "user://elite_mod_01"
const RUN_SEEDS := [3, 11, 29, 47, 58]


static func _content(c: TestSupport.Content, origin: StringName, enemy: StringName = &"raider", i := 0) -> Dictionary:
	var out: Dictionary = Trio._build(c, enemy, 2, i)["content"]
	if origin != &"":
		out[EliteOrigin.KEY] = String(origin)
	return out


static func _spec(c: TestSupport.Content, content: Dictionary) -> CombatantSpec:
	return EnemyKit.spec_of(content, c.enemies, c.pool, c.items)


static func _near(t: TestCase, got: float, want: float, slack: float, msg: String) -> void:
	t.check(absf(got - want) <= slack, "%s：%s，应当是 %s" % [msg, got, want])


static func _haste(spec: CombatantSpec) -> float:
	for it: CompiledItem in spec.items:
		if it.tags.has(&"weapon"):
			return StatMath.to_float(it.stats.total_of(BattleStats.HASTE))
	return 0.0


static func _of(spec: CombatantSpec, key: StringName) -> float:
	return StatMath.to_float(spec.baseline.total_of(key))


static func _origins(r: RunState) -> Dictionary:
	var out := {}
	for id in r.map.node_ids():
		if r.map.get_node(id).content.has(EliteOrigin.KEY):
			out[id] = String(r.map.get_node(id).content[EliteOrigin.KEY])
	return out


#region 抽
static func run_roll(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 抽：只有精英点、同一种一局最多两次、同一种子每次一样；抹掉来头，图上别的内容一个字不变")
	var f := NodeTrial.new_flow(SLOT)
	var total := 0
	var elites := 0
	for run_seed: int in RUN_SEEDS:
		var r := RunState.start(f.chapter_of(&"free_mode"), run_seed, f.items, f.enemies, f.sets)
		var got := _origins(r)
		total += got.size()
		var each := {}
		for id in got:
			t.check(r.map.get_node(id).type == &"elite", "%d 号点是精英" % id)
			each[got[id]] = int(each.get(got[id], 0)) + 1
		t.check(each.values().all(func(n: int) -> bool: return n <= EliteOrigin.MOST_EACH), "种子 %d：%s" % [run_seed, str(each)])
		var before := JSON.stringify(r.map.to_dict())
		EliteOrigin.roll_map(r)
		t.eq(JSON.stringify(r.map.to_dict()), before, "再抽一次还是一样")
		for id in r.map.node_ids():
			var n := r.map.get_node(id)
			elites += 1 if n.type == &"elite" else 0
			n.content.erase(EliteOrigin.KEY)
		var bare := RunState.new()
		bare.run_seed = run_seed
		bare.chapter = f.chapter_of(&"free_mode").on_fixed_map("x")
		bare.map = r.map
		var plain := JSON.stringify(r.map.to_dict())
		EliteOrigin.roll_map(bare)
		t.eq(JSON.stringify(r.map.to_dict()), plain, "固定地图不抽")
		r.dispose()
	t.check(total * 100 > elites * 10 and total * 100 < elites * 55, "五局 %d 个精英点，%d 个有来头" % [elites, total])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_allowed(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 已经有同类本事的不抽那一种：会给人点火的、冰做的身子不冒烟，会快起来的不性急")
	var c := Elite._c()
	var plain := _spec(c, _content(c, &""))
	t.eq(EliteOrigin.allowed(plain), EliteOrigin.ALL, "普通的劫匪六种都行")
	var rule := AbilityRule.new()
	var burn := ApplyStatus.new()
	burn.buff = ContentLibrary.buffs()[&"scorch"]
	rule.effects = [burn]
	var fiery := _spec(c, _content(c, &""))
	fiery.set_rules.append(rule)
	t.check(not EliteOrigin.allowed(fiery).has(EliteOrigin.SMOLDERING), "会给【灼伤】")
	var quick := _spec(c, _content(c, &""))
	var faster := AbilityRule.new()
	var shift := ShiftAxis.new()
	shift.axis = StatAxes.ATTACK_SPEED
	faster.effects = [shift]
	quick.set_rules.append(faster)
	t.check(not EliteOrigin.allowed(quick).has(EliteOrigin.HASTY), "会加速")
	shift.target = CombatEffect.Target.OPPONENT
	t.check(EliteOrigin.allowed(quick).has(EliteOrigin.HASTY), "让对手加速的不算")
	var icy := _spec(c, _content(c, &""))
	icy.element_body = DamageTypes.ICE
	t.check(not EliteOrigin.allowed(icy).has(EliteOrigin.SMOLDERING), "冰做的身子")
#endregion


#region 六种各改什么
static func run_numbers(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 开战时的数：在难度倍率之后再乘；没有来头的一个数都没变")
	var c := Elite._c()
	for hp_mult: float in [1.0, 1.3]:
		var base_content := _content(c, &"")
		base_content[EnemyKit.HP_MULT] = hp_mult
		var base := _spec(c, base_content)
		var made := {}
		for id in EliteOrigin.ALL:
			var content := base_content.duplicate(true)
			content[EliteOrigin.KEY] = String(id)
			made[id] = _spec(c, content)
		var hp := float(base.max_hp)
		_near(t, made[EliteOrigin.HASTY].max_hp / hp, 0.85, 0.001, "性急的：生命")
		_near(t, _haste(made[EliteOrigin.HASTY]) / _haste(base), 1.2, 0.001, "性急的：出手")
		_near(t, _of(made[EliteOrigin.HASTY], BattleStats.REGEN_STAMINA) / _of(base, BattleStats.REGEN_STAMINA), 1.2, 0.001, "性急的：耐力回复")
		_near(t, _of(made[EliteOrigin.PADDED], BattleStats.MAX_ARMOR) - _of(base, BattleStats.MAX_ARMOR), float(EliteOrigin.PADDED_ARMOR), 0.001, "裹得厚的：护甲")
		_near(t, _haste(made[EliteOrigin.PADDED]) / _haste(base), 0.9, 0.001, "裹得厚的：出手")
		_near(t, made[EliteOrigin.LADEN].max_hp / hp, 1.08, 0.001, "背着货的：生命")
		_near(t, made[EliteOrigin.GRUDGING].max_hp / hp, 0.88, 0.001, "记仇的：生命")
		_near(t, made[EliteOrigin.STUBBORN].max_hp / hp, 0.85, 0.001, "不肯倒的：生命")
		for id: StringName in [EliteOrigin.PADDED, EliteOrigin.SMOLDERING]:
			t.eq(made[id].max_hp, base.max_hp, "%s：生命不变" % id)
		t.check(base.role == null and base.amps.is_empty(), "没有来头的不带这些")


static func run_grudging(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 记仇的：每掉满一成生命，武器伤害多一份")
	var c := Elite._c()
	var amp := DamageAmp.make(&"x", 4.0, DamageAmp.When.PER_TENTH_LOST)
	var rt := CombatantRuntime.from_spec(_spec(c, _content(c, EliteOrigin.GRUDGING)), 1)
	var most := rt.resources.maximum(BattleStats.RES_HP)
	var raw := 100 * StatMath.ONE
	for row: Array in [[0.0, 100.0], [0.09, 100.0], [0.31, 112.0], [0.55, 120.0], [0.95, 136.0]]:
		rt.resources.change(BattleStats.RES_HP, most, &"test")
		rt.resources.change(BattleStats.RES_HP, -roundi(most * float(row[0])), &"test")
		_near(t, StatMath.to_float(DamageAmp.swing(rt, raw, [amp] as Array[DamageAmp])), float(row[1]), 0.01, "掉了 %d%%" % roundi(row[0] * 100))
	t.eq(rt.amps.size(), 1, "单位身上有一条")


## 每 [param every] 秒打一下 [param amount] 的对手；[param type] 伤害类型
static func _hitter(amount: float, every: float, type: StringName = DamageTypes.PHYSICAL, pure := true) -> CombatantSpec:
	var spec := BattleCompiler.compile(GridInventory.new(Vector2i(4, 4), 0, false), CompileInput.of(CombatantBaseline.with_hp(90000)))
	var hit := DealDamage.new()
	hit.damage_type = type
	hit.amount = amount
	hit.pure = pure
	var cool := CooldownCadence.new()
	cool.seconds = every
	cool.use_haste = false
	var rule := AbilityRule.new()
	rule.trigger = OnSchedule.new()
	rule.cadence = cool
	rule.effects = [hit]
	spec.set_rules.append(rule)
	return spec


static func _died(r: BattleResult) -> float:
	for e in r.log:
		if e.name == BattleEvent.DIED and e.side == 1:
			return StatMath.to_float(e.time)
	return -1.0


static func run_stubborn(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 不肯倒的：第一次归零剩 1 点，撑满 3 秒；这 3 秒里直接伤害、持续伤害都打不死，还照常出手；只撑一次")
	var c := Elite._c()
	var same_hp := func(origin: StringName) -> CombatantSpec:     # 只看撑住这一件，生命调成一样
		var s := _spec(c, _content(c, origin))
		s.max_hp = StatMath.from_float(400.0)
		return s
	var plain := _died(BattleSim.run(_hitter(100.0, 0.5), same_hp.call(&""), Trio._rng(1), 60.0))
	var r := BattleSim.run(_hitter(100.0, 0.5), same_hp.call(EliteOrigin.STUBBORN), Trio._rng(1), 60.0)
	_near(t, _died(r) - plain, 3.0, 0.01, "晚 3 秒才倒（%s → %s）" % [plain, _died(r)])
	var held := Elite._events(r, EliteOriginBattle.EFFECT)
	t.eq(held.size(), 1, "只撑一次")
	_near(t, StatMath.to_float(held[0].time), plain, 0.01, "从本来要倒下的那一刻起")
	t.check(r.log.any(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 1 and e.time > held[0].time), "撑着的时候还在出手")
	t.check("\n".join(Elite._text(r)).contains("再撑 3 秒"), "战记里写着")
	var burning := _hitter(0.0, 90.0)
	var give := ApplyStatus.new()
	give.buff = ContentLibrary.buffs()[&"scorch"]
	give.stacks = 80
	var opening := AbilityRule.new()
	opening.trigger = OnBattleStart.new()
	opening.cadence = Always.new()
	opening.effects = [give]
	burning.set_rules = [opening]
	var slow := _died(BattleSim.run(burning, same_hp.call(&""), Trio._rng(1), 60.0))
	var slow_held := _died(BattleSim.run(burning, same_hp.call(EliteOrigin.STUBBORN), Trio._rng(1), 60.0))
	t.check(slow > 0.0 and slow_held - slow >= 3.0 and slow_held - slow <= 4.01, "被【灼伤】烧死的也撑 3 秒：%s → %s" % [slow, slow_held])


static func run_stubborn_reaped(t: TestCase) -> void:
	t.begin("111 · 不肯倒的被【收割】：留下的 1 点不会在同一刻反复收割，战斗正常打完")
	var c := Elite._c()
	var foe := _spec(c, _content(c, EliteOrigin.STUBBORN))
	foe.max_hp = StatMath.from_float(400.0)
	var r := BattleSim.run(Nature._me({"harvest_at": 4.0, "harvest_percent": 100.0}, 0.0, 5000.0, 60.0), foe, Trio._rng(1), 60.0)
	var at := {}
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("key", "")) == "nature_reap":
			at[e.time] = int(at.get(e.time, 0)) + 1
	t.check(not at.is_empty() and at.values().max() == 1, "收割过，同一刻只收割一次（%s）" % str(at))
	t.check(not r.log.any(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DISPATCH_OVERFLOW), "没有派发超限")


static func _smoke(r: BattleResult) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and e.side == 0 and e.get_name(&"buff") == &"scorch" and e.get_int(&"delta") == EliteOriginBattle.SMOKE_STACKS) \
		.map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time))


static func run_smoldering(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 冒烟的：每 4 秒给 2 层【灼伤】；受到冰属性伤害后停 6 秒，别的伤害停不了它")
	var c := Elite._c()
	var foe := func() -> CombatantSpec:
		var s := _spec(c, _content(c, EliteOrigin.SMOLDERING))
		s.max_hp = StatMath.from_float(90000.0)
		s.items.clear()     # 它自己的武器会放血，血碰上火会引发反应，这里只数火
		return s
	t.eq(_smoke(BattleSim.run(Icy._icy(1.0, 0), foe.call(), Trio._rng(1), 17.0)), [4.0, 8.0, 12.0, 16.0], "没人管它")
	var r := BattleSim.run(Icy._icy(5.0, 1), foe.call(), Trio._rng(1), 17.0)
	t.eq(_smoke(r), [4.0, 11.0, 15.0], "第 5 秒挨了一下冰：到第 11 秒才接着冒")
	t.check("\n".join(Elite._text(r)).contains("6 秒里不冒烟"), "战记里写着")
	t.eq(_smoke(BattleSim.run(_hitter(1.0, 5.0), foe.call(), Trio._rng(1), 17.0)), [4.0, 8.0, 12.0, 16.0], "物理伤害停不了")


static func run_codec(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 诊断包编了再解，不肯倒的、冒烟的照样在")
	var c := Elite._c()
	for id: StringName in [EliteOrigin.STUBBORN, EliteOrigin.SMOLDERING]:
		var rules: Array[AbilityRule] = []
		var back := BattleInputCodec.decode(BattleInputCodec.encode(_spec(c, _content(c, id)), rules, {}), rules)
		t.check(back.role is EliteOriginBattle and (back.role as EliteOriginBattle).id == id, String(id))
#endregion


#region 一局里
static func run_text(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 名字写在最前面，敌情写清楚改了什么、多给什么；中英都有")
	var c := Elite._c()
	var raider := c.enemies.enemy(&"raider")
	var lang := UiText.lang
	for l: String in ["zh", "en"]:
		UiText.lang = l
		var seen := {}
		for id in EliteOrigin.ALL:
			var content := _content(c, id)
			t.eq(EnemyKit.title_of(content, raider, "R"), UiText.t("origin.name." + String(id)) + "R" + Names.of(raider), "%s %s" % [l, id])
			var line := EliteOrigin.intel(content)
			t.check(line.begins_with(EliteOrigin.short_name(id)) and line.contains("30%") and line.contains(str(EliteOrigin.extra_count(content))) and not line.contains("%d"), line)
			seen[line] = true
			t.check("\n".join(StatsStrip.specials_of(_spec(c, content))).contains(EliteOrigin.what(id)), "特殊能力签里也有")
		t.eq(seen.size(), 6, "六种各说各的")
	UiText.lang = lang
	t.eq(EliteOrigin.intel(_content(c, &"")), "", "没有来头：没有这一行")


static func run_trial(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 试用台各打一场：地图提示、战前、战斗里是同一个名字；读档不变；经验多三成，掉落多一两件")
	var f := NodeTrial.new_flow(SLOT)
	for id: StringName in ([&""] as Array[StringName]) + EliteOrigin.ALL:
		var why := NodeTrial.enter(f, {"kind": "elite", "id": "raider", "origin": String(id)})
		t.eq(why, "", "%s：站得上去" % id)
		if why != "":
			continue
		t.check(f.continue_run(), "读得回来")
		var r := f.run
		var node := r.current_node()
		t.eq(EliteOrigin.of(node.content), id, "读档还是那一种")
		var name_ := EliteOrigin.prefix(node.content) + Names.of(f.enemies.enemy(&"raider"))
		var tip := NodeTooltip.text_for(r, r.chapter, node) if id != &"" else name_
		t.check(tip.contains(name_) and (id == &"" or tip.contains(EliteOrigin.intel(node.content))), "地图提示：%s" % tip)
		r.player_baseline = CombatantBaseline.with_hp(100000.0)
		var twice := r.events.won_rolled(node, &"elite", node.content)
		var plain := node.content.duplicate(true)
		plain.erase(EliteOrigin.KEY)
		var bare := r.events.won_rolled(node, &"elite", plain)
		t.eq(r.events.won_rolled(node, &"elite", node.content)["treasure"], twice["treasure"], "掉什么每次算都一样")
		t.eq((twice["treasure"] as Array).size() - (bare["treasure"] as Array).size(), EliteOrigin.extra_count(node.content), "多掉几件")
		t.eq(twice["dropped"], bare["dropped"], "原来的掉落没动")
		var level := LevelModule.of(r)
		var xp := level.xp
		f.start_battle()
		t.check(bool(f.last_payload.get("won", false)), "打赢")
		var want := level.rules().battle_xp(&"elite") * (1.3 if id != &"" else 1.0) * level.mult()
		_near(t, level.xp - xp, want, 0.01, "%s：经验" % id)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_extra_drops(t: TestCase) -> void:
	t.begin("ELITE-MOD-01 · 多掉的从它身上还没掉的里抽，不会凭空多出一份；抽完了才按精英多给的那一件抽")
	var c := Elite._c()
	var rule: DropRule = load(ContentPaths.asset_file("drop_rules", "standard"))
	var content := _content(c, EliteOrigin.LADEN)
	var own := DropResolver.carried_ids(content).filter(func(id: StringName) -> bool: return DropResolver.is_droppable(c.items.get_def(id)))
	for i in 20:
		var got := EliteOrigin.extra_drops(content, [], rule, c.items, Trio._rng(i))
		t.check(got.size() == 2 and got.all(func(id: StringName) -> bool: return own.has(id) and got.count(id) <= own.count(id)), str(got))
	var more := EliteOrigin.extra_drops(content, own, rule, c.items, Trio._rng(1))
	t.eq(more.size(), 2, "身上的都掉了：另外给两件（%s）" % str(more))
#endregion
