## MAP04-B / MAP03-D 补登记：三种矿井敌人真的进了沉根矿井（只在普通战点，深层塌方矿工更多），
## 每种都从正式开局的战点打一场、赢下、搜出它身上的东西；岩羊打赢约一半掉岩羊角
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Mine := preload("res://tests/map/test_map04_sunken_mine.gd")
const NEW: Array[StringName] = [&"shell_crab", &"spore_drifter", &"collapse_miner"]
const RUNS := 40


static func _begin(c: TestSupport.Content, map: StringName, run_seed: int) -> RunState:
	var f := Mine._fresh(c)
	f.meta.grant_unlock(StringName("main:%s" % map))
	var r := f.begin(f.chapter_of(map), null, run_seed, [], null, [], Mine._normal(f), &"small")
	if r != null:
		f.pick_spawn(r.map.entry_ids[0])
		S.settle(f)
	return r


## 从这一局的战点真打一场（玩家血量调高保证能赢），返回 [打赢, 战利品 id 列表]
static func _fight(r: RunState, node: MapNode) -> Array:
	r.player_baseline = CombatantBaseline.with_hp(100000)
	var sword := ItemInstance.create(r.items.get_def(&"shortsword"))
	r.board.try_add(sword, true)
	r.travel.start_at(node.id)
	r.events.pending_battle = {"node": node.id, "type": String(node.type), "content": node.content, "kind": "node"}
	var won: Array = []
	var loot: Array = []
	r.events.battle_finished.connect(func(_n: MapNode, _res: BattleResult, w: bool) -> void: won.append(w))
	r.loot_pending.connect(func(corpse: Variant) -> void:
		for it: ItemInstance in corpse.items():
			loot.append(it.def.blessed_of if it.def.is_blessed() else it.def.id))     # 赐福版算作原来那件
	r.events.start_pending_battle()
	return [won == [true], loot]


static func run_mine(t: TestCase) -> void:
	t.begin("MAP04-B 补登记：正式开局的矿井里三种敌人都出现、只在普通战点；深层塌方矿工的占比比浅层高；各打一场能赢、有战利品")
	var c := Base._content()
	var seen := {}
	var fought := {}
	var wrong := 0
	for s in RUNS:
		var r := _begin(c, Mine.MINE, 500 + s)
		if r == null:
			t.check(false, "矿井开局 %d" % s)
			continue
		var pick: MapNode = null
		for id in r.map.node_ids():
			var n := r.map.get_node(id)
			var who := StringName(String(n.content.get("enemy", "")))
			if who == &"":
				continue
			if n.type != &"battle" and who in NEW:
				wrong += 1
			if who in NEW:
				seen[who] = int(seen.get(who, 0)) + 1
				if pick == null and not fought.has(who) and n.type == &"battle":
					pick = n
		if pick != null:
			var who := StringName(String(pick.content["enemy"]))
			fought[who] = _fight(r, pick)
		r.dispose()
	print("MAP04-B 登记：%s；战利品 %s" % [seen, fought])
	t.eq(wrong, 0, "不出现在精英、首领点")
	for id in NEW:
		t.check(int(seen.get(id, 0)) >= 3, "%s 在 %d 局里出现 %d 次" % [id, RUNS, seen.get(id, 0)])
		t.check(fought.has(id) and fought[id][0], "%s：打赢一场" % id)
		t.check(fought.has(id) and not (fought[id][1] as Array).is_empty(), "%s：有战利品 %s" % [id, fought.get(id, [])])
	# 开局里的样本太少，深浅对比直接按敌池抽两千次
	var pool := load("res://data/enemy_pools/sunken_mine.tres") as EnemyPool
	var share: Array[int] = [0, 0]
	for danger in 2:
		var node := MapNode.new()
		node.type = &"battle"
		node.danger = danger
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 2000:
			if EnemyPlacer.pick(pool, c.enemies, node, 1, rng).enemy == &"collapse_miner":
				share[danger] += 1
	print("MAP04-B 登记：两千次里的塌方矿工 浅层 %d 深层 %d" % [share[0], share[1]])
	t.check(share[0] > 0 and share[1] > share[0] * 3 / 2.0, "深层矿工占比更高（浅 %d / 深 %d）" % [share[0], share[1]])
	S.cleanup(Mine.SLOT)


static func run_ram(t: TestCase) -> void:
	t.begin("MAP03-D 补登记：正式开局的雷鸣山径，岩羊约一半带岩羊角；真打一场带角的，战利品里有角")
	var c := Base._content()
	# 雷击木走普通搜索：带植物标签、不是专属来源，山径的林地资源点按这个标签抽，不用另外登记
	var timber := c.items.get_def(&"struck_timber")
	t.check(timber.tags.has(&"plant") and not timber.is_no_random_source(), "雷击木能从林地搜出来")
	# 几率按同一只岩羊摆四百次算
	var ridge := load("res://data/enemy_pools/thunder_ridge.tres") as EnemyPool
	var some := 0
	for i in 400:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var built: Dictionary = EnemyPlacer.build_content(c.enemies.enemy(&"crag_ram"), ridge, c.items, 1, rng)["content"]
		if "ram_horn" in built.get("spoils", []):
			some += 1
	t.check(some > 160 and some < 240, "四百只里 %d 只带角，约一半" % some)
	var rams := 0
	var horned := 0
	var got: Array = []
	for s in RUNS:
		var r := _begin(c, &"thunder_ridge", 700 + s)
		if r == null:
			t.check(false, "山径开局 %d" % s)
			continue
		var pick: MapNode = null
		for id in r.map.node_ids():
			var n := r.map.get_node(id)
			if String(n.content.get("enemy", "")) != "crag_ram":
				continue
			rams += 1
			if "ram_horn" in n.content.get("spoils", []):
				horned += 1
				pick = n
		if pick != null and got.is_empty():
			got = _fight(r, pick)
		r.dispose()
	print("MAP03-D 登记：岩羊 %d，带角 %d；战利品 %s" % [rams, horned, got])
	t.check(rams >= 3 and horned >= 1, "岩羊出现 %d 次，带角 %d" % [rams, horned])
	t.check(not got.is_empty() and got[0] and &"ram_horn" in got[1], "打赢后战利品里有岩羊角：%s" % [got])
	S.cleanup(Mine.SLOT)
