extends RefCounted
## MOD-04 A2：本局与持久修改、写失败回滚、持有引用绕不过暂停、混合存读两次、显式清除、全关一趟、最小接口。

const H := preload("res://tests/run/test_hunters.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/modules/module_manifest.gd")


static func _all_off() -> Dictionary:
	var flags := {}
	for id in M.ids():
		flags[String(id)] = false
	return flags


static func run_live_and_persist(t: TestCase) -> void:
	t.begin("MOD-04 A2 · 只改本局与持久修改、设置写失败回滚")
	var c := TestSupport.load_content("free_mode")
	var prefix := "mod04_persist"
	var f := S.flow(c, prefix)
	var s := f.begin(c.chapter, null, 1)
	t.not_null(s, "开局")
	if s == null:
		return
	s.pick_spawn(s.map.entry_ids[0])
	t.check(s.set_module_enabled(&"honor", false), "仅本局暂停军功")
	t.check(not f.module_switches.has("honor"), "本局暂停不写共享设置")
	t.eq(GameSettings.load_from(f.settings_path).module_switches.get("honor", null), null, "设置文件也没有")
	t.check(f.set_module_enabled(&"wear", false), "面板式修改")
	t.eq(f.module_switches.get("wear", null), false, "共享设置记下")
	t.eq(GameSettings.load_from(f.settings_path).module_switches.get("wear", null), false, "写进设置文件")
	t.eq(s.module_status(&"wear").reason, "paused", "当前局同时暂停")
	var good_path := f.settings_path
	f.settings_path = "/proc/mod04/settings.json"
	var before := f.module_switches.duplicate()
	t.check(not f.set_module_enabled(&"belt", false), "写失败返回 false")
	t.eq(f.module_switches, before, "共享设置回滚")
	t.check(s.module_status(&"belt").enabled, "当前局不变")
	t.check(not f.set_module_enabled(&"wear", true), "恢复同样写失败")
	t.eq(s.module_status(&"wear").reason, "paused", "写失败不恢复")
	f.settings_path = good_path
	t.check(f.set_module_enabled(&"wear", true) and s.module_status(&"wear").enabled, "写成功后恢复")
	t.check(f.save(), "存档")
	var g := S.flow(c, prefix, 10000.0, null, true)
	g.settings = GameSettings.load_from(g.settings_path)
	t.check(g.continue_run(), "正式续玩")
	if g.run != null:
		t.check(g.run.module_status(&"honor").enabled, "本局暂停不跟到正式续玩（按共享设置）")
		t.eq(g.run.module_manifest, M.VERSION, "续玩读同一版开关表")
	S.cleanup(prefix)


static func run_bypass(t: TestCase) -> void:
	t.begin("MOD-04 A2 · 持有引用、hook 与信号都绕不过暂停")
	var c := H._content()
	var diff := H._difficulty([H._first_def(c).id] as Array[StringName])
	diff.mechanics.append(ErosionMechanic.new())
	var s := H._start(c, c.hunter_defs, diff)
	t.not_null(s, "开局")
	if s == null:
		return
	var owned := {}
	for name in s.hooks._fns:
		var o: Object = (s.hooks._fns[name] as Callable).get_object()
		if o is RunModule:
			owned[name] = (o as RunModule).switch_id()
		elif o is HunterSystem:
			owned[name] = &"hunters"
	t.check(owned.size() >= 14, "模块 hook 都由模块自己的方法接（%d 条）" % owned.size())
	for name in owned:
		var mid: StringName = owned[name]
		s.set_module_enabled(mid, false)
		t.check(not s.hooks.has(name), "暂停 %s 后 %s 不可达" % [mid, name])
		s.set_module_enabled(mid, true)
		t.check(s.hooks.has(name), "恢复 %s 后 %s 回来" % [mid, name])
	var belt := BeltModule.of(s)
	var buff := BuffModule.of(s)
	var level := LevelModule.of(s)
	var held := [belt, buff, level]
	t.eq(belt.add(&"smoke_bomb", 2), 2, "暂停前放两个烟雾弹")
	var xp := level.xp
	for mid in [&"belt", &"buff", &"level"]:
		s.set_module_enabled(mid, false)
	t.eq(belt.add(&"smoke_bomb", 1), 0, "持有腰带引用也加不进")
	t.check(belt.use(&"smoke_bomb") != "", "持有腰带引用也用不了")
	t.eq(belt.count_of(&"smoke_bomb"), 2, "腰带存量不动")
	var any_buff: StringName = &""
	for bid in s.buff_defs:
		var d: RunBuffDef = s.buff_defs[bid]
		if d != null and d.is_map():
			any_buff = bid
			break
	t.check(any_buff == &"" or not buff.grant(any_buff), "持有增益引用也发不出地图增益")
	t.eq(level.gain(50.0, &"probe"), 0.0, "持有经验引用也加不了经验")
	t.eq(level.xp, xp, "经验不动")
	t.check(BeltModule.of(s) == null and LevelModule.of(s) == null, "按 ID 取不到暂停的模块")
	var snap := s.to_dict().modules as Dictionary
	s.travel.clock.spend(4)
	s.stepped.emit(1, &"step")
	s.arrived.emit(s.travel.current_id, false)
	t.eq((s.to_dict().modules as Dictionary)["buff"], snap["buff"], "匿名信号回调不推进暂停的增益")
	for m in held:
		s.set_module_enabled((m as RunModule).switch_id(), true)
	t.check(BeltModule.of(s) == belt and LevelModule.of(s) == level, "恢复原实例")
	t.eq(belt.count_of(&"smoke_bomb"), 2, "恢复后存量原样")
	s.dispose()


static func run_mixed_save(t: TestCase) -> void:
	t.begin("MOD-04 A2 · 未知键 + 暂停中有状态模块 + 运行中模块，同档存读两次再恢复")
	var c := H._content()
	var diff := H._difficulty([H._first_def(c).id] as Array[StringName])
	diff.mechanics.append(ErosionMechanic.new())
	var s := H._start(c, c.hunter_defs, diff)
	t.not_null(s, "开局")
	if s == null:
		return
	LevelModule.of(s).xp = 9
	BeltModule.of(s).add(&"smoke_bomb", 3)
	var safe := SafeModule.of(s)
	var inst := ItemInstance.create(c.items.get_def(&"shortsword"))
	t.check(safe.inventory.try_add(inst, true) and safe.lock(), "托付并封存")
	s.trades.append({"index": 1, "node": s.travel.current_id, "bought": [], "sold": [], "paid": 3, "change": 0})
	s.travel.clock.spend(2)
	var cd0 := CountdownModule.of(s).spent()
	var events := [0]
	s.module_enabled_changed.connect(func(_m, _on): events[0] += 1)
	for mid in [&"level", &"belt", &"safe", &"countdown"]:
		t.check(s.set_module_enabled(mid, false), "暂停 %s" % mid)
	t.eq(events[0], 4, "四次暂停四个事件")
	t.check(not s.set_module_enabled(&"level", false) or events[0] == 4, "重复暂停不再发事件")
	t.eq(events[0], 4, "事件次数不变")
	var d := s.to_dict()
	d.modules["future_mod"] = {"left": 5}
	d.module_switches["future_mod"] = false
	var flags := {"level": false, "belt": false, "safe": false, "countdown": false, "future_mod": false}
	var text := JSON.stringify(d)
	var back: RunState = null
	for pass_no in 2:
		back = RunSave.from_text(text, c.items, c.enemies, c.sets, null, flags)
		back.difficulty = diff
		back.hunter_defs = c.hunter_defs
		back.install_modules()
		back.travel.clock.spend(5)
		t.eq(back.module_status(&"level").reason, "paused", "第 %d 次：经验仍暂停" % (pass_no + 1))
		t.check(back.module_status(&"buff").enabled, "第 %d 次：增益在跑" % (pass_no + 1))
		t.eq(back.to_dict().modules.future_mod, {"left": 5.0}, "第 %d 次：未知模块原样" % (pass_no + 1))
		t.eq(back.to_dict().module_switches.get("future_mod", null), false, "第 %d 次：设置里的未知开关键原样" % (pass_no + 1))
		t.eq(back.trades.size(), 1, "第 %d 次：待结交易保留" % (pass_no + 1))
		t.eq(RunResult.estimate(back, false).destinations[inst.uid].target, "entrusted", "第 %d 次：托付暂停仍按托付结算" % (pass_no + 1))
		t.eq(back.to_dict().module_manifest, M.VERSION, "第 %d 次：写同一版本" % (pass_no + 1))
		text = RunSave.to_text(back)
		if pass_no == 0:
			back.dispose()
	var count := [0]
	back.module_enabled_changed.connect(func(_m, _on): count[0] += 1)
	for mid in [&"level", &"belt", &"safe", &"countdown"]:
		t.check(back.set_module_enabled(mid, true), "恢复 %s" % mid)
		t.check(back.set_module_enabled(mid, true), "重复恢复 %s" % mid)
	t.eq(count[0], 4, "恢复只发四次事件")
	t.eq(LevelModule.of(back).xp, 9.0, "经验原值")
	t.eq(BeltModule.of(back).count_of(&"smoke_bomb"), 3, "腰带原值")
	t.check(SafeModule.of(back).is_sealed(inst.uid), "托付原样")
	t.eq(CountdownModule.of(back).spent(), cd0, "倒计时不补算两次存读间的 10 步")
	t.check(not back.drop_module_state(&"level"), "已装模块不能从外面清")
	t.check(back.drop_module_state(&"future_mod"), "显式清除未知模块数据")
	var again := RunSave.from_text(RunSave.to_text(back), c.items, c.enemies, c.sets, null, {})
	var third := RunSave.from_text(RunSave.to_text(again), c.items, c.enemies, c.sets, null, {})
	t.check(not third.to_dict().modules.has("future_mod"), "清除后两次存读不复活")
	t.eq(third.to_dict().module_switches.get("future_mod", null), null, "空表正式读档不带回未知开关")
	var replay := RunSave.from_text(text, c.items, c.enemies, c.sets)
	t.eq(replay.module_status(&"level").reason, "paused", "回放按存档快照")
	var old := back.to_dict()
	for k in ["module_switches", "paused_modules", "module_skipped", "module_manifest"]:
		old.erase(k)
	var legacy := RunState.from_dict(JSON.parse_string(JSON.stringify(old)), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(legacy, "旧档可读")
	if legacy != null:
		t.eq(legacy.module_manifest, 0, "旧档版本 0")
		t.check(LevelModule.of(legacy) != null and LevelModule.of(legacy).xp == 9.0, "旧档模块照常")
		t.eq(int(legacy.to_dict().module_manifest), M.VERSION, "旧档再存写当前版本")
		legacy.dispose()
	for x in [s, back, again, third, replay]:
		x.dispose()


static func run_all_off_trip(t: TestCase) -> void:
	t.begin("MOD-04 A2 · 16 项全关走完一趟：落点、移动、撤离、结算")
	var c := TestSupport.load_content("free_mode")
	var prefix := "mod04_alloff"
	var f := S.flow(c, prefix)
	f.module_switches = _all_off()
	t.check(f.save_settings(), "写全关配置")
	var s := f.begin(c.chapter, null, 1)
	t.not_null(s, "全关开局")
	if s == null:
		return
	var view := M.view(s)
	t.eq(view.version, M.VERSION, "接口版本")
	t.check(view.on.values().all(func(v): return not v), "接口里 16 项全关")
	# KIT-01、KIT-03 的器具和有用途的背包只是道具效果，不在 16 项开关里，一直挂着
	t.check(s.modules.values().all(func(m: RunModule) -> bool: return m is KitModule or m is TradeKitModule or m is FieldBagModule or m is PackBagModule or m is GardenModule) and s.hunters == null, "没有模块实例")
	t.check(f.pick_spawn(s.map.entry_ids[0]), "选落点")
	S.settle(f)
	var target := -1
	var best := 1 << 30
	var dist := MapNavigator.distance_map(s.map, s.travel.current_id)
	for id in s.map.node_ids():
		if s.map.get_node(id).type == &"extract" and dist.has(id) and int(dist[id]) < best:
			best = int(dist[id])
			target = id
	t.check(target >= 0, "有可达撤离点")
	t.check(S.walk_to(f, target), "走到撤离点")
	t.check(f.extract(), "撤离")
	S.settle(f)
	t.check(f.result != null and f.result.is_extracted(), "全关成功撤离")
	S.cleanup(prefix)


static func run_view(t: TestCase) -> void:
	t.begin("MOD-04 A2 · 最小接口 view / is_on 与暂停同步")
	t.eq(M.view(null).on.size(), 16, "没有局也列 16 项")
	t.check(not M.is_on(null, &"belt"), "没有局一律关")
	var c := H._content()
	var s := H._start(c, c.hunter_defs, H._difficulty([H._first_def(c).id] as Array[StringName]))
	t.check(M.is_on(s, &"belt") and M.is_on(s, &"hunters"), "运行中为开")
	t.check(not M.is_on(s, &"erosion"), "难度没列的机制为关")
	t.eq(M.view(s).reason.erosion, "not_installed", "原因 not_installed")
	s.set_module_enabled(&"belt", false)
	t.check(not M.is_on(s, &"belt"), "暂停后查询为关")
	t.eq(M.view(s).reason.belt, "paused", "原因 paused")
	s.dispose()
