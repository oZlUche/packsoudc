## RAIN-SNOW-01 天候：每张图一半没有、另一半在自己那几种里平分；出征一次才换；下雪每三步多花 1 点，预览和真走一样，读档接得上；
## RAIN-SNOW-02：雨雪在战斗里的元素增减，双方一样，真实伤害不变，战前和开战同一份，诊断包来回不丢
extends RefCounted

const RUINS := &"free_mode"
const H := preload("res://tests/battle/test_effect_system.gd")
const P := preload("res://tests/battle/test_damage_pipeline.gd")


static func run_sky(t: TestCase) -> void:
	Weather.enabled = false
	_roll(t)
	_camp(t)
	_snow(t)
	_taken(t)
	_both_sides(t)
	Weather.enabled = true


static func _roll(t: TestCase) -> void:
	t.begin("RAIN-SNOW-01 · 每张图一半无天候，另一半在自己那几种里平分；各图同一趟不一样")
	var maps := ContentPaths.load_typed(ContentPaths.CHAPTERS, ChapterDef).filter(func(c: ChapterDef) -> bool: return Weather.applies(c))
	t.check(not maps.is_empty(), "有生成的主图")
	for c: ChapterDef in maps:
		t.check(RainSnow.POOLS.has(c.id), "%s 配了天候" % c.id)
		var pool: Array = RainSnow.POOLS.get(c.id, [])
		var seen := {}
		for i in 1000:
			var k := RainSnow.roll(c.id, "%d" % i)
			seen[k] = int(seen.get(k, 0)) + 1
		t.check(absi(int(seen.get(&"", 0)) - 500) < 60, "%s 一半没有 %s" % [c.id, seen])
		t.eq(seen.size(), pool.size() + 1, "%s 只有自己那几种" % c.id)
		for k: StringName in pool:
			t.check(absf(int(seen.get(k, 0)) - 500.0 / pool.size()) < 60.0 and Weather.known(k), "%s 平分" % k)
	var differ := 0
	for i in 100:
		differ += int((RainSnow.roll(&"stranded_hulk", "%d" % i) == &"") != (RainSnow.roll(&"sunken_mine", "%d" % i) == &""))
	t.check(differ > 25, "两张图各掷各的（%d）" % differ)


static func _camp(t: TestCase) -> void:
	t.begin("RAIN-SNOW-01 · 没走出起点不换；回来换一次；重新结算、存读都一样；开局带进局里")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var meta := MetaState.new()
	meta.weather = {RainSnow.TRIP: "x"}
	t.eq(Weather.of(meta, c.chapter), RainSnow.roll(RUINS, "x"), "照签掷")
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {}, [] as Array[StringName],
		c.characters[0], [], null, {}, &"", {Weather.INPUT: String(RainSnow.SNOW)})
	t.eq(run.weather, RainSnow.SNOW, "带进局里")
	RainSnow.after_run(meta, run, 1)
	t.eq(meta.weather, {RainSnow.TRIP: "x"}, "没走出起点")
	RainSnow.after_run(meta, run, 2)
	var next := meta.weather.duplicate()
	t.check(next != {RainSnow.TRIP: "x"}, "回来换一次")
	RainSnow.after_run(meta, run, 2)
	t.eq(MetaState.from_dict(meta.to_dict(), c.items).weather, next, "再结算、存读都一样")
	run.dispose()


static func _snow(t: TestCase) -> void:
	t.begin("RAIN-SNOW-01 · 下雪第三、第六步各多花 1 点；预览同数；晴天、下雨不多花；中途读档接得上")
	var f := NodeTrial.new_flow("user://rain_snow")
	for kind: StringName in [&"", RainSnow.RAIN, RainSnow.SNOW]:
		t.eq(NodeTrial.enter(f, {"kind": "walk", "weather": String(kind)}), "", "进得去")
		var path: Array[int] = [3, 4, 5, 6, 7]
		var said := int(ActionPreview.of(f.run, path)[ActionPreview.ACTIONS])
		var paid: Array[int] = [f.run.travel.last_cost]
		for to in path:
			if to == 5:
				t.check(f.continue_run(), "读档")
			var one := f.run.travel.cost_of(MapNavigator.resolve_step(f.run.map, to - 1, to))
			f.step_to(to)
			paid.append(f.run.travel.last_cost)
			t.eq(paid[-1], one, "下一步的预告")
		t.eq(paid, [1, 1, 2, 1, 1, 2] if kind == RainSnow.SNOW else [1, 1, 1, 1, 1, 1], "%s" % kind)
		t.eq(said, 7 if kind == RainSnow.SNOW else 5, "整条路的预告")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _hp_after(type: StringName, kind: StringName, pure: bool = false) -> int:
	var me := P._attacker(20.0, type)
	((me.items[0] as CompiledItem).rules[0].effects[0] as DealDamage).pure = pure
	var foe := P._defender()
	foe.taken_by_type = RainSnow.taken(kind)
	var rules: Array[AbilityRule] = []
	var ctx := H._battle(me, BattleInputCodec.decode(BattleInputCodec.encode(foe, rules, {}), rules))
	P._run(ctx)
	return P._hp(ctx, 1)


static func _taken(t: TestCase) -> void:
	t.begin("RAIN-SNOW-02 · 下雨火焰 -30%、雷电 +30%，下雪寒冰 +30%，别的不变；真实伤害不变")
	DamageTypes.reset_to_builtins()
	var types: Array[StringName] = [DamageTypes.FIRE, DamageTypes.LIGHTNING, DamageTypes.ICE, DamageTypes.PHYSICAL, DamageTypes.POISON]
	var want := {&"": [80, 80, 80, 80, 80], RainSnow.RAIN: [86, 74, 80, 80, 80], RainSnow.SNOW: [80, 80, 74, 80, 80]}
	for kind: StringName in want:
		t.eq(types.map(func(x: StringName) -> int: return _hp_after(x, kind)), want[kind], "20 点打 100 血：%s" % kind)
	t.eq(_hp_after(DamageTypes.FIRE, RainSnow.RAIN, true), 80, "火的真实伤害")
	var rules: Array[AbilityRule] = []
	t.check(not BattleInputCodec.encode(P._defender(), rules, {}).has("taken_by_type"), "晴天的包不多字段")


static func _both_sides(t: TestCase) -> void:
	t.begin("RAIN-SNOW-02 · 开战时双方都带上，战前看到的同一份；晴天没有")
	var f := NodeTrial.new_flow("user://rain_snow_fight")
	for kind: StringName in [&"", RainSnow.RAIN, RainSnow.SNOW]:
		t.eq(NodeTrial.enter(f, {"kind": "battle", "id": "raider", "weather": String(kind)}), "", "进得去")
		var want := RainSnow.taken(kind)
		t.eq([f.run.compile_player(true).taken_by_type, f.run.events.pending_battle_spec().taken_by_type], [want, want], "战前 %s" % kind)
		var seen: Array = []
		var old: Callable = f.run.hooks._at(&"before_battle")
		f.run.hooks.register(&"before_battle", func(me: CombatantSpec, foe: CombatantSpec, type: StringName) -> void:
			old.call(me, foe, type)
			seen.append_array([me.taken_by_type, foe.taken_by_type]))
		f.start_battle()
		t.eq(seen, [want, want], "开战 %s" % kind)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
