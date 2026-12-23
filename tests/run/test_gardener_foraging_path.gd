extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Forage := preload("res://core/run/roles/gardener_forage.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")
const Baseline := preload("res://tests/run/test_p00_baseline.gd")
const PREFIX := "role_06_forage_path"


static func run(t: TestCase) -> void:
	t.begin("园丁 · 默认作物首次播种、正式出征、同批收获、续玩和撤离")
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var flow := Support.flow(content, PREFIX)
	flow.playtest_all_characters = false     # 测正式版的解锁门槛；测试版全角色另见 test_character_setup
	var gardener := load("res://data/characters/gardener.tres") as CharacterDef
	var character_ids := func(f: GameFlow) -> Array:
		return f.characters_for(content.chapter).map(func(c: CharacterDef): return c.id)
	t.check(&"gardener" not in character_ids.call(flow), "未开苗圃时不可选")
	flow.meta.commissions.grants["nursery"] = true
	t.check(&"gardener" not in character_ids.call(flow), "只开苗圃仍不可选")
	t.eq(flow.sow_crop(0, &"rope_hemp"), "", "正式播种默认作物")
	flow = Support.flow(content, PREFIX, 10000.0, null, true)
	t.check(&"gardener" in character_ids.call(flow), "播种存档读回后可选")
	t.check(gardener.starting_bags.is_empty() and gardener.loan_kit.is_empty(), "园丁无额外配发")
	var layout := [{"id": "bag_leather", "x": 0, "y": 0, "rot": 0}]
	var run := flow.begin(content.chapter, null, 5, [] as Array[int], gardener, layout)
	t.not_null(run, "从出征入口开局")
	if run == null:
		return
	if run.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(run.map.entry_ids[0])
	var search_id := _nearest(run, &"search")
	t.check(search_id >= 0, "生成了可达普通搜索点")
	if search_id < 0:
		return
	var node := run.map.get_node(search_id)
	# 固定无遇敌，检验触发与存读。本卡规则套件另验中断。
	node.content["search_curve"] = [0.0, 0.0]
	t.check(Support.walk_to(flow, search_id, GameFlow.Screen.SEARCH), "走到搜索点并通过交互搜索")
	var session := run.events.current_search
	t.not_null(session, "正式搜索会话")
	if session == null:
		return
	var crop: ItemInstance
	for item in session.last_new:
		if Forage.is_crop(run.items, item.def.id):
			crop = item
			break
	t.not_null(crop, "同批实物有作物")
	if crop == null:
		return
	var crop_id := crop.def.id
	t.check(InventoryService.transfer_auto(session.haul_box, crop.uid, run.board), "把作物装进自带背包")
	var receipt: Dictionary = run.map.layout_meta[Forage.KEY][str(node.id)]
	t.check(bool(receipt.get("done", false)), "本节点消耗一次保底")
	flow.close_search()
	Support.settle(flow)
	t.check(flow.save_and_quit(), "存档退出")
	flow = Support.flow(content, PREFIX, 10000.0, null, true)
	t.check(flow.continue_run(), "正式续玩")
	run = flow.run
	if run == null:
		return
	t.eq(run.character_id, &"gardener", "角色读回")
	t.eq(run.map.layout_meta[Forage.KEY][str(search_id)], receipt, "保底账本读回")
	var exit_id := _nearest(run, &"extract")
	t.check(exit_id >= 0 and Support.walk_to(flow, exit_id, GameFlow.Screen.EVENT), "走到可用撤离点")
	if exit_id >= 0:
		if flow.screen == GameFlow.Screen.EVENT:
			flow.choose_event(0)
		if flow.result == null and not run.is_over():
			t.check(flow.extract(), "提交撤离")
	t.check(flow.result != null and flow.result.is_extracted(), "正式撤离结算")
	if flow.result != null and flow.result.is_extracted():
		flow.finish_result()
		flow.store_all()
		t.check(flow.meta.warehouse.items().any(func(i: ItemInstance) -> bool: return i.def.id == crop_id), "真实作物入仓")
	run.dispose()
	Support.cleanup(PREFIX)


static func _nearest(run: RunState, type: StringName) -> int:
	var best_id := -1
	var best_distance := 99999
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if NodeEvents.effective_type(node) != type or (type == &"extract" and PaidExtracts.fee_of(node) > 0):
			continue
		var distances := MapNavigator.distance_map(run.map, id)
		var distance := int(distances.get(run.travel.current_id, 99999))
		if distance < best_distance:
			best_distance = distance
			best_id = id
	return best_id


static func run_filled_haul(t: TestCase) -> void:
	t.begin("园丁 · 掉落箱满时保底入箱，账本只记录实物")
	var run := Preview._run(Baseline._content(), 5)
	run.character_id = &"gardener"
	var node: MapNode = run.map.get_node(run.map.entry_ids[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	var rules := run.node_rules.search.duplicate() as SearchRules
	rules.haul_board = Vector2i(6, 1)
	var session := SearchSession.new(node, rules, run.items, rng)
	session.haul_box = GridInventory.new(Vector2i(6, 2), 0, false)
	for x in 6:
		for y in 2:
			var filler := ItemInstance.create(run.items.get_def(&"bandage"))
			t.check(session.haul_box.place(filler, Vector2i(x, y), 0), "占满早先的收获箱")
	var before := session.haul_box.items().map(func(i: ItemInstance) -> int: return i.uid)
	var raw: Array[StringName] = [&"black_bean"]
	var result := {"found": raw, "encounter": {}}
	var outcome := Forage.apply(session, run, result)
	t.eq(outcome["status"], Forage.GRANTED, "抽到但未摆下的旧候选不抵保底")
	t.eq(session.last_new.size(), 1, "扩箱放入一件真实作物")
	t.check(session.haul_box.items().all(func(i: ItemInstance) -> bool: return i.def != null), "全部仍是普通实物")
	for uid in before:
		t.check(session.haul_box.has_item(uid), "原有物 UID 与归属不变")
	run.dispose()
