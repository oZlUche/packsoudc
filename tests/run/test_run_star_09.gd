extends RefCounted


static func run_star(t: TestCase) -> void:
	t.begin("经尺 · 正式布局开局与开战提交")
	var c := TestSupport.load_content()
	var layout := [{"id":"bag_star_ruler","origin":[0,0],"state":{"star_loan":true}},
		{"id":"whetstone","origin":[0,0]}, {"id":"whetstone","origin":[2,0]}]
	var s := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, layout)
	t.check(s.pick_spawn(s.map.entry_ids[0]), "出生")
	t.check(not c.items.ids().has(&"bag_star_ruler"), "不投放")
	var core := s.star_core
	t.check(s.board.get_item(core.active_uid).is_pinned(), "借件身份")
	s.compile_player(true)
	s.compile_player()
	t.eq(core.distance._last_ids[0], "", "预估不写锁")
	var actual := s.hooks.battle_player_spec()
	if OS.get_cmdline_user_args().has("--run-star-09"):
		var enemy := BattleCompiler.compile(null, CompileInput.of(CombatantBaseline.with_hp(100)))
		var fight := BattleSim.run(actual, enemy, RandomNumberGenerator.new(), 1.0)
		t.eq(fight.initial.sides[0].resources.armor[0], 8, "正式编译初始甲")
		t.eq(core.distance._last_ids[0], "AA", "首次免费且记名")
		var saved := RunSave.to_text(s)
		var again := RunSave.from_text(saved, c.items, c.enemies, c.sets)
		t.eq(again.star_core.distance._last_ids[0], "AA", "零步记名")
		again.dispose()
		t.check(s.board.place(ItemInstance.create(c.items.get_def(&"bandage")), Vector2i.RIGHT), "插纱布")
		s.hooks.battle_player_spec()
		t.eq(core.distance.remaining(0), 4, "换名")
		for extracted in [false, true]:
			var summary := RunResult.estimate(s, extracted)
			t.check(not summary.destinations.has(core.borrowed_uid), "结算回收经尺")
			t.eq(summary.carried.size(), 3 if extracted else 0, "自有物品按结算处理")
		s.travel.free_step_every = 1
		s.travel.paid_steps = 1
		t.check(s.travel.next_step_free(), "免费步")
		t.check(s.step_to(s.travel.available_moves()[0]), "实走一格")
		t.eq(core.distance.remaining(0), 3, "免费步减锁")
		core.set_enabled("AA", false)
		again = RunSave.from_text(RunSave.to_text(s), c.items, c.enemies, c.sets)
		t.eq(again.star_core.distance.remaining(0), 3, "续玩保留里程")
		t.check(again.star_core.disabled.has("AA"), "保留停用")
		again.dispose()
	else:
		t.eq(core.distance._last_ids[0], "", "默认关闭")
	s.dispose()
