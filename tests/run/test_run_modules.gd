## 一局的模块 = [RunState] 的扩展点（101 第 0 刀，作者定：「流程控制器要能扩展、能加东西」）：
##
## **加一种玩法不用改 RunState** —— 一个 [RunModule] 子类，写进章节清单（或难度清单、或跑起来临时装），
## 开局自己接线、存档存自己那份、读档拿回同一份字典。重复装是幂等的。
## 保险箱（[SafeModule]）是第一个搬出来的样板：状态、存档、「走开就关上」的接线全在它自己身上。
extends RefCounted


## 测试用的假模块：记下自己被装了几次、装的时候一局是什么样
class FakeModule:
	extends RunModule

	var installs: int = 0
	var steps: int = 0
	var saw_map: bool = false
	var restored: Dictionary = {}
	var input_seen: Dictionary = {}

	func id() -> StringName:
		return &"fake_test"

	func install(run: RunState) -> void:
		installs += 1
		saw_map = run.map != null and run.travel != null and run.events != null
		input_seen = run.module_input(id())
		if not run.leaving.is_connected(_on_leaving):
			run.leaving.connect(_on_leaving)

	func to_dict() -> Dictionary:
		return {"steps": steps}

	func restore(d: Dictionary) -> void:
		restored = d.duplicate(true)
		steps = int(d.get("steps", 0))

	func _on_leaving(_node_id: int) -> void:
		steps += 1


static func _content() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	return {"items": items, "enemies": enemies, "sets": sets,
		"chapter": load(ContentPaths.asset_file("chapters", "free_mode")) as ChapterDef}


## QA-Entrust-Coverage#qa-1799：用例自己开的局（含读回的、流程手上的）用完就放掉 ——
## 局与模块、hook、信号 lambda 成环，引用计数放不掉；正式游戏换局时 [GameFlow] 会放，测试里没人放就每轮漏一整份。同一局只放一次
static func _drop(runs: Array) -> void:
	var seen := {}
	for r in runs:
		if r is GameFlow:
			r = (r as GameFlow).run
		if r is RunState and not seen.has(r):
			seen[r] = true
			(r as RunState).dispose()


static func run_install_and_save(t: TestCase) -> void:
	t.begin("101 第 0 刀 · 章节清单里的模块：开局装上（骨架都造好了）、订阅到生命周期信号、存进 modules[id]、读档拿回同一份")
	var c := _content()
	var chapter := (c["chapter"] as ChapterDef).duplicate(true) as ChapterDef     # 不动真内容
	var fake := FakeModule.new()
	var mods: Array[RunModule] = [fake, SafeModule.new()]
	chapter.modules = mods
	var run: RunState = null
	for seed_ in range(1, 40):
		run = RunState.start(chapter, seed_, c["items"], c["enemies"], c["sets"], [] as Array[StringName], {},
			[] as Array[StringName], null, [], null, {}, &"", {&"fake_test": {"hello": 1}})
		if run != null:
			break
	if run == null:
		t.check(false, "开不出一局")
		return
	run.pick_spawn(run.map.entry_ids[0])
	t.eq(fake.installs, 1, "装了一次")
	t.check(fake.saw_map, "装的时候地图、旅程、节点事件都造好了（能接信号）")
	t.eq(fake.input_seen, {"hello": 1}, "拿到了外面给它的运行时输入（module_inputs）")
	t.check(run.module(&"fake_test") == fake, "module(id) 取得到")
	t.check(run.module(&"根本没装") == null, "没装的返回 null")
	t.check(SafeModule.of(run) != null, "同一份清单里的保险箱也装上了")

	# 生命周期：走一步 → leaving 发出来，模块自己记账
	var moves := run.travel.available_moves()
	if not moves.is_empty() and run.step_to(moves[0]):
		t.eq(fake.steps, 1, "走一步：模块收到 leaving")

	# 再装一次是幂等的（读档路径会这么做）
	run.install_modules()
	t.eq(fake.installs, 2, "再 install 一次（幂等，不换对象）")
	t.check(run.module(&"fake_test") == fake, "还是同一个对象")
	t.eq(fake.steps, 1, "信号没接第二遍（不会重复记账）")

	# 存档：自己那份在 modules[id] 下
	var saved := run.to_dict()
	t.eq(int(saved["version"]), RunState.SAVE_VERSION, "版本是当前版本")
	var mod_saved: Dictionary = saved["modules"]
	t.eq(int((mod_saved["fake_test"] as Dictionary)["steps"]), fake.steps, "模块的状态存在 modules[id] 下")
	t.check(mod_saved.has("safe"), "保险箱也有自己那份")
	t.check(not saved.has("safe") and not saved.has("safe_locked"), "顶层不再有 safe / safe_locked（v2）")

	# 读档：restore 拿到同一份字典，然后 install
	var chapter_back := chapter.duplicate(true) as ChapterDef
	var fake_back := FakeModule.new()
	var mods_back: Array[RunModule] = [fake_back, SafeModule.new()]
	chapter_back.modules = mods_back
	var back := RunState.from_dict(saved, chapter_back, c["items"], c["enemies"], c["sets"])
	t.not_null(back, "读得回来")
	if back == null:
		_drop([run])
		return
	t.eq(fake_back.restored, {"steps": fake.steps}, "restore 收到的就是存下去那一份")
	t.eq(fake_back.steps, fake.steps, "状态接上了")
	t.eq(fake_back.installs, 1, "读档也装了一次")
	t.check(back.module(&"fake_test") == fake_back, "读回来的一局里是新那个对象")
	_drop([run, back])


static func run_safe_module(t: TestCase) -> void:
	t.begin("101 第 1 刀 · 保险箱搬成模块：RunState 不再认识它；走开就关上；存档在 modules.safe 下；没装 = 没有保险箱")
	var c := _content()
	var run: RunState = null
	for seed_ in range(1, 40):
		run = RunState.start(c["chapter"], seed_, c["items"], c["enemies"], c["sets"])
		if run != null:
			break
	if run == null:
		t.check(false, "开不出一局")
		return
	run.pick_spawn(run.map.entry_ids[0])
	var safe := SafeModule.of(run)
	t.not_null(safe, "默认清单（RunModules.standard）里有保险箱")
	if safe == null:
		_drop([run])
		return
	t.eq(safe.inventory.id, SafeModule.CONTAINER_ID, "容器 id 还是 092 那个 3（存档按它认）")
	t.check(safe.is_open(), "一开始能开")
	t.check(not safe.lock(), "空着关不算关")
	# 放一件进去再走一步：走开 = 关上
	var item: ItemInstance = null
	for inst in run.board.items():
		if not (inst as ItemInstance).def.is_bag:
			item = inst
			break
	if item != null and InventoryService.transfer_auto(run.board, item.uid, safe.inventory):
		var closed_count := [0]
		safe.closed.connect(func(n: int): closed_count[0] = n)
		var moves := run.travel.available_moves()
		if not moves.is_empty() and run.step_to(moves[0]):
			t.check(safe.locked and not safe.is_open(), "走开了：锁上")
			t.eq(closed_count[0], 1, "发了 closed（界面写那一句）")
		t.check(not safe.lock(), "锁过不重复")

	# 章节列了别的模块 = 这一局没有保险箱：取它的人都得受得住 null
	var chapter2 := (c["chapter"] as ChapterDef).duplicate(true) as ChapterDef
	var only_fake: Array[RunModule] = [FakeModule.new()]
	chapter2.modules = only_fake
	var run2: RunState = null
	for seed_ in range(1, 40):
		run2 = RunState.start(chapter2, seed_, c["items"], c["enemies"], c["sets"])
		if run2 != null:
			break
	if run2 != null:
		t.is_null(SafeModule.of(run2), "没列保险箱 = 这一局没有")
		var r := RunResult.settle(run2)
		t.check(r == null or r.safe_items.is_empty(), "结算也不认为有保险箱里的东西")
	_drop([run, run2])


static func run_registry_and_content(t: TestCase) -> void:
	t.begin("101 第 0 刀 · 注册表与内容：模块是构件（按 type 名造），章节 JSON 能列；难度机制走同一张表")
	t.check(RunRegistry.TABLES.has(&"run_module"), "注册表有 run_module 这张表")
	t.check(RunRegistry.has_type(&"run_module", &"safe"), "保险箱登记了")
	for type_name in [&"erosion", &"hunters"]:
		t.check(RunRegistry.has_type(&"run_module", type_name), "%s（069 的机制）在同一张表里" % type_name)
		t.check(RunRegistry.has_type(&"run_mechanic", type_name), "旧键名还认得 %s（别名）" % type_name)
	var made := RunRegistry.instantiate(&"run_module", &"safe")
	t.check(made is SafeModule and (made as SafeModule).id() == SafeModule.ID, "造得出来、id 对")
	t.check(ContentSchema.ABSTRACT_ROOTS.has(&"RunModule"), "导入器认得 Array[RunModule]（抽象基类 → 表）")
	# 章节 JSON 里列一条就能导进来
	var ctx := ContentImporter.Context.new()
	var report := ImportReport.new()
	# 拿真章节导出来的那份当底子（map_source 这种子对象的形状以导出器为准）
	var data := ContentExporter.dump(_content()["chapter"] as ChapterDef)
	data["id"] = "test_modules_chapter"
	data["modules"] = [{"type": "safe", "size": [4, 4]}]
	var ch := ContentImporter.import_chapter(data, ctx, report)
	t.check(ch != null and report.ok(), "章节带 modules 导得进来：%s" % report.to_text())
	if ch != null and not ch.modules.is_empty():
		var sm := ch.modules[0] as SafeModule
		t.check(sm != null and sm.size == Vector2i(4, 4), "参数（几格）按反射填进去了")
	# 往返：导出再导入一致
	if ch != null:
		var dumped := ContentExporter.dump(ch)
		t.check((dumped.get("modules", []) as Array).size() == 1, "导出带着 modules")
		var again := ContentImporter.import_chapter(dumped, ContentImporter.Context.new(), ImportReport.new())
		t.check(again != null and again.modules.size() == 1, "往返回来还在")


static func run_module_roster(t: TestCase) -> void:
	t.begin("101 第 1 刀 · 六个子系统都搬成了模块：默认清单里各一个、各自登记在注册表里有中文名、各自存一份在 modules[id] 下")
	var ids: Array[StringName] = [SafeModule.ID, NodeStorageModule.ID, CraftingModule.ID, BuffModule.ID, AltarModule.ID, CountdownModule.ID,
		BeltModule.ID, WearModule.ID, GrowthModule.ID, HonorModule.ID]     # 147 / 148 / 207 / 256
	var c := _content()
	var run: RunState = null
	for seed_ in range(1, 40):
		run = RunState.start(c["chapter"], seed_, c["items"], c["enemies"], c["sets"])
		if run != null:
			break
	if run == null:
		t.check(false, "开不出一局")
		return
	run.pick_spawn(run.map.entry_ids[0])
	var saved: Dictionary = run.to_dict()["modules"]
	for mid in ids:
		t.check(run.module(mid) != null, "默认清单里有 %s" % mid)
		t.check(RunRegistry.has_type(&"run_module", mid), "%s 登记在 run_module 表里" % mid)
		t.check(FieldText.TYPE_LABELS.has(String(mid)), "%s 在编辑器里有中文名" % mid)
		t.check(saved.has(String(mid)), "%s 在存档的 modules 下有自己那一份" % mid)
	# 顶层不再有任何一个子系统的键（都在 modules 下了）
	var top: Dictionary = run.to_dict()
	for key in ["safe", "safe_locked", "node_storages", "carry_in_value", "faith_rituals", "faith_stat_bonus", "altar_used"]:
		t.check(not top.has(key), "顶层不再有 %s" % key)
	t.check(not (top["buffs"] as Dictionary).has("map"), "一局里拿到的 buff 也不在 buffs.map 下了")
	# 读档：六个模块都把自己那份拿回去
	var back := RunState.from_dict(top, c["chapter"] as ChapterDef, c["items"], c["enemies"], c["sets"])
	t.not_null(back, "读得回来")
	if back != null:
		for mid in ids:
			t.check(back.module(mid) != null, "读回来的一局里也有 %s" % mid)
	_drop([run, back])


static func run_switches(t: TestCase) -> void:
	t.begin("模块开关 · 单关、全关、显式装入、续玩和旧档")
	var c := _content()
	var flags := {"wear": false, "hunters": false, "erosion": false, "belt": "false"}
	var run := RunState.start(c.chapter, 1, c.items, c.enemies, c.sets, [] as Array[StringName], {},
		[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: flags})
	t.not_null(run, "开局")
	if run == null:
		return
	flags.clear()
	run.install_modules()
	t.eq(run.module_status(&"wear").reason, "disabled", "读取快照，不受外部字典变化影响")
	t.check(not run.install_module(WearModule.new()), "不能绕过开关临时装入")
	t.check(not run.install_module(HunterMechanic.new()) and not run.install_module(ErosionMechanic.new()), "独立存档的难度机制同样受控")
	t.check(not run.hooks.has(&"belt_grant"), "错误配置不接线")
	t.check(HonorModule.of(run) != null, "军功还能独立运行")
	t.check(run.set_module_enabled(&"safe", false) and SafeModule.of(run) == null, "暂停托付")
	t.check(run.set_module_enabled(&"honor", false), "局中暂停")
	run.pick_spawn(run.map.entry_ids[0])
	var saved := run.to_dict()
	saved.modules["unknown"] = {"pending": true}
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(saved)), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "续玩")
	if back != null:
		t.eq(back.module_status(&"honor").reason, "paused", "暂停跟随存档")
		t.check(back.set_module_enabled(&"honor", true) and HonorModule.of(back) != null, "恢复")
		t.check(WearModule.of(back) == null, "没有补装关掉的模块")
		t.eq(back.to_dict().modules.unknown, {"pending": true}, "未知模块数据原样保留")
		back.dispose()
	saved.erase("module_switches")
	saved.erase("paused_modules")
	var old := RunState.from_dict(saved, c.chapter, c.items, c.enemies, c.sets)
	t.check(WearModule.of(old) != null and HonorModule.of(old) != null, "旧档兼容")
	if old != null:
		old.dispose()
	run.dispose()
	var roster := RunModules.standard()
	for m in roster:
		flags[String(m.id())] = false
		t.eq(RunModules.standard({String(m.id()): false}).size(), roster.size() - 1, "只关 %s" % m.id())
	t.check(RunModules.standard(flags).is_empty(), "全关")
	var bare := RunState.start(c.chapter, 1, c.items, c.enemies, c.sets, [] as Array[StringName], {},
		[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: flags})
	t.not_null(bare, "所有标准模块关闭仍能开局")
	if bare != null:
		bare.pick_spawn(bare.map.entry_ids[0])
		t.check(bare.modules.is_empty() and bare.to_dict().modules.is_empty(), "全关不造模块、不写模块进度")
		t.check(bare.hooks.player_spec() != null, "骨架仍能编译玩家")
		bare.travel.clock.spend(6)
		t.check(bare.set_module_enabled(&"countdown", true), "开局未装，首次启用")
		t.eq(CountdownModule.of(bare).spent(), 0, "首次启用从零开始")
		t.eq(bare.modules.size(), 1, "首次启用不带出同级模块")
		bare.dispose()
	for m in roster:
		flags[String(m.id())] = true
		var only := RunModules.standard(flags)
		t.check(only.size() == 1 and only[0].id() == m.id(), "单开 %s" % m.id())
		flags[String(m.id())] = false


static func run_pause(t: TestCase) -> void:
	t.begin("模块开关 · 暂停冻结信号和 hook，恢复复用原对象")
	var run := RunState.new()
	run.travel = MapTravel.new(null)
	run.install_module(BuffModule.new())
	run.install_module(FoodModule.new())
	run.install_module(BeltModule.new())
	var buff := BuffModule.of(run)
	buff.entries.append({"id": "test", "left": 3})
	var food := FoodModule.of(run)
	food.entries.append({"id": "test", "left": 3})
	for mid in [&"belt", &"buff"]:
		t.check(run.set_module_enabled(mid, false), "暂停 %s" % mid)
	t.check(not run.hooks.has(&"belt_use") and not run.hooks.remove_map_buff(&"test"), "暂停后 hook 不生效")
	run.travel.clock.spend(1)
	run.stepped.emit(1, &"step")
	t.eq(buff.entries[0].left, 3, "地图增益冻结")
	t.eq(food.entries[0].left, 2, "食物照常消耗")
	run.set_module_enabled(&"food", false)
	for i in 2:
		run.set_module_enabled(&"buff", true)
		run.set_module_enabled(&"belt", true)
	run.travel.clock.spend(1)
	run.stepped.emit(1, &"step")
	t.eq(food.entries[0].left, 2, "食物冻结")
	t.eq(buff.entries[0].left, 2, "重复开启也只扣一次")
	t.check(BuffModule.of(run) == buff and run.hooks.has_map_buff(&"test") and run.hooks.has(&"belt_use"), "原实例与 hook 恢复")
	run.dispose()


static func run_shared_chapter(t: TestCase) -> void:
	t.begin("模块开关 · 同一章节资源开两局，互不借用状态")
	var chapter := ChapterDef.new()
	chapter.modules.append(BuffModule.new())
	var first := RunState.new()
	var second := RunState.new()
	first.chapter = chapter
	second.chapter = chapter
	first.install_modules()
	BuffModule.of(first).entries.append({"id": "test", "left": 2})
	first.set_module_enabled(&"buff", false)
	second.install_modules()
	t.check(BuffModule.of(second) != null and not second.hooks.has_map_buff(&"test"), "第二局正常开启且没有第一局的增益")
	t.check(first.module(&"buff") == null and not first.hooks.has(&"has_map_buff"), "第一局仍暂停")
	first.dispose()
	second.dispose()


static func run_follow_config(t: TestCase) -> void:
	t.begin("配置跟随 · 20 个模块全关、跨存退冻结、逐个恢复、当前空表恢复默认")
	var hunters := preload("res://tests/run/test_hunters.gd")
	var c := hunters._content()
	var diff := hunters._difficulty([hunters._first_def(c).id] as Array[StringName])
	diff.mechanics.append(ErosionMechanic.new())
	var s := hunters._start(c, c.hunter_defs, diff)
	s.hunters.spawn()
	var h := s.hunters.alive()[0] as Hunter
	h.node_id = s.travel.current_id
	s.poke_hunters()
	t.check(s.events.pending.has("hunter"), "起点有猎手遭遇")
	s.travel.clock.spend(3)
	var before := s.travel.erosion.actions_left()
	var meal := MealModule.of(s)
	meal.meal = {"count": 1}
	meal.satiety = 4
	LevelModule.of(s).xp = 7
	var safe := SafeModule.of(s)
	var inst := ItemInstance.create(c.items.get_def(&"shortsword"))
	t.check(safe.inventory.try_add(inst, true), "托付物品入箱")
	safe.lock()
	var uid := inst.uid
	var stored := ItemInstance.create(c.items.get_def(&"shortsword"))
	var store_id := s.travel.current_id + 1
	NodeStorageModule.of(s).nodes[store_id] = [stored]
	var flags := {"hunters": false, "erosion": false}
	for m in RunModules.standard():
		flags[String(m.id())] = false
	t.eq(flags.size(), 21, "完整清单（GARDENER-02 加了园丁的田，KIT-01、KIT-03 加了器具、BAG-FIELD-01 和 BAG-PACK-02 加了有用途的背包）")
	var data := RunSave.to_text(s)
	var back := RunSave.from_text(data, c.items, c.enemies, c.sets, null, flags)
	back.difficulty = diff
	back.hunter_defs = c.hunter_defs
	back.install_modules()
	t.check(back.events.pending.is_empty(), "暂停猎手让出事件槽")
	t.check(back.hunters == null and back.travel.erosion == null, "两个难度机制都暂停")
	t.check(not back.board.growth_locks, "暂停期间不锁棋盘")
	for key in flags:
		t.eq(back.module_status(key).reason, "paused", "%s 读档挂起" % key)
	for hook in [&"commission_act", &"level_gain", &"extract_closed", &"entrust_open", &"bless_substitute", &"fight_hunter", &"belt_use", &"has_map_buff"]:
		t.check(not back.hooks.has(hook), "%s 停止服务" % hook)
	t.eq(back.hooks.level_gain(10), 0, "暂停不加经验")
	t.check(back._owned_now().any(func(it): return it.uid == uid), "暂停仍保留托付归属")
	var result := RunResult.estimate(back, false)
	t.eq(result.destinations[uid].target, "entrusted", "战败仍结算已托付物品")
	var snapshot := back.to_dict().modules as Dictionary
	back.travel.clock.spend(30)
	back.stepped.emit(1, &"wait")
	back.leaving.emit(1)
	back.arrived.emit(store_id, false)
	back.events.battle_finished.emit(back.current_node(), BattleResult.new(), true)
	# MOD-07：暂存停用时原有暂存仍可取回（到点即落地），其余模块不动
	var now_mods := back.to_dict().modules as Dictionary
	t.check(back.storage.has_item(stored.uid) and (now_mods.node_storage.nodes as Dictionary).is_empty(), "暂停的暂存到点仍取回")
	now_mods.erase("node_storage")
	snapshot.erase("node_storage")
	t.eq(now_mods, snapshot, "暂停期间信号不改模块状态")
	t.check(back.set_module_enabled(&"countdown", true), "单独恢复倒计时")
	t.eq(CountdownModule.of(back).spent(), 3, "不补扣暂停的 30 点")
	back.travel.clock.spend(2)
	t.eq(CountdownModule.of(back).spent(), 5, "恢复后继续扣")
	t.check(back.hunters == null and back.travel.erosion == null, "其他模块仍冻结")
	var again := RunSave.from_text(RunSave.to_text(back), c.items, c.enemies, c.sets, null, {})
	again.difficulty = diff
	again.hunter_defs = c.hunter_defs
	again.install_modules()
	t.eq(again.travel.erosion.actions_left(), before, "跨存退不补推侵蚀")
	t.eq(again.hunters.step_count(), 3, "猎手按自身进度恢复")
	t.eq(again.hunters.alive()[0].uid, h.uid, "猎手未重造")
	t.eq(int(again.events.pending.get("hunter", -1)), h.uid, "原地点恢复遭遇")
	t.eq(CountdownModule.of(again).spent(), 5, "不重复扣暂停时长")
	t.eq(MealModule.of(again).satiety, 4, "保留饱腹度")
	t.eq(LevelModule.of(again).xp, 7.0, "保留经验")
	t.check(SafeModule.of(again).is_sealed(uid), "托付状态恢复")
	t.check(again.storage.has_item(stored.uid), "取回的节点物品跟存档")
	for key in flags:
		t.check(again.module_status(key).enabled, "%s 当前配置覆盖原存档" % key)
		t.check(again.set_module_enabled(key, false) and not again.module_status(key).enabled, "%s 局中暂停" % key)
		t.check(again.set_module_enabled(key, true) and again.module_status(key).enabled, "%s 局中恢复" % key)
	again.set_module_enabled(&"node_storage", false)
	again.travel.current_id = store_id
	again.set_module_enabled(&"node_storage", true)
	t.check(again.storage.has_item(stored.uid), "暂停时回到暂存点，恢复时原物落地")
	t.check(NodeStorageModule.of(again).stored_at(store_id).is_empty(), "节点不再留副本")
	again.travel.clock.spend(1)
	t.eq(again.travel.erosion.actions_left(), before - 1, "恢复后侵蚀继续")
	t.eq(again.hunters.step_count(), 4, "恢复后猎手继续")
	s.dispose()
	back.dispose()
	again.dispose()


static func run_config_restart(t: TestCase) -> void:
	t.begin("配置跟随 · 独立设置文件和实际 GameFlow.continue_run")
	var support := preload("res://tests/run/flow_support.gd")
	var c := TestSupport.load_content("free_mode")
	var prefix := "follow_modules"
	var f := support.flow(c, prefix)
	var s := f.begin(c.chapter, null, 1)
	s.pick_spawn(s.map.entry_ids[0])
	LevelModule.of(s).xp = 11
	t.check(f.save(), "保存开启状态")
	t.check(not f.set_module_enabled(&"levle", false), "拒绝拼错的 ID")
	t.check(f.set_module_enabled(&"level", false), "改变配置并立即暂停")
	var second := support.flow(c, prefix, 10000.0, null, true)
	second.settings = GameSettings.load_from(second.settings_path)
	t.check(second.continue_run() and LevelModule.of(second.run) == null, "重启后按关闭配置读取")
	t.check(second.save(), "暂停后再存")
	second.module_switches = {}
	t.check(second.save_settings(), "清空覆盖")
	var third := support.flow(c, prefix, 10000.0, null, true)
	third.settings = GameSettings.load_from(third.settings_path)
	t.check(third.continue_run(), "再次重启")
	t.eq(LevelModule.of(third.run).xp, 11.0, "恢复原经验")
	_drop([s, f, second, third])
	support.cleanup(prefix)
