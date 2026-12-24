## MAP05-C：凿冰人、雪猞猁、冰封哨兵 —— 自带本事、三套行装的胜负，以及在冰封渡口里真遇到、打赢、拿掉落
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "map05_c"
const FIGHTS := 40     # 验收跑的是 100 场（自测报告），套件里少打些
const IDS := [&"ice_fisher", &"snow_lynx", &"frozen_sentry"]
## 三套行装：都带一瓶伤药：双剑板甲 / 三把匕首 / 战锤，后两套不穿甲
const KITS := {
	"高护甲": [&"shortsword", &"shortsword", &"plate_cuirass", &"salve"],
	"快攻": [&"quenched_dagger", &"knife", &"knife", &"salve"],
	"重击": [&"warhammer", &"salve"],
}


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("frozen_ford", ["characters", "events", "loadouts", "difficulties", "carry"])


static func _foe(c: TestSupport.Content, enemy: StringName, strength: int, p_seed: int = 1, only: Array = []) -> CombatantSpec:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var content: Dictionary = EnemyPlacer.build_content(c.enemies.enemy(enemy), c.pool, c.items, strength, rng)["content"]
	if not only.is_empty():
		content["items"] = (content["items"] as Array).filter(func(e: Dictionary) -> bool: return StringName(String(e["id"])) in only)
	return EnemyKit.spec_of(content, c.enemies, c.pool, c.items)


static func _me(c: TestSupport.Content, kit: Array, hp: float) -> CombatantSpec:
	var board := GridInventory.new(Vector2i(8, 6), 0, false)
	for id in kit:
		board.try_add(ItemInstance.create(c.items.get_def(id)))
	return BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(hp)))


static func _run(me: CombatantSpec, foe: CombatantSpec, p_seed: int = 1) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	return BattleSim.run(me, foe, rng)


static func run_defs(t: TestCase) -> void:
	t.begin("冰封渡口三名敌人 · 敌池、种族、掉落口径与说明")
	var c := _content()
	var rows := {}
	for e in c.pool.entries:
		rows[e.enemy] = e
	t.eq([rows[&"ice_fisher"].min_danger, rows[&"snow_lynx"].min_danger, rows[&"frozen_sentry"].min_danger], [0, 0, 1], "哨兵危险度 1 起")
	for id in IDS:
		t.eq(Array(rows[id].node_types), [&"battle", &"elite"], "%s 不占核心点" % id)
	t.eq([c.enemies.enemy(&"ice_fisher").is_wild(), c.enemies.enemy(&"snow_lynx").is_wild(), c.enemies.enemy(&"frozen_sentry").is_wild()], [false, true, false], "猞猁是野兽，另两个是人")
	for id in [&"ice_hook", &"rimed_spear", &"lynx_hind_leg", &"lynx_claw"]:
		var one := ItemInstance.create(c.items.get_def(id))
		t.check(one.def.is_no_random_source() and one.def.description == "" and ItemValue.of_instance(one) > 0, "%s 只从敌人身上掉、说明留空、卖得掉" % id)
	var spec := _foe(c, &"frozen_sentry", 1)
	t.eq(c.enemies.enemy(&"snow_lynx").loot_chance, {"snow_down": 0.5}, "猞猁一半机会掉雪绒")
	t.check("\n".join(StatsStrip.specials_of(spec)).contains("反冻"), "战前写着【反冻】")


static func _hits(res: BattleResult, side: int, uid: int = -1) -> Array[int]:
	var out: Array[int] = []
	for e in res.log:
		if e.name == BattleEvent.DAMAGE and e.side == side and DamagePacket.event_is_attack(e) and (uid < 0 or e.get_int(&"uid") == uid):
			out.append(e.get_int(&"amount"))
	return out


static func run_fisher(t: TestCase) -> void:
	t.begin("凿冰人 · 只有带着【寒冷】时，冰钩才加伤一半")
	var c := _content()
	var foe := _foe(c, &"ice_fisher", 1, 1, [&"ice_hook"])
	var k := c.enemies.enemy(&"ice_fisher").damage_scale     # FOE-EVEN-01
	var warm := _hits(_run(_me(c, [&"salve"], 5000.0), foe), 0).slice(0, 5)
	var cold := _hits(_run(_chilled(_me(c, [&"salve"], 5000.0)), foe), 0).slice(0, 5)
	t.check(warm.size() == 5 and warm.all(func(x: int) -> bool: return _close(x, 20.0 * k)), "不冷：每下 20 × 他的倍数（%s）" % [warm.slice(0, 3)])
	t.check(cold.size() == 5 and cold.all(func(x: int) -> bool: return _close(x, 30.0 * k)), "带着寒冷：再多一半（%s）" % [cold.slice(0, 3)])
	var other := _hits(_run(_chilled(_me(c, [&"salve"], 5000.0)), _foe(c, &"frozen_sentry", 1, 1, [&"rimed_spear"])), 0).slice(0, 5)
	t.check(other.all(func(x: int) -> bool: return _close(x, 15.0 * c.enemies.enemy(&"frozen_sentry").damage_scale)), "换成别的敌人，寒冷不加伤")


static func _close(got: int, want: float) -> bool:
	return absf(StatMath.to_float(got) - want) < 0.01


## 开战就带 3 层寒冷；没有武器就不会消
static func _chilled(spec: CombatantSpec) -> CombatantSpec:
	var give := ApplyStatus.new()
	give.target = CombatEffect.Target.SELF
	give.buff = load(ContentPaths.asset_file("buffs", "chill"))
	give.stacks = 3
	var rule := AbilityRule.new()
	rule.trigger = OnBattleStart.new()
	rule.cadence = Always.new()
	rule.effects = [give]
	spec.set_rules.append(rule)
	return spec


static func run_lynx(t: TestCase) -> void:
	t.begin("雪猞猁 · 0.8 秒扑一下重的，整场只有一次，之后又轻又慢")
	var c := _content()
	var hits := []
	for e in _run(_me(c, [&"leather_armor"], 5000.0), _foe(c, &"snow_lynx", 1)).log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and DamagePacket.event_is_attack(e):
			hits.append([StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"raw"))])
	var k := c.enemies.enemy(&"snow_lynx").damage_scale     # FOE-EVEN-01
	t.eq(hits.slice(0, 3).map(func(h: Array) -> Array: return [h[0], snappedf(h[1] / k, 0.1)]), [[0.8, 34.0], [2.0, 9.0], [4.0, 9.0]], "先 34，再每 2 秒 9（都乘它的倍数）")
	t.eq(hits.filter(func(h: Array) -> bool: return h[1] >= 33.9 * k).size(), 1, "打了 %d 下，扑击只有一次" % hits.size())


static func _chills(res: BattleResult) -> Array[int]:
	var out: Array[int] = []
	for e in res.log:
		if e.name == BattleEvent.STATUS_STACKED and e.side == 0 and String(e.get_name(&"buff")) == "chill" and e.get_int(&"delta") > 0:
			out.append(e.time)
	return out


static func run_sentry(t: TestCase) -> void:
	t.begin("冰封哨兵 · 挨第一下就反冻，每 0.5 秒最多一层，持续伤害不触发")
	var c := _content()
	var foe := _foe(c, &"frozen_sentry", 1)
	var res := _run(_me(c, [&"quenched_dagger", &"knife", &"knife", &"knife"], 5000.0), foe)
	var at := _chills(res)
	t.check(not at.is_empty() and StatMath.to_float(at[0]) <= 0.6, "第一下就有")
	var close := 0
	for i in range(1, at.size()):
		close += 1 if at[i] - at[i - 1] < StatMath.from_float(0.5) else 0
	t.check(close == 0 and at.size() < _hits(res, 1).size(), "打中 %d 下，反冻 %d 层，没有两层挨得比 0.5 秒近" % [_hits(res, 1).size(), at.size()])
	# 毒只在开头上一次：之后的持续伤害不反冻
	res = _run(_me(c, [&"leather_armor"], 5000.0), foe)
	t.eq(_chills(res).size(), 0, "没打它：没有寒冷")
	res = _run(_poison(_me(c, [&"leather_armor"], 5000.0)), foe)
	var ticks := res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1).size()
	t.check(ticks > 3 and _chills(res).is_empty(), "中毒跳了 %d 下，没有反冻" % ticks)


static func _poison(spec: CombatantSpec) -> CombatantSpec:
	_chilled(spec)
	var give := (spec.set_rules[-1] as AbilityRule).effects[0] as ApplyStatus
	give.target = CombatEffect.Target.OPPONENT
	give.buff = load(ContentPaths.asset_file("buffs", "poison"))
	give.stacks = 10
	return spec


static func run_orders(t: TestCase) -> void:
	t.begin("三套行装各打多场：三名敌人的胜负排序各不相同")
	var c := _content()
	var orders := {}
	for row in [[&"ice_fisher", 1], [&"snow_lynx", 1], [&"frozen_sentry", 1]]:
		var foes: Array[CombatantSpec] = []
		for i in FIGHTS:
			foes.append(_foe(c, row[0], row[1], i))
		var score := {}
		for k in KITS:
			var me := _me(c, KITS[k], 330.0)     # FOE-EVEN-01：走完一张主图的身子，和量表用同一个
			var wins := 0
			var margin := 0.0
			for i in FIGHTS:
				var res := _run(me, foes[i], i)
				wins += 1 if res.winner == 0 else 0
				margin += _left(res, 0) - _left(res, 1)
			score[k] = wins + margin / FIGHTS / 10.0     # 胜场为主，场数一样再比剩下的血
			t.check(wins > 0, "%s 用%s打得赢（%d / %d，血量差 %.0f%%）" % [row[0], k, wins, FIGHTS, margin / FIGHTS * 100.0])
		var names: Array = KITS.keys()
		names.sort_custom(func(a: String, b: String) -> bool: return score[a] > score[b])
		orders[" > ".join(PackedStringArray(names))] = row[0]
		print("    %s：%s　%s" % [row[0], " > ".join(PackedStringArray(names)), score])
	t.eq(orders.size(), 3, "三种排序：%s" % [orders])


static func _left(res: BattleResult, side: int) -> float:
	var hp: Array = res.final["sides"][side]["resources"]["hp"]
	return clampf(float(hp[0]) / maxf(1.0, float(hp[1])), 0.0, 1.0)


static func run_trip(t: TestCase) -> void:
	t.begin("渡口里真遇到、打赢、拿到掉落")
	var c := _content()
	var left := {&"ice_fisher": true, &"snow_lynx": true, &"frozen_sentry": true}
	var looted := {}
	for p_seed in [1, 3, 22] + range(4, 40):
		if left.is_empty():
			break
		var flow := S.flow(c, PREFIX)
		flow.meta.grant_unlock(&"main:frozen_ford")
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
					looted[e] = got
					left.erase(e)
			S.settle(flow)
		rs.dispose()
		S.cleanup(PREFIX)
	t.check(left.is_empty(), "三名都遇到并掉了身上的东西（%s；还差 %s）" % [looted, left.keys()])
