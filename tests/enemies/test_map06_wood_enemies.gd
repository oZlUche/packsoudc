## MAP06-C：会走的树桩、学舌鸫、割胶人 —— 各自的本事、三套行装的胜负，以及在缠根林海里真遇到、打赢、拿掉落
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/enemies/test_frozen_ford_enemies.gd")
const PREFIX := "map06_c"
const FIGHTS := 40     # 验收跑的是 100 场（交付记录），套件里少打些
const IDS := [&"stump_walker", &"echo_thrush", &"resin_tapper"]
## 高护甲：双剑板甲；快攻：三把匕首；重击：一把战锤。后两套不穿甲
const KITS := {
	"高护甲": [&"shortsword", &"shortsword", &"plate_cuirass", &"salve"],
	"快攻": [&"quenched_dagger", &"knife", &"knife", &"salve"],
	"重击": [&"warhammer", &"salve"],
}


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("tangled_wood", ["characters", "events", "loadouts", "difficulties", "carry"])


static func run_defs(t: TestCase) -> void:
	t.begin("缠根林海三名敌人 · 敌池、种族、掉落口径与战前说明")
	var c := _content()
	var rows := {}
	for e in c.pool.entries:
		rows[e.enemy] = e
	for id: StringName in IDS:
		t.eq(Array(rows[id].node_types), [&"battle", &"elite"], "%s 不占核心点" % id)
		var spec := Base._foe(c, id, 1)
		t.check(FoeTrick.intel(spec) != "" and "\n".join(StatsStrip.specials_of(spec)).contains(FoeTrick.intel(spec)), "%s 的本事写在战前敌情里" % id)
	t.eq(IDS.map(func(id: StringName) -> bool: return c.enemies.enemy(id).is_wild()), [true, true, false], "树桩和鸟是野兽，割胶人是人")
	for id: StringName in [&"stump_foot", &"thrush_beak", &"tapping_knife"]:
		var one := ItemInstance.create(c.items.get_def(id))
		t.check(one.def.is_no_random_source() and one.def.description == "" and ItemValue.of_instance(one) > 0, "%s 只从敌人身上掉、说明留空、卖得掉" % id)


static func run_stump(t: TestCase) -> void:
	t.begin("会走的树桩 · 开战护甲 = 根须格数 × 6；没有根须规则的图里是 0；战前写的就是打的")
	var c := _content()
	for cells: int in [0, 1, 7]:
		var foe := Base._foe(c, &"stump_walker", 1)
		foe.trick_value = cells
		var res := Base._run(Base._me(c, [&"salve"], 5000.0), foe)
		var pool: Array = (res.final["sides"][1]["resources"] as Dictionary).get("armor", [0, 0])
		t.eq(roundi(float(pool[1])), cells * RootDrink.PER, "%d 格 → 护甲 %d" % [cells, cells * RootDrink.PER])
	var flow := S.flow(c, PREFIX)
	flow.meta.grant_unlock(&"main:tangled_wood")
	var rs := flow.begin(c.chapter, null, 1, [] as Array[int], flow.character_of(&"brutus"), [], null, &"small")
	t.not_null(rs, "开局")
	if rs == null:
		return
	if rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	S.settle(flow)
	var ask := Base._foe(c, &"stump_walker", 1)
	rs.hooks.prepare_foe(ask)
	t.eq(ask.trick_value, 0, "背包干净 = 0")
	var free: Array[Vector2i] = []
	for y in rs.board.size.y:
		for x in rs.board.size.x:
			if free.size() < 4 and rs.board.add_root(Vector2i(x, y), 0):
				free.append(Vector2i(x, y))
	rs.hooks.prepare_foe(ask)
	t.eq([free.size(), ask.trick_value], [4, 4], "长了 4 格根须：按 4 格算")
	rs.dispose()
	S.cleanup(PREFIX)


## 打不倒的对手：只看它那一手
static func _tough(spec: CombatantSpec) -> void:
	spec.max_hp = StatMath.from_float(5000.0)


## 对面每一下直接攻击：[uid, 原始, 最终]
static func _hits(res: BattleResult) -> Array:
	var out: Array = []
	for e in res.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and DamagePacket.event_is_attack(e):
			out.append([e.get_int(&"uid"), StatMath.to_float(e.get_int(&"raw")), StatMath.to_float(e.get_int(&"amount"))])
	return out


static func run_thrush(t: TestCase) -> void:
	t.begin("学舌鸫 · 同一把武器连着打，第二下起减半；两把轮流打一下都不减；持续伤害不打断")
	var c := _content()
	var foe := Base._foe(c, &"echo_thrush", 1)
	_tough(foe)
	var one := _hits(Base._run(Base._me(c, [&"shortsword"], 5000.0), foe)).slice(0, 6)
	t.check(one.size() == 6 and is_equal_approx(one[0][1], one[0][2]), "第一下足额 %s" % [one.slice(0, 2)])
	t.check(one.slice(1).all(func(h: Array) -> bool: return is_equal_approx(h[2], h[1] * 0.5)), "之后每下减半 %s" % [one])
	var two := _hits(Base._run(Base._me(c, [&"shortsword", &"shortsword"], 5000.0), foe)).slice(0, 10)
	var same := 0
	for i in range(1, two.size()):
		same += 1 if two[i][0] == two[i - 1][0] else 0
		t.check(is_equal_approx(two[i][2], two[i][1] * (0.5 if two[i][0] == two[i - 1][0] else 1.0)), "第 %d 下 %s" % [i, two[i]])
	t.eq(same, 0, "两把剑轮流出手：没有一下被减")
	var bled := _hits(Base._run(Base._poison(Base._me(c, [&"shortsword"], 5000.0)), foe)).slice(0, 6)
	t.check(bled.slice(1).all(func(h: Array) -> bool: return is_equal_approx(h[2], h[1] * 0.5)), "中毒跳伤夹在中间，照样算连着")


static func _packet(ctx: BattleContext, dmg: float) -> int:
	return DamageResolver.deal(ctx, ctx.sides[1], StatMath.from_float(dmg), DamageTypes.PHYSICAL, 0, 1, DamagePacket.Route.ATTACK)


static func run_tapper(t: TestCase) -> void:
	t.begin("割胶人 · 每 2 秒格挡 +1，不封顶；19 点不掉，20 点当场掉光，挨满 40 下也掉光")
	var c := _content()
	var foe := Base._foe(c, &"resin_tapper", 1)
	_tough(foe)
	var res := Base._run(Base._me(c, [&"salve"], 5000.0), foe)
	var at: Array = []
	for e in res.log:
		if e.name == BattleEvent.STATUS_STACKED and e.side == 1 and String(e.get_name(&"buff")) == "resin":
			at.append([StatMath.to_int(e.time), e.get_int(&"stacks")])
	t.eq(at.slice(0, 4), [[2, 1], [4, 2], [6, 3], [8, 4]], "2 秒一层")
	t.check(at.size() >= 6, "一直往上叠（%d 层）" % at.size())
	var ctx := BattleContext.create(CombatantRuntime.from_spec(Base._me(c, [&"salve"], 5000.0), 0), CombatantRuntime.from_spec(foe, 1), RandomNumberGenerator.new())
	var who: CombatantRuntime = ctx.sides[1]
	var base := StatMath.to_int(who.stat(BattleStats.BLOCK, 0))
	who.apply_buff(load(ContentPaths.asset_file("buffs", "resin")), 5, 0)
	t.eq(StatMath.to_int(who.stat(BattleStats.BLOCK, 0)), base + 5, "5 层树胶：格挡 +5")
	_packet(ctx, 19.0)
	t.eq(who.stacks_of(&"resin"), 5, "19 点：一层不掉")
	_packet(ctx, 20.0)
	t.eq(who.stacks_of(&"resin"), 0, "20 点：掉光")
	t.eq(StatMath.to_int(who.stat(BattleStats.BLOCK, 0)), base, "格挡回到原来")
	who.apply_buff(load(ContentPaths.asset_file("buffs", "resin")), 3, 0)
	var left: Array = []
	for i in ResinCoat.HITS - 1:
		_packet(ctx, 5.0)
		left.append(who.stacks_of(ResinCoat.MARK))
	t.eq([left, who.stacks_of(&"resin")], [range(ResinCoat.HITS - 1, 0, -1), 3], "轻的 39 下：头上一路数到还差 1 下，树胶不掉")
	DamageResolver.deal(ctx, who, StatMath.from_float(5.0), DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.DOT)
	t.eq(who.stacks_of(&"resin"), 3, "持续伤害不算一下")
	_packet(ctx, 5.0)
	t.eq([who.stacks_of(&"resin"), who.stacks_of(ResinCoat.MARK)], [0, 0], "第 40 下：掉光，重新数")
	_packet(ctx, 5.0)
	t.eq(who.stacks_of(ResinCoat.MARK), ResinCoat.HITS - 1, "又从头数起")


static func run_orders(t: TestCase) -> void:
	t.begin("三套行装各打多场：三名敌人的胜负排序各不相同")
	var c := _content()
	var fights := int(OS.get_environment("MAP06C_FIGHTS")) if OS.has_environment("MAP06C_FIGHTS") else FIGHTS
	var orders := {}
	for id: StringName in IDS:
		var foes: Array[CombatantSpec] = []
		for i in fights:
			foes.append(Base._foe(c, id, 1, i))
		var score := {}
		var told: Array = []
		for k: String in KITS:
			var me := Base._me(c, KITS[k], 250.0)
			var wins := 0
			var margin := 0.0
			for i in fights:
				var res := Base._run(me, foes[i], i)
				wins += 1 if res.winner == 0 else 0
				margin += Base._left(res, 0) - Base._left(res, 1)
			score[k] = float(wins) / fights * 100.0 + margin / fights / 10.0     # 胜率为主，一样再比剩下的血
			told.append("%s %d / %d（血量差 %.0f%%）" % [k, wins, fights, margin / fights * 100.0])
		t.check(score.values().max() >= 90.0, "%s：至少有一套行装稳赢" % id)
		var names: Array = KITS.keys()
		names.sort_custom(func(a: String, b: String) -> bool: return score[a] > score[b])
		orders[" > ".join(PackedStringArray(names))] = id
		print("MAP06-C %s：%s　%s" % [id, " > ".join(PackedStringArray(names)), "，".join(PackedStringArray(told))])
	t.eq(orders.size(), 3, "三种排序：%s" % [orders])


static func run_trip(t: TestCase) -> void:
	t.begin("缠根林海里真遇到、打赢、拿到掉落")
	var c := _content()
	var left := {}
	for id: StringName in IDS:
		left[id] = true
	for p_seed in range(1, 40):
		if left.is_empty():
			break
		var flow := S.flow(c, PREFIX)
		flow.meta.grant_unlock(&"main:tangled_wood")
		var rs := flow.begin(c.chapter, null, p_seed, [] as Array[int], flow.character_of(&"brutus"), [{"id": "bag_leather", "x": 0, "y": 0, "rot": 0}], null, &"small")
		if rs == null:
			continue
		if rs.phase == RunState.Phase.PICK_SPAWN:
			flow.pick_spawn(rs.map.entry_ids[0])
		rs.player_baseline = CombatantBaseline.with_hp(10000.0)     # 只看遇到与掉落，不让人先倒下
		var won := {}
		rs.events.battle_finished.connect(func(at: MapNode, _res: BattleResult, ok: bool) -> void: won[at.id] = ok)
		rs.board.try_add(ItemInstance.create(c.items.get_def(&"quenched_dagger")), true)
		for id in rs.map.node_ids():
			var node := rs.map.get_node(id)
			var e := StringName(String(node.content.get("enemy", "")))
			if not left.has(e) or not S.walk_to(flow, id, GameFlow.Screen.PREBATTLE) or flow.screen != GameFlow.Screen.PREBATTLE:
				continue
			var carried := DropResolver.carried_ids(node.content)
			flow.start_battle()
			t.check(won.get(id, false), "种子 %d 第 %d 点打赢 %s" % [p_seed, id, e])
			var guard := 0
			while GameFlow.is_overlay(flow.screen) and flow.screen != GameFlow.Screen.LOOT and guard < 10:
				guard += 1
				S.settle_one(flow)
			if rs.pending_loot != null:
				var got: Array = rs.pending_loot.items().map(func(x: ItemInstance) -> StringName: return x.def.id)
				if got.any(func(x: StringName) -> bool: return x in carried):
					left.erase(e)
			S.settle(flow)
		rs.dispose()
	t.eq(left.keys(), [], "三名都遇到、打赢、拿到了它身上的东西")
	S.cleanup(PREFIX)
