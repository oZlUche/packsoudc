## MAP03-B：雷鸣山径的三种普通敌人（设计稿 docs/plans/2026-12-23-map-03-thunder-ridge.md「敌人」）——
## 采雷人（隔一阵放一颗晶石，放完只剩弱武器）、岩羊（生命低于四成越撞越快）、飓燕群（很轻、次数很多）。
## 每种各用两套对策行装和一套不针对的行装打 100 场；三条伤害曲线互不相同；打赢后尸体里都是它身上的东西
extends RefCounted

const Ridge := preload("res://tests/map/test_map03_thunder_ridge.gd")
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const IDS: Array[StringName] = [&"storm_harvester", &"crag_ram", &"squall_swift"]
const FIGHTS := 100
const HP := 230.0
## 比胜负的档位（2 档：1 档时这几套行装都打得过，分不出高低）
const TIER := 2
const PLAIN: Array[String] = ["longsword", "knife", "knife"]
## 敌人 → 对策名 → 行装
const ANSWERS := {
	&"storm_harvester": {"庇护": ["longsword", "knife", "knife", "warding_charm"], "爆发": ["warhammer", "warhammer", "knife"]},
	&"crag_ram": {"爆发": ["warhammer", "warhammer", "knife"], "流血": ["twin_axes", "knife", "knife"]},
	&"squall_swift": {"格挡": ["longsword", "knife", "round_shield"], "反弹": ["longsword", "knife", "studded_leather"]},
}


static func _rng(what: Variant) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(what)
	return r


static func _build(c: TestSupport.Content, id: StringName, tier: int, i: int) -> Dictionary:
	return EnemyPlacer.build_content(c.enemies.enemy(id), c.pool, c.items, tier, _rng([String(id), tier, i]), c.carry)


static func _fight(c: TestSupport.Content, me: CombatantSpec, id: StringName, tier: int, i: int, limit := 0.0) -> BattleResult:
	var foe := EnemyKit.spec_of(_build(c, id, tier, i)["content"], c.enemies, c.pool, c.items)
	return BattleSim.run(me, foe, _rng(["fight", i])) if limit <= 0.0 else BattleSim.run(me, foe, _rng(["fight", i]), limit)


static func _player(c: TestSupport.Content, ids: Array, hp: float) -> CombatantSpec:
	var board := GridInventory.new(Vector2i(8, 6), 0, false)
	for id in ids:
		board.try_add(ItemInstance.create(c.items.get_def(StringName(id))))
	var base := CombatantBaseline.new()
	base.base_stats = {"max_hp": hp, "max_stamina": 130.0, "regen_stamina": 10.0}
	return BattleCompiler.compile(board, CompileInput.of(base))


static func _ids(content: Dictionary) -> Array:
	return (content["items"] as Array).map(func(raw: Dictionary) -> String: return String(raw["id"]))


static func run_loadout(t: TestCase) -> void:
	t.begin("MAP03-B · 四个档位的配装：招牌一件不少，位置都合法，同一种子同一份")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var want := {&"storm_harvester": {"storm_rod": 1, "lightning_crystal_low": 3, "knife": 1}, &"crag_ram": {"ram_hoof": 2, "beast_hide": 1}, &"squall_swift": {"swift_beak": 5}}
	for id in IDS:
		t.eq(c.enemies.enemy(id).strength, 2 if id == &"storm_harvester" else 1, "%s：本色档位" % id)
		for tier in 4:
			var bad: Array[String] = []
			for i in 20:
				var built := _build(c, id, tier, i)
				var got := _ids(built["content"])
				for item: String in want[id]:
					if got.count(item) != int(want[id][item]):
						bad.append("种子 %d：%s × %d" % [i, item, got.count(item)])
				if not EnemyKit.unplaced_items(built["content"], c.items).is_empty() or int(built["dropped"]) > 0:
					bad.append("种子 %d：没摆全" % i)
				if i < 3 and _build(c, id, tier, i) != built:
					bad.append("种子 %d：重造不一样" % i)
			t.eq(bad, [] as Array[String], "%s 档位 %d" % [id, tier])


## 对着不还手的靶子，每 3 秒打出多少（20 场平均）
static func _curve(c: TestSupport.Content, id: StringName) -> Array[float]:
	var foe := _player(c, [], 5000.0)
	var part: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in 20:
		for e in _fight(c, foe, id, TIER, i, 15.0).log:
			if e.name == BattleEvent.DAMAGE and e.side == 0 and StatMath.to_float(e.time) < 15.0:
				part[int(StatMath.to_float(e.time) / 3.0)] += StatMath.to_float(e.get_int(&"amount")) / 20.0
	return part


static func run_curves(t: TestCase) -> void:
	t.begin("MAP03-B · 三条伤害曲线：采雷人三次高峰后落下，岩羊平着走、低血后变快，飓燕群从头到尾一样密")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var h := _curve(c, &"storm_harvester")
	t.check(minf(h[1], minf(h[2], h[3])) > 2.0 * maxf(h[0], h[4]), "采雷人：第 3、6、9 秒各一波，之前和之后都不到一半 %s" % str(h.map(func(x: float) -> int: return int(x))))
	var s := _curve(c, &"squall_swift")
	t.check(s[4] > s[1] * 0.9 and s[4] < s[1] * 1.1, "飓燕群：一直一样密 %s" % str(s.map(func(x: float) -> int: return int(x))))
	var r := _curve(c, &"crag_ram")
	t.check(r[4] > r[1] * 0.9 and r[4] < r[1] * 1.1 and r[1] < s[1] * 0.7, "岩羊没受伤时：平着走，比飓燕群轻 %s" % str(r.map(func(x: float) -> int: return int(x))))


static func run_rod(t: TestCase) -> void:
	t.begin("MAP03-B · 采雷杆：一场只放三次，在第 3、6、9 秒，每次一颗晶石劈五下雷电")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var times: Array[float] = []
	for e in _fight(c, _player(c, [], 5000.0), &"storm_harvester", TIER, 0, 15.0).log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_name(&"type") == &"lightning":
			times.append(snappedf(StatMath.to_float(e.time), 0.1))
	t.eq(times, [3.0, 3.0, 3.0, 3.0, 3.0, 6.0, 6.0, 6.0, 6.0, 6.0, 9.0, 9.0, 9.0, 9.0, 9.0] as Array[float], "十五下的时刻")


static func run_rage(t: TestCase) -> void:
	t.begin("MAP03-B · 岩羊：生命过四成线之前两下之间一样长，之后一下比一下快")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var before := 0
	var after := 0
	var low := false
	for e in _fight(c, _player(c, ["longsword"], 5000.0), &"crag_ram", TIER, 0).log:
		if e.name == BattleEvent.RESOURCE_CHANGED and e.side == 1 and e.get_name(&"key") == &"hp":
			low = e.get_int(&"current") * 100 <= e.get_int(&"max") * 40
		if e.name == BattleEvent.AXIS_SHIFTED and e.side == 1 and not bool(e.payload.get("system", false)) and e.get_name(&"axis") == &"attack_speed":
			if low:
				after += 1
			else:
				before += 1
	t.eq(before, 0, "四成以上：不加速")
	t.check(after >= 3, "四成以下：每撞一下都加速（%d 次）" % after)


static func run_answers(t: TestCase) -> void:
	t.begin("MAP03-B · 两套对策各打 100 场，胜率都比不针对的高出一大截；不针对也不是必输")
	var c := TestSupport.load_content("free_mode", ["carry"])
	for id in IDS:
		var plain := _wins(c, PLAIN, id)
		t.check(plain > 0, "%s：不针对赢 %d / %d" % [id, plain, FIGHTS])
		for name: String in ANSWERS[id]:
			var w := _wins(c, ANSWERS[id][name], id)
			t.check(w >= plain + 20, "%s：%s赢 %d，不针对赢 %d" % [id, name, w, plain])


static func _wins(c: TestSupport.Content, kit: Array, id: StringName) -> int:
	var me := _player(c, kit, HP)
	var w := 0
	for i in FIGHTS:
		if _fight(c, me, id, TIER, i).winner == 0:
			w += 1
	return w


static func run_loot(t: TestCase) -> void:
	t.begin("MAP03-B · 打赢后的尸体：掉的都是它身上的，天然武器和采雷杆掉得出来")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var rule: DropRule = load(ContentPaths.asset_file("drop_rules", "standard"))
	var mark := {&"storm_harvester": "storm_rod", &"crag_ram": "ram_hoof", &"squall_swift": "swift_beak"}
	for id in IDS:
		var alien: Array[String] = []
		var got := 0
		for i in 60:
			var content: Dictionary = _build(c, id, 1, i)["content"]
			var own := _ids(content)
			own.append_array(content.get("spoils", []))     # 战利品（岩羊角）另记，不在它的棋盘上
			for d: StringName in DropResolver.roll(content, rule, LootContext.new(), c.items, _rng(["loot", i]))["dropped"]:
				if not own.has(String(d)) and not c.enemies.enemy(id).loot_chance.has(String(d)):     # TAMER-02：小概率掉的幼崽不算凭空
					alien.append(String(d))
				if String(d) == mark[id]:
					got += 1
		t.eq(alien, [] as Array[String], "%s：没有凭空多出来的" % id)
		t.check(got > 0, "%s：60 场掉 %d 件 %s" % [id, got, mark[id]])


static func run_pool(t: TestCase) -> void:
	t.begin("MAP03-B · 敌池：三种都进雷鸣山径的普通战点；新武器和天然武器只从它们身上来")
	var c := TestSupport.load_content("free_mode", [])
	var pool := load("res://data/enemy_pools/thunder_ridge.tres") as EnemyPool
	for id in IDS:
		var rows := pool.entries.filter(func(e: EnemyPoolEntry) -> bool: return e.enemy == id)
		t.eq(rows.size(), 1, "%s：一行" % id)
		t.check(rows.all(func(e: EnemyPoolEntry) -> bool: return e.node_types == ([&"battle"] as Array[StringName])), "%s：只在普通战点，不占精英和山顶" % id)
	for item: StringName in [&"storm_rod", &"ram_hoof", &"swift_beak"]:
		t.check(c.items.get_def(item).is_no_random_source(), "%s：不进搜索和商店" % item)


static func run_real_trip(t: TestCase) -> void:
	t.begin("MAP03-B · 正式入口：出征选雷鸣山径，一路往上走，遇到、打赢、拿到掉落，再撤离结算")
	for id in IDS:
		var done := false
		for run_seed in range(1, 60):
			var f := Ridge._fresh(Base._content())
			f.meta.grant_unlock(&"main:thunder_ridge")
			var r := Ridge._begin(f, &"medium", run_seed)
			var hit := _reachable(r, id) if r != null else -1
			if hit < 0:
				S.cleanup(Ridge.SLOT)
				continue
			done = _trip(t, f, r, id, hit, run_seed)
			S.cleanup(Ridge.SLOT)
			if done:
				break
		t.check(done, "%s：走通一趟" % id)


## 走得到、还接得上一个撤离点的普通战点里有没有 [param id]
static func _reachable(r: RunState, id: StringName) -> int:
	var dist := MapNavigator.distance_map(r.map, r.travel.current_id)
	for n in r.map.node_ids():
		var node := r.map.get_node(n)
		if node.type == &"battle" and String(node.content.get("enemy", "")) == String(id) and int(dist.get(n, 99)) <= 6 and _exit(r, n) >= 0:
			return n
	return -1


static func _exit(r: RunState, from: int) -> int:
	var dist := MapNavigator.distance_map(r.map, from)
	for n in r.map.node_ids():
		if r.map.get_node(n).type == &"extract" and dist.has(n) and PaidExtracts.fee_of(r.map.get_node(n)) == 0:
			return n
	return -1


## 走一趟：到 [param hit] 打赢、收掉落，再走到半山的免费撤离点。中途走不成（免费点已关、行动钟耗尽）返回 false，换一个种子
static func _trip(t: TestCase, f: GameFlow, r: RunState, id: StringName, hit: int, run_seed: int) -> bool:
	var own: Array = {&"storm_harvester": ["storm_rod", "lightning_crystal_low", "knife"], &"crag_ram": ["ram_hoof", "beast_hide"], &"squall_swift": ["swift_beak"]}[id]
	if not S.walk_to(f, hit, GameFlow.Screen.LOOT) or f.screen != GameFlow.Screen.LOOT:
		return false
	var got := r.pending_loot.items().map(func(i: ItemInstance) -> String: return String(i.def.id))
	f.take_all_loot()
	S.settle(f)
	if not got.any(func(x: String) -> bool: return own.has(x)):
		return false
	var out := _exit(r, r.travel.current_id)
	if out < 0 or not S.walk_to(f, out) or r.is_over() and f.result == null:
		return false
	if not r.is_over() and not f.extract():
		return false
	S.settle(f)
	if f.result == null or f.result.outcome != &"extracted":
		return false
	t.check(got.any(func(x: String) -> bool: return own.has(x)), "种子 %d：%d 号点遇到 %s，打赢，掉落 %s 里有它的招牌，走到半山撤离" % [run_seed, hit, id, str(got)])
	t.check(f.meta.runs > 0, "结算记了一局")
	return true
