## ELITE-03：矿井和渡口再添两名精英（设计稿 docs/plans/2026-12-23-elites-3.md）——
## 提鸟笼的：你的非武器道具每发动一次他多打一下，每秒最多一次，战前列得出是哪几件；
## 听冰人：双方武器合计每出手 12 次冰裂一次，双方同伤，护甲挡、格挡不挡，同归于尽算玩家赢
extends RefCounted

const E1 := preload("res://tests/enemies/test_elite_01.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Locals := preload("res://tests/enemies/test_hunter_02_locals.gd")
const CAGE := &"cage_carrier"
const ICE := &"ice_listener"
const WHERE := {CAGE: [&"sunken_mine", &"sunken_mine"], ICE: [&"frozen_ford", &"frozen_ford"]}
const ARMS := {CAGE: &"mine_mattock", ICE: &"ice_pick"}
const SLOT := "elite_03"
const FIGHTS := 60
const KITS := {
	CAGE: {"纯武器": ["siege_hammer", "steel_broadsword", "knife"], "加小件": ["siege_hammer", "steel_broadsword", "knife", "studded_leather", "salve"],
		"带盾": ["steel_round_shield", "siege_hammer", "steel_broadsword"]},
	ICE: {"快刀": ["steel_twin_blades", "steel_stiletto", "chain_mail"], "大锤": ["warhammer", "steel_broadsword"], "两把锤": ["siege_hammer", "warhammer"]},
}


static func _kit(t: TestCase, c: TestSupport.Content, ids: Array) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 7), 0, false)
	for id: String in ids:
		t.check(board.try_add(ItemInstance.create(c.items.get_def(StringName(id)))), "摆得下 %s" % id)
	return board


static func _weapon_fires(r: BattleResult, spec_of: Array) -> Array[int]:
	var arms: Array = [{}, {}]
	for side in 2:
		for it: CompiledItem in (spec_of[side] as CombatantSpec).items:
			if it.tags.has(&"weapon"):
				arms[side][it.source_uid] = true
	var out: Array[int] = []
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and (arms[e.side] as Dictionary).has(e.get_int(&"uid")):
			out.append(e.time)
	return out


static func run_cage(t: TestCase) -> void:
	t.begin("ELITE-03 · 提鸟笼的：小件发动一次鸟叫一声、他多打一下；每秒最多一次；武器不吵；多打的不耗耐力、不动冷却")
	var c := E1._c()
	var foe := Locals._foe(c, CAGE)
	var uid := Locals._weapon(foe, ARMS[CAGE])
	var quiet := BattleSim.run(E1._me(_kit(t, c, ["knife", "chain_mail"]), 90000.0), foe, Trio._rng(1), 20.0)
	t.eq(Locals._notes(quiet).size(), 0, "只有武器和没发动的锁子甲：一声不叫")
	var base := Locals._fires(quiet, 1, uid)
	var loud := BattleSim.run(E1._me(_kit(t, c, ["poison_vial", "poison_vial"]), 90000.0), foe, Trio._rng(1), 20.0)
	var calls := Locals._notes(loud).map(func(e: BattleEvent) -> float: return snappedf(StatMath.to_float(e.time), 0.01))
	t.eq(calls, [6.0, 12.0, 18.0], "两瓶毒药同一刻发动，只叫一声")
	var all := Locals._fires(loud, 1, uid)
	for x in calls:
		t.check(all.has(x), "%.0f 秒那一声，他跟着打" % x)
	t.eq(all.size(), base.size() + calls.size(), "只多了那几下，原来的节奏没变")
	var busy := Locals._notes(BattleSim.run(E1._me(_kit(t, c, ["studded_leather", "poison_vial", "antidote_kit"]), 90000.0), foe, Trio._rng(1), 20.0))
	for i in range(1, busy.size()):
		t.check(busy[i].time - busy[i - 1].time >= StatMath.ONE, "两声隔着至少一秒")
	t.check(busy.size() > 3, "叫了 %d 声" % busy.size())


static func run_cage_intel(t: TestCase) -> void:
	t.begin("ELITE-03 · 战前列出的就是会吵到鸟的几件：发动过的非武器道具一件不漏，也不列没有规则的")
	var c := E1._c()
	var board := _kit(t, c, ["knife", "poison_vial", "poison_vial", "studded_leather", "copper_ingot"])
	var me := E1._me(board, 90000.0)
	var spec := Locals._foe(c, CAGE)
	spec.trick_names = FoePrepare.noisy_names(board, me)
	t.eq(spec.trick_names.duplicate(), ["毒药瓶", "镶钉皮甲"], "同名只写一次；匕首和铜锭不写")
	t.check(FoeTrick.intel(spec).contains("毒药瓶、镶钉皮甲"), FoeTrick.intel(spec))
	var r := BattleSim.run(me, spec, Trio._rng(1), 20.0)
	var fired := {}
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			var item := board.get_item(e.get_int(&"uid"))
			if not item.def.has_tag(&"weapon"):
				fired[Names.of_item(item)] = true
	var got := fired.keys()
	got.sort()
	var want := spec.trick_names.duplicate()
	want.sort()
	t.eq(got, want, "打的时候发动的也是这几件")
	spec.trick_names.clear()
	t.check(FoeTrick.intel(spec).contains("没有会吵到鸟的"), FoeTrick.intel(spec))


static func run_ice(t: TestCase) -> void:
	t.begin("ELITE-03 · 听冰人：双方武器合计第 12、24……次出手那一刻冰裂，双方同伤；护甲先挡，格挡不挡；头上的数跟着走")
	var c := E1._c()
	var foe := Locals._foe(c, ICE)
	var me := E1._me(_kit(t, c, ["knife", "steel_round_shield", "poison_vial"]), 90000.0)
	var r := BattleSim.run(me, foe, Trio._rng(1), 20.0)
	var times := _weapon_fires(r, [me, foe])
	var cracks := Locals._notes(r)
	t.check(cracks.size() >= 2, "裂了 %d 次" % cracks.size())
	for i in cracks.size():
		t.eq(cracks[i].time, times[(i + 1) * IceCrack.EVERY - 1], "第 %d 次裂在第 %d 下出手" % [i + 1, (i + 1) * IceCrack.EVERY])
	var hurt := [[], []]
	for e in r.log:
		if e.name == BattleEvent.DAMAGE and String(e.payload.get("origin", "")) == IceCrack.ORIGIN:
			hurt[e.side].append(StatMath.to_int(e.get_int(&"amount") + maxi(0, e.get_int(&"absorbed"))))
	for side in 2:
		t.eq(hurt[side].size(), cracks.size(), "%d 方每次都挨" % side)
		t.check(hurt[side].all(func(n: int) -> bool: return n == IceCrack.DAMAGE), "格挡不挡：%s" % str(hurt[side]))
	var marks: Array = []
	for e in r.log:
		if e.name in [BattleEvent.STATUS_STACKED, BattleEvent.STATUS_UNSTACKED] and e.get_name(&"buff") == IceCrack.MARK:
			marks.append(e.get_int(&"stacks"))
	t.eq(marks.slice(0, 13), range(1, 12) + [0, 1], "头上从 1 数到 11，裂了清零")
	var armored := E1._me(_kit(t, c, ["knife", "chain_mail"]), 90000.0)
	var soaked := false
	for e in BattleSim.run(armored, foe, Trio._rng(1), 20.0).log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and String(e.payload.get("origin", "")) == IceCrack.ORIGIN:
			soaked = soaked or e.get_int(&"absorbed") > 0
	t.check(soaked, "护甲照挡")


static func run_tie(t: TestCase) -> void:
	t.begin("ELITE-03 · 同一下冰裂都倒，算玩家赢；只倒一边就是那一边输")
	var c := E1._c()
	var foe := Locals._foe(c, ICE)
	var knife := _kit(t, c, ["knife"])
	var sides := {}
	for hp: Array in [[1.0, 1.0], [1.0, 90000.0], [90000.0, 1.0]]:
		var me := E1._me(knife, hp[0])
		foe.max_hp = StatMath.from_float(hp[1])
		var ctx := BattleContext.new()
		ctx.sides.assign([CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1)])
		var ice := (ctx.sides[1] as CombatantRuntime).trick as IceCrack
		for i in IceCrack.EVERY:
			ice.item_fired(ctx, 0, 1, true)
		ice.resolve(ctx, ctx.sides[1])
		sides[str(hp)] = BattleSim._winner(ctx, [1, 90000] as Array[int])
	t.eq(sides.values(), [0, 1, 0], str(sides))


static func run_replay(t: TestCase) -> void:
	t.begin("ELITE-03 · 两名：同一种子重打、战斗包存盘再重跑，逐项一致；四档配装只带自己的武器、都摆得下")
	var c := E1._c()
	var me := E1._me(_kit(t, c, ["knife", "steel_round_shield", "poison_vial"]))
	for id: StringName in WHERE:
		var foe := EnemyKit.spec_of(Trio._build(c, id, 3, 0)["content"], c.enemies, c.pool, c.items)
		var pack := BattleDiagPack.capture(me, foe, Trio._rng("replay"), 60.0, null)
		pack.expected = BattleDiagPack.summary(BattleSim.run(me, foe, Trio._rng("replay"), 60.0))
		t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "%s" % id)
		var bad: Array = []
		for tier in 4:
			for i in 15:
				var built := Trio._build(c, id, tier, i)
				var arms := Trio._ids(built["content"]).filter(func(x: String) -> bool: return c.items.get_def(StringName(x)).has_tag(&"weapon"))
				if arms != [String(ARMS[id])] or not EnemyKit.unplaced_items(built["content"], c.items).is_empty():
					bad.append([tier, i, arms])
		t.eq(bad, [], "%s 的配装" % id)


static func run_wins(t: TestCase) -> void:
	t.begin("ELITE-03 · 三套行装各打 60 场（3 档，生命 200，听冰的 250）：至少两套能赢；同样三把武器，多带小件的明显难打、但还赢得了")
	var c := E1._c()
	var got := {}
	for id: StringName in KITS:
		got[id] = {}
		for kit: String in KITS[id]:
			var me := E1._me(_kit(t, c, KITS[id][kit]), 250.0 if id == ICE else E1.HP)     # FOE-EVEN-01：听冰的加强了，身子跟着厚
			var w := 0
			for i in FIGHTS:
				var foe := EnemyKit.spec_of(Trio._build(c, id, 3, i)["content"], c.enemies, c.pool, c.items)
				w += 1 if BattleSim.run(me, foe, Trio._rng(["fight", i])).winner == 0 else 0
			got[id][kit] = w
		t.check(got[id].values().filter(func(w: int) -> bool: return w >= FIGHTS / 6.0).size() >= 2, "%s：%s" % [id, str(got[id])])
	print("[elite-03] ", got)
	t.check(got[CAGE]["纯武器"] - got[CAGE]["加小件"] >= FIGHTS / 5.0 and got[CAGE]["加小件"] > 0, str(got[CAGE]))
	t.check(got[ICE]["快刀"] > 0 and got[ICE]["大锤"] > 0, str(got[ICE]))


static func run_map(t: TestCase) -> void:
	t.begin("ELITE-03 · 各在自己那张图的精英点，别处没有；普通点不变；读档不换人")
	E1.check_map(t, WHERE, SLOT)
