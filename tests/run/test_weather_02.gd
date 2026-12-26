extends RefCounted
## WEATHER-02 每张图自己的天候（docs/plans/2026-12-23-weather-by-map.md）：只在自己那张图抽得到；好处坏处照出发页写的来；
## 暖冬断路后读档仍断、谁也不会被困住；晴天什么都不变。200 个种子的整图检查在 tools/weather_02_check.gd

const WALK := 40


static func run(t: TestCase) -> void:
	_roll(t)
	_glow(t)
	_slow(t)
	_slow_quote(t)
	_updraft(t)
	_updraft_sign(t)
	_water(t)
	_mild(t)
	_mild_ahead(t)
	_sap(t)
	_clear(t)


static func _load(id: StringName) -> TestSupport.Content:
	return TestSupport.load_content(String(id), ["events", "loadouts", "characters", "meta_rules"])


static func start(c: TestSupport.Content, kind: StringName, seed_: int = 3) -> RunState:
	var r := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], c.characters[0], [], null, {}, &"",
		{Weather.INPUT: String(kind)} if kind != &"" else {})
	r.pick_spawn(r.map.entry_ids[0])
	return r


static func _reload(r: RunState, c: TestSupport.Content) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), c.chapter, c.items, c.enemies, c.sets)


## 走一步，点上的事都收掉
static func step(r: RunState, to: int) -> bool:
	r.close_sessions()
	r.events.pending = {}
	r.events.pending_battle = {}
	r.pending_loot = null
	return r.step_to(to)


static func _types(r: RunState) -> Dictionary:
	var n := {}
	for id in r.map.node_ids():
		var k := r.map.get_node(id).type
		n[k] = int(n.get(k, 0)) + 1
	return n


static func _roll(t: TestCase) -> void:
	t.begin("WEATHER-02 · 专属的只在自己那张图抽得到，和通用的等概率")
	for ch: StringName in Weather.OWN:
		var seen := {}
		for i in 600:
			var k := Weather.roll(ch, i, "r", &"", true)
			seen[k] = int(seen.get(k, 0)) + 1
		var mine: StringName = Weather.OWN[ch]
		t.check(absi(int(seen.get(mine, 0)) - 60) < 30, "%s 抽到 %s（%s）" % [ch, mine, seen])
		t.eq(seen.size(), 6, "晴天、通用四种和自己那一种，没有别的图的")
	var again := false
	for i in 200:
		again = again or Weather.roll(&"frozen_ford", i, "r", Weather.MILD, true) == Weather.MILD
	t.check(not again, "不连着两趟同一种")


static func _glow(t: TestCase) -> void:
	t.begin("WEATHER-02 · 旧阵回光：多一处休息点，宝箱够两处时换宝箱，不够换搜索点；换来的神坛能开")
	var c := _load(&"free_mode")
	var by := {"chest": 0, "search": 0}
	for s in 12:
		var a := start(c, &"", s)
		var b := start(c, Weather.GLOW, s)
		var x := _types(a)
		var y := _types(b)
		var from := &"chest" if int(x.get(&"chest", 0)) >= 2 else &"search"
		by[String(from)] += 1
		t.eq([int(y.get(&"rest", 0)) - int(x.get(&"rest", 0)), int(y.get(from, 0)) - int(x.get(from, 0))], [1, -1], "种子 %d" % s)
		for id in b.map.node_ids():
			if b.map.get_node(id).type == &"rest" and a.map.get_node(id).type != &"rest":
				t.eq(String(b.map.get_node(id).content.get("event", "")), "rest_default", "和别的休息点一样")
		a.dispose()
		b.dispose()
	t.check(by["chest"] > 0 and by["search"] > 0, "两种换法都遇到了 %s" % by)


static func _slow(t: TestCase) -> void:
	t.begin("WEATHER-02 · 钟走慢了：倒计时多 10%，出发页同一个数；商店少 2 件货")
	var c := _load(&"clockwork_hourglass")
	var a := start(c, &"")
	var b := start(c, Weather.SLOW)
	var plain := CountdownModule.of(a).limit()
	t.eq(CountdownModule.of(b).limit(), roundi(plain * 1.10), "%d → %d" % [plain, CountdownModule.of(b).limit()])
	t.eq(CountdownModule.limit_for(c.chapter, b.scale_id(), 0, Weather.SLOW), CountdownModule.of(b).limit(), "出发页的数")
	var back := _reload(b, c)
	t.eq(CountdownModule.of(back).limit(), CountdownModule.of(b).limit(), "读档一样")
	for r: RunState in [a, b, back]:
		r.dispose()
	var f := NodeTrial.new_flow("user://test_weather02_trial")
	var goods: Array[int] = []
	for sky: String in ["", "slow_bells"]:
		t.eq(NodeTrial.enter(f, {"kind": "shop", "weather": sky, "seed": 5}), "", "进店")
		goods.append(f.run.events.current_shop.board.items().size())
	t.eq(goods[1], goods[0] - 2, "%d → %d 件货" % goods)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _slow_quote(t: TestCase) -> void:
	t.begin("WEATHER-02 · 钟走慢了：沿途报价说的那一类，和真开店以后摆得最多的一样")
	var c := _load(&"clockwork_hourglass")
	var shops := 0
	for s in 16:
		var r := start(c, Weather.SLOW, s)
		var quote := RouteQuoteModule.new()
		r.install_module(quote)
		for id in r.map.node_ids():
			var node := r.map.get_node(id)
			if node.type != &"shop" or OddShop.of(node) != &"":
				continue
			var told := quote.stock_kind(node)
			r.events._open_shop(node)
			var count := {}
			var goods := r.events.current_shop.board.items()
			for offer in r.events.current_shop.offers:
				goods.append_array((offer["board"] as GridInventory).items())
			for inst: ItemInstance in goods:
				var k := GridTidy.kind_of(inst.def)
				count[k] = int(count.get(k, 0)) + 1
			t.eq(count.get(told, 0), count.values().max(), "种子 %d 的店 %d" % [s, id])
			shops += 1
			break
		r.close_sessions()
		r.dispose()
	t.check(shops >= 10, "看了 %d 家" % shops)


static func _updraft(t: TestCase) -> void:
	t.begin("WEATHER-02 · 上升风：登高的那一步不花时间，横着走照花，预告和真走一样；半山撤离早关一层，路过之前浮窗就写明")
	var c := _load(&"thunder_ridge")
	var a := start(c, &"")
	var r := start(c, Weather.UPDRAFT)
	var at := CountdownModule.of(r).closing_extract_id()
	var rows := int(r.map.layout_meta["rows"])
	var limit := CountdownModule.of(r).limit()
	@warning_ignore("integer_division")
	t.eq([PaidExtracts.closes_at(a.map.get_node(at)), PaidExtracts.closes_at(r.map.get_node(at))], [limit / 2, limit / 2 + limit / rows / 4], "倒计时剩多少时关")
	t.check(NodeTooltip.text_for(r, r.chapter, r.map.get_node(at)).contains(str(PaidExtracts.closes_at(r.map.get_node(at)))), "还没走到，浮窗已经写了")
	var seen := {"up": 0, "flat": 0}
	for i in 14:
		var from := r.travel.current_id
		var moves := r.travel.available_moves()
		if moves.is_empty() or r.is_over():
			break
		var to := moves[i % moves.size()]
		var up := Weather.climbs(r, MapNavigator.resolve_step(r.map, from, to))
		var told := int(ActionPreview.of(r, [to] as Array[int]).get(ActionPreview.ACTIONS, -1))
		var was := r.travel.clock.total
		if not step(r, to):
			break
		seen["up" if up else "flat"] += 1
		t.eq([r.travel.clock.total - was, told if told >= 0 else 0 if up else 1], [0 if up else 1, 0 if up else 1], "%d → %d %s" % [from, to, "登高" if up else "横走"])
	t.check(seen["up"] > 1 and seen["flat"] > 0, "两种都走过 %s" % seen)
	a.dispose()
	r.dispose()


static func _updraft_sign(t: TestCase) -> void:
	t.begin("WEATHER-02 · 上升风：登高本来就不花时间，不用掉牌子上的「往前走」；横着走才用掉")
	var c := _load(&"thunder_ridge")
	var r := start(c, Weather.UPDRAFT)
	var seen := {}
	for id in r.map.node_ids():
		for to in r.map.neighbors(id):
			var walk := MapNavigator.resolve_step(r.map, id, to)
			if walk == null or walk.kind != MoveIntent.STEP:
				continue
			var row := {"i": 0, "node": id, "tiles": [[RoadSigns.ONWARD, 0]], "used": []}
			r.map.layout_meta[RoadSigns.KEY] = {"up": [row]}
			r.wire_free_steps()
			var up := Weather.climbs(r, walk)
			var cost := int(r.travel.cost_of(walk))
			if r.travel.quote(walk, r.travel.paid_steps).get("sign", false):
				RoadSigns.set_out(r, walk)
			RoadSigns.moved(r, walk)
			if cost != 0 or (row["used"] as Array).is_empty() != up:
				t.check(false, "%d → %d：花 %d，用掉 %s" % [id, to, cost, row["used"]])
			seen[up] = true
	t.eq(seen.size(), 2, "登高、横走都试过")
	r.dispose()


static func _water(t: TestCase) -> void:
	t.begin("WEATHER-02 · 水退了：最深那层多搜 1 次，最浅那层少搜 1 次、至少 1 次，中间不变")
	var c := _load(&"sunken_mine")
	var a := start(c, &"")
	var b := start(c, Weather.LOW_WATER)
	var rows := {}
	for id in a.map.node_ids():
		if a.map.get_node(id).type == &"search":
			rows[int(a.map.get_node(id).layout["row"])] = true
	var got := {}
	for id in a.map.node_ids():
		var n := a.map.get_node(id)
		if n.type != &"search":
			continue
		var row := int(n.layout["row"])
		var was := a.events._search_session(n).max_total()
		var now := b.events._search_session(b.map.get_node(id)).max_total()
		var want := was + 1 if row == int(rows.keys().max()) else (maxi(1, was - 1) if row == int(rows.keys().min()) else was)
		t.eq(now, want, "第 %d 层 %d → %d" % [row, was, now])
		got[now - was] = true
	t.check(got.has(1) and got.has(-1), "多的少的都有")
	var s := SearchSession.new(a.map.get_node(a.map.entry_ids[0]), null, c.items, null)
	s.extra_searches = 1
	s.water_searches = -1
	t.eq(s.max_total(), 1, "只有 1 次的不再少")
	a.dispose()
	b.dispose()


static func _mild(t: TestCase) -> void:
	t.begin("WEATHER-02 · 暖冬：6 步涨一级寒意；冰面走过就断，读档仍断；断不得的那条不断，谁都不会被困住")
	var c := _load(&"frozen_ford")
	var dry := start(c, &"")
	t.eq(ChillModule.of(dry).rule.steps_per_level, 3, "晴天 3 步")
	dry.dispose()
	var broke := 0
	var kept := 0
	for s in 6:
		var r := start(c, Weather.MILD, s)
		t.eq(ChillModule.of(r).rule.steps_per_level, 6, "暖冬 6 步")
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		for i in WALK:
			var moves := r.travel.available_moves()
			var ice := moves.filter(func(m: int) -> bool: return Weather.is_ice(r.map, r.map.edge_between(r.travel.current_id, m)))
			var pool: Array = ice if not ice.is_empty() else moves
			var intent := MapNavigator.resolve_step(r.map, r.travel.current_id, pool[rng.randi_range(0, pool.size() - 1)])
			var was := r.map.edges.size()
			Weather.melt(r, intent)
			r.travel.current_id = intent.to_id
			broke += was - r.map.edges.size()
			kept += int(was == r.map.edges.size() and not ice.is_empty())
			if was - r.map.edges.size() > 0 and Weather.is_ice(r.map, r.map.edge_between(intent.from_id, intent.to_id)):
				t.check(false, "断了的还在")
		var far := r.map.spread({r.travel.current_id: 0}, [r.travel.current_id] as Array[int])
		t.eq(far.size(), r.map.node_count(), "种子 %d：哪里都还走得到" % s)
		r.dispose()
	t.check(broke > 6 and kept > 0, "断了 %d 条，%d 次走在断不得的上面" % [broke, kept])
	# 真走一条
	var run_ := start(c, Weather.MILD)
	var edge: MapEdge = null
	for e in run_.map.edges:
		if Weather.is_ice(run_.map, e):
			edge = e
			break
	run_.travel.current_id = edge.from_id
	var told := []
	run_.ice_broke.connect(func(a: int, b: int) -> void: told.append([a, b]))
	t.check(step(run_, edge.to_id), "走过去")
	t.eq(told, [[edge.from_id, edge.to_id]], "说了一声")
	t.check(run_.map.edge_between(edge.from_id, edge.to_id) == null, "断了")
	var back := _reload(run_, c)
	t.check(back.map.edge_between(edge.from_id, edge.to_id) == null and (back.map.layout_meta[Weather.MELTED] as Array).size() == 1, "读档仍断，裂口还画着")
	t.eq(ChillModule.of(back).rule.steps_per_level, 6, "读档还是 6 步")
	run_.dispose()
	back.dispose()


static func _mild_ahead(t: TestCase) -> void:
	t.begin("WEATHER-02 · 暖冬：画路过冰再原路回来，会断的那条回头算走不通，断不得的照旧；只看不动图")
	var c := _load(&"frozen_ford")
	var seen := {}
	for s in 6:
		var r := start(c, Weather.MILD, s)
		var here := r.travel.current_id
		var before := JSON.stringify(r.map.to_dict())
		var ice := r.map.edges.filter(func(e: MapEdge) -> bool: return Weather.is_ice(r.map, e) and e.passable_from(e.from_id) and e.passable_from(e.to_id))
		for e: MapEdge in ice:
			r.travel.current_id = e.from_id
			r.pen.start(e.from_id)
			r.pen.add(r.map, e.to_id)
			r.pen.add(r.map, e.from_id)
			var bill := r.pen.bill(r)
			var real := Weather.ahead(r)
			Weather.crack(real, MapNavigator.resolve_step(real, e.from_id, e.to_id))
			var back := MapNavigator.resolve_step(real, e.to_id, e.from_id) != null
			t.eq([(bill["clock"] as Array).size(), bill["dash"]], [2, 2] if back else [1, 1], "种子 %d：%d → %d → %d" % [s, e.from_id, e.to_id, e.from_id])
			seen[back] = true
		r.travel.current_id = here
		t.eq(JSON.stringify(r.map.to_dict()), before, "种子 %d：图没动" % s)
		r.dispose()
	t.check(seen.has(false), "有会断的")


static func _sap(t: TestCase) -> void:
	t.begin("WEATHER-02 · 汁水旺：2 步长一格，2 格老根换一块；读档一样，章节的规则没被改")
	var c := _load(&"tangled_wood")
	var r := start(c, Weather.SAP)
	var back := _reload(r, c)
	for one: RunState in [r, back]:
		t.eq([RootModule.of(one).rule.steps_per_root, RootModule.of(one).rule.cells_per_knot], [2, 2], "2 步、2 格")
	t.eq([c.chapter.root_rule.steps_per_root, c.chapter.root_rule.cells_per_knot], [3, 3], "章节照旧")
	r.dispose()
	back.dispose()


static func _clear(t: TestCase) -> void:
	t.begin("WEATHER-02 · 晴天和通用天候：六张图上都没有专属的效果")
	for ch: StringName in Weather.OWN:
		var c := _load(ch)
		for kind: StringName in [&"", Weather.RAIN]:
			var r := start(c, kind)
			t.check(not r.travel.climb_free.is_valid() and not r.map.layout_meta.has(Weather.MELTED), "%s %s：没有免费登高和断冰" % [ch, kind])
			t.eq(CountdownModule.of(r).limit(), CountdownModule.base_limit_for(c.chapter, r.scale_id()), "倒计时照旧")
			for id in r.map.node_ids():
				if Weather.water_searches(r, r.map.get_node(id)) != 0:
					t.check(false, "搜索次数变了")
			r.dispose()
