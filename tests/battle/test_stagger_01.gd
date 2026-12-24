## STAGGER-01：错峰装填 —— 只挪第一次、件数和档位的上限、带动别件的不能调、存读和回放、准备界面上的字
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")
const Call := preload("res://tests/battle/test_p04_call.gd")
const Level := preload("res://tests/run/test_level_372.gd")


## 两把短剑一把长剑，互不相干
static func _board(db: ItemDatabase) -> Dictionary:
	var g := U1._board()
	return {"g": g, "a": U1._put(g, db, &"shortsword", Vector2i(0, 0)), "b": U1._put(g, db, &"shortsword", Vector2i(3, 0)), "c": U1._put(g, db, &"longsword", Vector2i(6, 0))}


static func _spec(g: GridInventory) -> CombatantSpec:
	return H._steady(U1._spec(g, 100000.0, 1000.0, 100.0))


static func _times(r: BattleResult, uid: int) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid) \
		.map(func(e: BattleEvent) -> float: return snappedf(StatMath.to_float(e.time), 0.01))


static func run_delay(t: TestCase) -> void:
	t.begin("STAGGER-01 · 0.25 / 0.5 / 0.75 秒：每一下都整体晚这么多，间隔不变，不补发；别的件不动")
	var db := U1._db()
	var d := _board(db)
	var g: GridInventory = d["g"]
	var was := U1._fight(_spec(g), U1._dummy(), 9.6)
	var a0 := _times(was, d["a"].uid)
	t.eq(a0, _times(was, d["b"].uid), "没调：两把同一刻出手")
	for n in [1, 2, 3]:
		t.check(Stagger.put(g, d["a"], n, 3), "调 %d 档" % n)
		var spec := _spec(g)
		var r := U1._fight(spec, U1._dummy(), 9.6)
		var a := _times(r, d["a"].uid)
		var want := a0.map(func(v: float) -> float: return snappedf(v + n * 0.25, 0.01)).filter(func(v: float) -> bool: return v <= 9.6)
		t.eq(a, want, "%s 秒：每下都晚这么多" % (n * 0.25))
		t.check(a.size() <= a0.size(), "没有补发")
		t.eq([_times(r, d["b"].uid), _times(r, d["c"].uid)], [a0, _times(was, d["c"].uid)], "另外两把照旧")
		t.eq(Stagger.first_times(spec), {d["a"].uid: a[0]}, "预告的第一次和真打一致")
		t.eq(StatMath.to_float(int(r.initial["cooldowns"][0][d["a"].uid])), a[0], "回放的冷却圈从头就按这个走")
	Stagger.put(g, d["a"], 0, 3)
	t.eq(U1._fight(_spec(g), U1._dummy(), 9.6).log.map(func(e: BattleEvent) -> String: return str([e.time, e.name, e.side, e.payload])),
		was.log.map(func(e: BattleEvent) -> String: return str([e.time, e.name, e.side, e.payload])), "调回照常：逐条一样")


static func run_haste(t: TestCase) -> void:
	t.begin("STAGGER-01 · 有急速时挪的还是那么多；弓也能调")
	var db := U1._db()
	var g := U1._board()
	var bow := U1._put(g, db, &"shortbow", Vector2i(0, 0))
	var base := _spec(g)
	for it: CompiledItem in base.items:
		it.stats.ensure(BattleStats.HASTE).base = StatMath.from_float(1.5)
	var first: float = _times(U1._fight(base, U1._dummy(), 5.0), bow.uid)[0]
	t.check(Stagger.put(g, bow, 2, 2), "短弓能调")
	var late := _spec(g)
	for it: CompiledItem in late.items:
		it.stats.ensure(BattleStats.HASTE).base = StatMath.from_float(1.5)
	t.check(absf(float(_times(U1._fight(late, U1._dummy(), 5.0), bow.uid)[0]) - first - 0.5) <= 0.011, "晚 0.5 秒")


static func run_limits(t: TestCase) -> void:
	t.begin("STAGGER-01 · 上限：Ⅰ 只有 0.25、一件；Ⅱ 到 0.5、一件；Ⅲ 到 0.75、两件")
	var db := U1._db()
	for row in [[1, 1, 1], [2, 2, 1], [3, 3, 2]]:
		var d := _board(db)
		var g: GridInventory = d["g"]
		var lv: int = row[0]
		t.check(not Stagger.put(g, d["a"], int(row[1]) + 1, lv), "%d 级不能再多一档" % lv)
		t.check(Stagger.put(g, d["a"], row[1], lv), "%d 级最多 %d 档" % [lv, row[1]])
		t.eq(Stagger.put(g, d["b"], 1, lv), int(row[2]) == 2, "%d 级第二件" % lv)
		t.check(not Stagger.put(g, d["c"], 1, lv) or lv < 3 and Stagger.tuned(g).size() == 1, "%d 级再多不行" % lv)
		t.eq(Stagger.tuned(g).size(), row[2], "%d 级一共 %d 件" % [lv, row[2]])
	var d2 := _board(db)
	for k in ["a", "b", "c"]:
		d2[k].state[Stagger.KEY] = {"n": 1, "lv": 1}
	var spec := _spec(d2["g"])
	t.eq(spec.items.filter(func(i: CompiledItem) -> bool: return i.late > 0).map(func(i: CompiledItem) -> int: return i.source_uid), [d2["a"].uid], "分几次调、凑到一盘的：只算前一件")
	t.check(not Stagger.fits(db.get_def(&"round_shield")) and not Stagger.fits(db.get_def(&"bag_leather")), "不是定时武器的不能调")


static func run_calls(t: TestCase) -> void:
	t.begin("STAGGER-01 · 带动别件的不能调；等着被带动的调过也不算")
	var db := U1._db()
	var g := U1._board()
	var call := CallItem.new()
	var driver := ItemInstance.create(Call._def(&"p04_driver", [Call._rule(OnSchedule.new(), 1.0, [call])]))
	var callee := U1._put(g, db, &"shortsword", Vector2i(2, 0))
	var x: int = callee.cells().map(func(c: Vector2i) -> int: return c.x).max()
	t.check(g.place(driver, Vector2i(2 + x + 1, 0), 0), "摆上")
	t.check(not Stagger.fits(driver.def) and Stagger.action(g, driver, 3) == null, "带动别件的没有这颗")
	t.check(Stagger.put(g, callee, 2, 3), "短剑调上")
	var spec := _spec(g)
	t.eq([spec.item_of(callee.uid).stopped, spec.item_of(callee.uid).late, Stagger.first_times(spec)], [true, 0, {}], "被带动：不挪、不写时间")


static func run_saved(t: TestCase) -> void:
	t.begin("STAGGER-01 · 存读还在，坏的去掉；诊断包来回一样，没调过的不多一个字；照上回再来认得出")
	var db := U1._db()
	var d := _board(db)
	var a: ItemInstance = d["a"]
	var mark := RepeatTrip.mark_of(a)
	Stagger.put(d["g"], a, 2, 3)
	t.eq(RepeatTrip.mark_of(a), mark, "还是同一件")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), db)
	t.eq(back.state[Stagger.KEY], {"n": 2, "lv": 3}, "存读")
	for bad: Variant in [{"n": 2, "lv": 1}, {"n": 4, "lv": 3}, {"n": 0.5, "lv": 3}, {"n": 1}, "x", {"n": 1, "lv": 9}]:
		var raw := a.to_dict()
		raw["state"][Stagger.KEY] = bad
		t.check(not ItemInstance.from_dict(raw, db).state.has(Stagger.KEY), "%s 去掉" % str(bad))
	var rules: Array[AbilityRule] = []
	var row := BattleInputCodec.encode(_spec(d["g"]), rules, {})
	var packed: Dictionary = JSON.parse_string(JSON.stringify(row))
	t.eq(BattleInputCodec.decode(packed, rules).item_of(a.uid).late, StatMath.from_float(0.5), "诊断包带着")
	Stagger.put(d["g"], a, 0, 3)
	t.check(not JSON.stringify(BattleInputCodec.encode(_spec(d["g"]), [] as Array[AbilityRule], {})).contains("\"late\""), "没调过不写")


static func run_module(t: TestCase) -> void:
	t.begin("STAGGER-01 · 没研究：没有模块、没有按钮；研究了跟着这一局存读")
	var plain := Level._start(1)
	t.check(StaggerModule.level_of(plain) == 0 and not plain.to_dict()["modules"].has("stagger"), "没装")
	var run := Level._start(1)
	run.module_inputs[String(StaggerModule.ID)] = {"level": 2}
	t.check(StaggerModule.wanted(run), "出发时带着级数就装")
	run.install_module(StaggerModule.new())
	t.eq([StaggerModule.level_of(run), run.to_dict()["modules"]["stagger"]], [2, {"level": 2}], "记着 2 级")
	var again := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	t.eq(StaggerModule.level_of(again), 2, "读回还是 2 级")
	var tech := load(ContentPaths.asset_file("techs", "stagger")) as TechDef
	t.eq([tech.requires, tech.max_level(), tech.is_mechanism()], [[&"shop_refresh"] as Array[StringName], 3, true], "接在换货后面，三级")
	for i in 3:
		t.check(not tech.effect.describe_level(i + 1).begins_with("techrule."), "第 %d 级有说明" % (i + 1))


static func frame_panel(t: TestCase, root: Window) -> void:
	t.begin("STAGGER-01 · 准备界面：按一下晚一档，转一圈回到照常；棋盘上写第几秒；满了灰着写是哪件")
	var run := Level._start(1)
	run.module_inputs[String(StaggerModule.ID)] = {"level": 1}
	run.install_module(StaggerModule.new())
	var d := {}
	run.board = GridInventory.new(Vector2i(8, 6), 0, false)
	for row in [["a", 0], ["b", 3]]:
		d[row[0]] = ItemInstance.create(run.items.get_def(&"shortsword"))
		run.board.place(d[row[0]], Vector2i(row[1], 0), 0)
	var p = preload("res://ui/game/inventory_panel.gd").new()
	p.setup(run, ThemeDB.fallback_font)
	root.add_child(p)
	var pick := func(k: String) -> ItemActions.Action:
		for x: ItemActions.Action in p.board_actions(d[k].uid):
			if x.id == &"stagger":
				return x
		return null
	t.eq(p.board_view.first_marks, {}, "没调：什么都不写")
	var act: ItemActions.Action = pick.call("a")
	t.eq(act.label, UiText.t("stagger.late") % "0.25", "写着晚几秒")
	act.run.call()
	var first: float = Stagger.first_times(run.compile_player())[d["a"].uid]
	t.eq(p.board_view.first_marks, {d["a"].uid: UiText.t("stagger.mark") % Stagger.sec(first)}, "棋盘上写着第几秒")
	t.check(ItemTooltip.describe_full(d["a"], run.board)["text"].contains(UiText.t("stagger.tip") % "0.25"), "悬浮窗也写")
	var other: ItemActions.Action = pick.call("b")
	t.check(not other.enabled and other.reason.contains(Names.of_item(d["a"])), "第二件灰着，写是哪件占着")
	act = pick.call("a")
	t.eq(act.label, UiText.t("stagger.normal"), "再按回照常")
	act.run.call()
	t.eq([p.board_view.first_marks, d["a"].state.has(Stagger.KEY), pick.call("b").enabled], [{}, false, true], "清掉")
	p.free()
