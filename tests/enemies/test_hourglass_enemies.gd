## HOUR-ENEMY-01：上弦人偶、铜镜机兵、偷油贼 —— 自带本事、三套行装的胜负，以及在沙漏里真遇到、打赢、拿掉落
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "hour_enemy_01"
const FIGHTS := 40     # 验收跑的是 100 场（自测报告），套件里少打些
## 三套行装：同是一件皮甲、一瓶伤药，只差武器
const KITS := {
	"双匕首": [&"quenched_dagger", &"quenched_dagger", &"leather_armor", &"salve"],
	"重锤": [&"warhammer", &"leather_armor", &"salve"],
	"流血": [&"bonefang_dagger", &"leather_armor", &"salve"],
}


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("clockwork_hourglass", ["characters", "events", "loadouts", "difficulties", "carry"])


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
	t.begin("沙漏三名敌人 · 敌池、种族、掉落口径与说明")
	var c := _content()
	var rows := {}
	for e in c.pool.entries:
		rows[e.enemy] = e
	t.eq([rows[&"winding_doll"].weight, rows[&"winding_doll"].min_danger], [2.0, 0], "人偶：权重 2、任意危险度")
	t.eq([rows[&"mirror_automaton"].weight, rows[&"mirror_automaton"].min_danger], [1.5, 1], "机兵：权重 1.5、危险度 1 起")
	t.eq([rows[&"oil_thief"].weight, rows[&"oil_thief"].min_danger], [1.5, 1], "偷油贼：权重 1.5、危险度 1 起")
	t.eq(Array(rows[&"mirror_automaton"].node_types), [&"battle", &"elite"], "机兵也守精英点")
	for id in [&"winding_doll", &"mirror_automaton"]:
		var d := c.enemies.enemy(id)
		t.check(d.bagless and d.is_wild() and d.loot_filler.has(&"brass_gear"), "%s 是机关、掉齿轮" % id)
	var thief := c.enemies.enemy(&"oil_thief")
	t.check(not thief.is_wild() and thief.immune_buffs.is_empty() and thief.loot_filler.is_empty(), "偷油贼是人，会流血中毒，不带机关材料")
	for id in [&"winding_doll", &"mirror_automaton", &"oil_thief"]:
		var spec := _foe(c, id, 1)
		var trait_ := EnemyKit.reinforce_buff({"buff": String(c.enemies.enemy(id).traits[0])})
		t.check("\n".join(StatsStrip.specials_of(spec)).contains(trait_.display_name), "%s 的特殊能力写着「%s」" % [id, trait_.display_name])
		t.eq(spec.passives.size(), 1, "%s 的本事进 buff 栏" % id)
	var arm := ItemInstance.create(c.items.get_def(&"winding_arm"))
	var bag := GridInventory.new(Vector2i(4, 4), 0, false)
	bag.try_add(arm)
	var tip := ItemTooltip.describe(arm, bag)
	t.check(ItemValue.of_instance(arm) > 0 and Alchemy.dust_of_one(arm, 0.0, c.items) > 0, "弦臂能卖、能分解成尘")
	t.check(arm.def.is_no_random_source(), "弦臂只从人偶身上掉，不进搜索和商店")
	t.check(not tip.contains(UiText.t("tip.wild")) and not tip.contains(ItemTooltip.fight_title()) and _fires_mine(bag) == 0, "弦臂摆在自己棋盘上不写战斗效果、也不出手：" + tip)


static func _fires(res: BattleResult) -> Array[int]:
	var out: Array[int] = []
	for e in res.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 1:
			out.append(e.time)
	return out


static func _fires_mine(board: GridInventory) -> int:
	var me := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(100.0)))
	return _run(me, _foe(_content(), &"winding_doll", 0)).log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0).size()


static func _gaps(times: Array[int], from_sec: float) -> Dictionary:
	var out := {}
	for i in range(1, times.size()):
		if StatMath.to_float(times[i - 1]) >= from_sec:
			out[times[i] - times[i - 1]] = true
	return out


static func run_doll(t: TestCase) -> void:
	t.begin("上弦人偶 · 开战最快，12 秒后和没有急速时一样")
	var c := _content()
	var foe := _foe(c, &"winding_doll", 0, 1, [&"winding_arm"])
	var plain := _foe(c, &"winding_doll", 0, 1, [&"winding_arm"])
	plain.set_rules.clear()
	var me := _me(c, [&"leather_armor"], 5000.0)
	var a := _run(me, foe)
	var fast := _fires(a)
	var slow := _fires(_run(me, plain))
	t.check(fast.size() > slow.size() and slow.size() > 15, "带弦出手更多（%d / %d）" % [fast.size(), slow.size()])
	var early := func(x: Array[int]) -> int: return x.filter(func(at: int) -> bool: return StatMath.to_float(at) <= 6.0).size()
	t.check(early.call(fast) >= early.call(slow) + 2, "前 6 秒明显更快（%d / %d）" % [early.call(fast), early.call(slow)])
	t.eq(_gaps(fast, 12.1).keys(), _gaps(slow, 12.1).keys(), "12 秒后每次出手间隔和没有急速时一致")
	var shifts: Array[int] = []
	for e in a.log:
		if e.name == BattleEvent.AXIS_SHIFTED and e.side == 1 and not e.get_bool(&"system"):
			shifts.append(e.get_int(&"delta"))
	t.eq(shifts, [20, -5, -5, -5, -5] as Array[int], "开战 +60%，每 3 秒少 15%，四次走完")


## 双方的反伤次数与我方命中次数
static func _mirror_counts(res: BattleResult) -> Dictionary:
	var out := {"hits": 0, "back": 0, "mine": 0, "amount": {}, "other": 0}
	for e in res.log:
		if e.name != BattleEvent.DAMAGE:
			continue
		if e.get_name(&"type") == DamageTypes.REFLECT:
			if e.side == 0:
				out["back"] += 1
				out["amount"][e.get_int(&"raw", e.get_int(&"amount"))] = true
			else:
				out["mine"] += 1
		elif e.side == 1 and DamagePacket.event_is_attack(e):
			out["hits"] += 1
		elif e.side == 1:
			out["other"] += 1
	return out


static func run_mirror(t: TestCase) -> void:
	t.begin("铜镜机兵 · 只弹武器直接打的那一下，不和玩家的反伤互相引燃")
	var c := _content()
	var foe := _foe(c, &"mirror_automaton", 1)
	var n := _mirror_counts(_run(_me(c, [&"quenched_dagger", &"quenched_dagger"], 3000.0), foe))
	t.check(int(n["hits"]) > 20, "打中 %d 下" % n["hits"])
	t.eq(n["back"], n["hits"], "一下弹一次")
	n = _mirror_counts(_run(_me(c, [&"quenched_dagger", &"studded_leather"], 3000.0), foe))
	t.check(int(n["mine"]) > 0, "我的镶钉皮甲也弹了 %d 次" % n["mine"])
	t.eq(n["back"], n["hits"], "我弹过去的不再被弹回来")
	n = _mirror_counts(_run(_me(c, [&"poisoned_knife", &"fire_oil"], 3000.0), foe))
	t.eq(n["back"], n["hits"], "别的伤害 %d 次，没有弹" % n["other"])


static func run_thief(t: TestCase) -> void:
	t.begin("偷油贼 · 每次命中抽 3 点耐力，不给自己回")
	var c := _content()
	var res := _run(_me(c, [&"warhammer"], 3000.0), _foe(c, &"oil_thief", 1))
	var hits := 0
	var drained := {}
	var gained := 0
	for e in res.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and DamagePacket.event_is_attack(e):
			hits += 1
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.get_name(&"key")) == "stamina":
			if e.get_int(&"target_side") == 0:
				drained[e.get_int(&"amount")] = int(drained.get(e.get_int(&"amount"), 0)) + 1
			else:
				gained += 1
	t.check(hits > 10, "打中我 %d 下" % hits)
	t.check(int(drained.get(StatMath.from_float(-3.0), 0)) > 0, "每下抽 3 点（%s）" % [drained])
	t.check(drained.keys().all(func(x: int) -> bool: return x < 0 and x >= StatMath.from_float(-3.0)), "最多抽 3 点")
	t.eq(gained, 0, "他自己不回")


static func run_orders(t: TestCase) -> void:
	t.begin("三套行装各打多场：三名敌人的胜负排序各不相同")
	var c := _content()
	var orders := {}
	for row in [[&"winding_doll", 2], [&"mirror_automaton", 1], [&"oil_thief", 1]]:
		var foes: Array[CombatantSpec] = []
		for i in FIGHTS:
			foes.append(_foe(c, row[0], row[1], i))
		var score := {}
		for k in KITS:
			var me := _me(c, KITS[k], 250.0)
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
	t.begin("沙漏里真遇到、打赢、拿到掉落")
	var c := _content()
	var left := {&"winding_doll": true, &"mirror_automaton": true, &"oil_thief": true}
	var looted := {}
	for p_seed in [1, 3, 22] + range(4, 40):
		if left.is_empty():
			break
		var flow := S.flow(c, PREFIX)
		flow.meta.grant_unlock(&"main:clockwork_hourglass")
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
	t.check((looted.get(&"winding_doll", []) as Array).has(&"brass_gear"), "人偶掉齿轮")
	t.check(not (looted.get(&"oil_thief", [&"brass_gear"]) as Array).has(&"brass_gear"), "偷油贼不掉齿轮")
