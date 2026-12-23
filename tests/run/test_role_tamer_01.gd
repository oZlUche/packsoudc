## ROLE-TAMER-01 驯兽师（docs/plans/2026-12-23-beast-tamer.md「驯兽师」）：解锁与旧存档补算、借用的兽栏和焰狼崽、
## 打赢野兽后「带走幼崽」（放弃这一场的战利品、读档不能两边拿）、兽栏只放宠物且不计重、撤离收回借件而带回自己驯的
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "role_tamer_01"


static func _ids(f: GameFlow, content: TestSupport.Content) -> Array:
	return f.characters_for(content.chapter).map(func(c: CharacterDef): return c.id)


static func run_unlock(t: TestCase) -> void:
	t.begin("驯兽师 · 解锁：累计打赢三种不同的野兽；人形敌人和同一种重复不算；旧存档按图鉴里只有那种野兽才掉的东西补算")
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var f := Support.flow(content, PREFIX)
	f.playtest_all_characters = false
	t.check(not _ids(f, content).has(TamerTame.CHARACTER), "新档不可选")
	for e in [&"flame_wolf", &"flame_wolf", &"tusk_boar", &"bandit"]:
		TamerTame.note_win(f.meta, f.enemies, e)
	t.eq(TamerTame.beaten(f.meta, f.enemies), ["flame_wolf", "tusk_boar"], "两种野兽（重复、人形不算）")
	t.check(not _ids(f, content).has(TamerTame.CHARACTER), "两种：还不可选")
	TamerTame.note_win(f.meta, f.enemies, &"pit_viper")
	t.check(_ids(f, content).has(TamerTame.CHARACTER), "第三种：可选")
	var old := Support.flow(content, PREFIX + "_old")
	old.playtest_all_characters = false
	for id in ["wolf_heart", "viper_gall", "bear_liver"]:
		old.meta.codex[id] = 1
	t.eq(TamerTame.beaten(old.meta, old.enemies), ["cave_bear", "flame_wolf", "pit_viper"], "旧存档：图鉴里的狼心、蛇胆、熊肝补算三种")
	t.check(_ids(old, content).has(TamerTame.CHARACTER), "旧存档补算后可选")
	Support.cleanup(PREFIX + "_old")
	Support.cleanup(PREFIX)


static func run_path(t: TestCase) -> void:
	t.begin("驯兽师 · 整趟：借兽栏和焰狼崽出征，打赢焰狼带走幼崽（这一场的战利品放弃），摆进兽栏不计重，存读后撤离：借件收回，驯的那只入库")
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var f := Support.flow(content, PREFIX)
	f.playtest_all_characters = false
	for e in [&"flame_wolf", &"tusk_boar", &"pit_viper"]:
		TamerTame.note_win(f.meta, f.enemies, e)
	var tamer := load("res://data/characters/tamer.tres") as CharacterDef
	t.not_null(tamer, "有驯兽师")
	if tamer == null:
		return
	t.eq([int(tamer.base_stats.get("max_hp", 0)), tamer.vitality_max, int(tamer.base_stats.get("max_stamina", 0)), int(tamer.base_stats.get("regen_stamina", 0)), tamer.weight_capacity, tamer.board_size],
		[200, 4, 90, 7, 52, Vector2i(8, 6)], "属性照设计稿")
	var rs := f.begin(content.chapter, null, 7, [] as Array[int], tamer, [{"id": "bag_leather", "x": 4, "y": 0, "rot": 0}])
	t.not_null(rs, "从出征入口开局（自带一只皮包）")
	if rs == null:
		return
	if rs.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(rs.map.entry_ids[0])
	var kennel: ItemInstance = null
	var lent: ItemInstance = null
	for it in rs.board.items():
		var inst := it as ItemInstance
		if inst.def.id == &"bag_kennel":
			kennel = inst
		elif inst.def.id == &"pet_ember_pup":
			lent = inst
	t.check(kennel != null and kennel.state.has("role_loan") and lent != null and lent.state.has("role_loan"), "借来的兽栏和焰狼崽在棋盘上")
	if kennel == null or lent == null:
		return
	t.eq(rs.board.bag_of(lent.uid), kennel.uid, "焰狼崽在兽栏里")
	var w0 := rs.carry_weight()
	var junk := ItemInstance.create(rs.items.get_def(&"wolf_heart"))
	t.check(not _fits_in(rs.board, junk, kennel), "兽栏放不进别的东西（狼心）")
	t.not_null(TestSupport.put(rs.board, rs.items.get_def(&"bone_broadsword")), "皮包里放一把骨柄阔剑（打得过焰狼）")
	var w_sword := rs.carry_weight()
	t.check(w0 == 0 and w_sword > 0, "开局只有栏里的焰狼崽：重 0；放上阔剑才有重量（%d）" % w_sword)
	# 一个打得到的普通战点，换成焰狼
	var target := _nearest(rs, &"battle")
	t.check(target >= 0, "有可达的普通战点")
	if target < 0:
		return
	var node := rs.map.get_node(target)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2312
	var wolf := rs.enemies.enemy(&"flame_wolf")
	var built: Dictionary = EnemyPlacer.build_content(wolf, content.pool, rs.items, wolf.strength, rng)
	node.content = built["content"]
	node.content["enemy"] = "flame_wolf"
	t.check(Support.walk_to(f, target, GameFlow.Screen.LOOT), "走到战点、打赢、到战利品屏")
	t.eq(f.screen, GameFlow.Screen.LOOT, "战利品屏")
	t.eq(TamerTame.why(rs), "", "能带走幼崽")
	t.eq(TamerTame.pup_def(rs).id if TamerTame.pup_def(rs) != null else &"", &"pet_ember_pup", "焰狼 → 焰狼崽")
	var corpse: Array = (TamerTame.record(rs).get("uids", []) as Array).duplicate()
	t.check(f.save_and_quit(), "战利品屏上存档退出")
	f = Support.flow(content, PREFIX, 10000.0, null, true)
	f.playtest_all_characters = false
	t.check(f.continue_run(), "续玩")
	rs = f.run
	if rs == null:
		return
	t.eq(TamerTame.why(rs), "", "读档后仍能带走（同一场）")
	var pup := TamerTame.tame(rs)
	t.not_null(pup, "带走幼崽")
	if pup == null:
		return
	t.check(rs.storage.has_item(pup.uid), "幼崽落在地上")
	t.check(pup.quality() >= 0 and pup.quality() <= 2, "品质 %d 档" % pup.quality())
	t.check(corpse.all(func(u): return rs.pending_loot == null or not rs.pending_loot.has_item(int(u))), "这一场的战利品全部放弃")
	t.eq(TamerTame.why(rs), TamerTame.R_NONE, "带走后不能再带一次")
	t.eq(TamerTame.tame(rs), null, "再按一次什么都不给")
	Support.settle(f)
	t.check(InventoryService.transfer_auto(rs.storage, pup.uid, rs.board), "从地上拿进背包")
	t.eq(rs.board.bag_of(pup.uid), _kennel(rs).uid, "自动摆进兽栏")
	t.eq(rs.carry_weight(), w_sword, "兽栏里两只都不计重（只有阔剑的重量）")
	var exit_id := _nearest(rs, &"extract")
	t.check(exit_id >= 0 and Support.walk_to(f, exit_id, GameFlow.Screen.EVENT), "走到撤离点")
	if exit_id >= 0:
		if f.screen == GameFlow.Screen.EVENT:
			f.choose_event(0)
		if f.result == null and not rs.is_over():
			t.check(f.extract(), "提交撤离")
	t.check(f.result != null and f.result.is_extracted(), "撤离结算")
	if f.result != null and f.result.is_extracted():
		var dest: Dictionary = f.result.destinations
		t.eq(String((dest.get(pup.uid, {}) as Dictionary).get("target", "")), "carried", "驯的那只带回")
		t.check(not dest.has(lent.uid) and not dest.has(_kennel(rs).uid), "借来的兽栏和焰狼崽收回，不算带出")
		f.finish_result()
		f.store_all()
		var homes := f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"pet_ember_pup")
		t.eq(homes.size(), 1, "仓库里多了一只焰狼崽（只有驯的那只）")
		t.check(not f.meta.warehouse.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"bag_kennel"), "兽栏没进仓库")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_rules(t: TestCase) -> void:
	t.begin("驯兽师 · 能不能驯：只给驯兽师、只认普通和精英野兽、没幼崽的野兽不给；先拿了一件就不能驯")
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var f := Support.flow(content, PREFIX)
	var tamer := load("res://data/characters/tamer.tres") as CharacterDef
	var rs := f.begin(content.chapter, null, 9, [] as Array[int], tamer, [])
	if rs == null:
		t.check(false, "开局")
		return
	if rs.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(rs.map.entry_ids[0])
	var cases := [["battle", "flame_wolf", &"tamer", true], ["elite", "tusk_boar", &"tamer", true], ["core", "flame_wolf", &"tamer", false],
		["hunter", "flame_wolf", &"tamer", false], ["battle", "frost_toad", &"tamer", false], ["battle", "bandit", &"tamer", false],
		["battle", "flame_wolf", &"andreus", false]]
	for c in cases:
		rs.character_id = c[2]
		rs.pending_loot = null
		rs.events.last_battle = {"type": c[0], "node": rs.travel.current_id, "content": {"enemy": c[1]}}
		var corpse := GridInventory.new(Vector2i(4, 4), 0, false)
		corpse.try_add(ItemInstance.create(rs.items.get_def(&"wolf_heart")))
		rs.events.loot_ready.emit(rs.map.get_node(rs.travel.current_id), corpse)
		t.eq(TamerTame.why(rs) == "", c[3], "%s · %s · %s：%s" % [c[0], c[1], c[2], "能驯" if c[3] else "不给"])
	rs.character_id = &"tamer"
	var heart := rs.pending_loot.items()[0] as ItemInstance if rs.pending_loot != null and rs.pending_loot.item_count() > 0 else null
	rs.pending_loot = null
	rs.events.last_battle = {"type": "battle", "node": rs.travel.current_id, "content": {"enemy": "pit_viper"}}
	var c2 := GridInventory.new(Vector2i(4, 4), 0, false)
	c2.try_add(ItemInstance.create(rs.items.get_def(&"viper_gall")))
	c2.try_add(ItemInstance.create(rs.items.get_def(&"viper_cut")))
	rs.events.loot_ready.emit(rs.map.get_node(rs.travel.current_id), c2)
	t.eq(TamerTame.why(rs), "", "坑蝰：能驯")
	var first := rs.pending_loot.items()[0] as ItemInstance
	rs.take_loot(first.uid)
	t.eq(TamerTame.why(rs), TamerTame.R_TAKEN, "拿走一件后：不能再驯")
	t.eq(TamerTame.tame(rs), null, "按了也不给")
	t.check(heart == null or heart.def.id == &"wolf_heart", "（上一份没动）")
	rs.dispose()
	Support.cleanup(PREFIX)


static func _kennel(rs: RunState) -> ItemInstance:
	for it in rs.board.items():
		if (it as ItemInstance).def.id == &"bag_kennel":
			return it
	return null


static func _fits_in(board: GridInventory, inst: ItemInstance, bag: ItemInstance) -> bool:
	for y in range(bag.origin.y, bag.origin.y + 4):
		for x in range(bag.origin.x, bag.origin.x + 3):
			if board.can_place_item(inst, Vector2i(x, y), 0):
				return true
	return false


static func _nearest(rs: RunState, type: StringName) -> int:
	var best_id := -1
	var best_distance := 99999
	for id in rs.map.node_ids():
		var node := rs.map.get_node(id)
		if id == rs.travel.current_id or NodeEvents.effective_type(node) != type or (type == &"extract" and PaidExtracts.fee_of(node) > 0):
			continue
		var distances := MapNavigator.distance_map(rs.map, id)
		var distance := int(distances.get(rs.travel.current_id, 99999))
		if distance < best_distance:
			best_distance = distance
			best_id = id
	return best_id
