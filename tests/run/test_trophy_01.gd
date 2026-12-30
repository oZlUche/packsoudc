## TROPHY-01 搬得动就是你的：七件的麻烦各测一次；搬不搬、放下再拿、改主意、战败、撤离；头一次和以后的金币；存读不重复给；
## 不搬时打完首领和以前一样；接着走之前先送回营
extends RefCounted

const Guide := preload("res://core/run/star_guide.gd")

const Link := preload("res://tests/run/test_link_01.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _content() -> TestSupport.Content:
	return Link._content()


## 打赢了 [param map] 首领、把大件搬起来的一局，背包是一整片 9×7
static func _haul(t: TestCase, c: TestSupport.Content, map: StringName, at := Vector2i.ZERO, rot := 0) -> RunState:
	var ch: ChapterDef = GameFlow.load_chapters().filter(func(x: ChapterDef) -> bool: return x.id == map)[0]
	var r := RunState.start(ch, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [], null, [], c.difficulties[0], {}, &"small")
	r.pick_spawn(r.map.entry_ids[0])
	r.board = _board(c)
	r.ways_out = true
	r.boss_cleared = true
	r.phase = RunState.Phase.ON_MAP
	for id in r.map.node_ids():
		if r.map.get_node(id).type == &"core":
			r.travel.current_id = id
	var m := TrophyModule.offer(r)
	t.eq([m != null, r.storage.items().any(func(i: ItemInstance) -> bool: return i.def.id == TrophyModule.OF_MAP[map])], [true, true], "%s：地上有一件" % map)
	var it: ItemInstance = r.storage.items().filter(func(i: ItemInstance) -> bool: return TrophyModule.is_trophy(i.def))[0]
	r.storage.remove(it.uid)
	t.check(r.board.place(it, at, rot), "摆进背包")
	t.check(m.haul(), "搬起来")
	return r


## 三只 3×3 的包并排
static func _board(c: TestSupport.Content) -> GridInventory:
	var b := GridInventory.new(Vector2i(9, 7), 1, true)
	for x in 3:
		b.place(ItemInstance.create(c.items.get_def(&"bag_leather")), Vector2i(x * 3, 0))
		b.place(ItemInstance.create(c.items.get_def(&"bag_leather")), Vector2i(x * 3, 3))
	return b


## 走一段，只报「走了」那一下
static func _step(r: RunState, n := 1) -> void:
	for i in n:
		var from: int = r.travel.current_id
		var intent := MoveIntent.new()
		intent.from_id = from
		intent.to_id = r.map.neighbors(from)[0]
		r.travel.current_id = intent.to_id
		r.walking.emit(intent)


static func _add(r: RunState, id: StringName, at: Vector2i) -> ItemInstance:
	var it := ItemInstance.create(r.items.get_def(id))
	r.board.place(it, at)
	return it


static func run_table(t: TestCase) -> void:
	t.begin("TROPHY-01 · 每张主图一件，形状、重量照设计稿；不能卖、不能叠、不带回仓库；说明空着")
	var c := _content()
	var want := {&"trophy_throne": [8, 24], &"trophy_pendulum": [5, 18], &"trophy_anvil": [4, 30], &"trophy_heart": [6, 14],
		&"trophy_slab": [8, 22], &"trophy_ring": [8, 16], &"trophy_anchor": [5, 28]}
	for ch in GameFlow.load_chapters():
		if ch.main_role != &"" and ch.profile == &"" and ch.id != &"post_road":     # 旧驿道刚搭框架，大件还没设计
			t.check(TrophyModule.OF_MAP.has(ch.id), "%s 有一件" % ch.id)
	for id: StringName in want:
		var d := c.items.get_def(id)
		t.eq([d.shape.cells.size(), d.weight, d.description, d.is_run_only()], [want[id][0], want[id][1], "", true], String(id))
		t.check(TrophyModule.trouble_of(id) != "", "%s：写了麻烦" % id)
		t.check(not BoardStack.lower_ok(ItemInstance.create(d)), "%s：不能垫底" % id)


static func run_pendulum(t: TestCase) -> void:
	t.begin("TROPHY-01 · 钟摆：每 4 步左右荡一次；被挡住停在原地，那一步多花 1 点；摆在正中不动")
	var c := _content()
	var r := _haul(t, c, &"clockwork_hourglass")
	var m := TrophyModule.of(r)
	_step(r, 3)
	t.eq([m.held().origin, m.left()], [Vector2i.ZERO, 1], "三步还没动")
	_step(r)
	t.eq(m.held().origin, Vector2i(8, 0), "荡到右边")
	var stop := _add(r, &"knife", Vector2i(0, 0))
	_step(r, 3)
	var next := MoveIntent.new()
	next.from_id = r.travel.current_id
	next.to_id = r.map.neighbors(next.from_id)[0]
	t.eq(m._swing_cost(next, 0), 1, "撞上的那一步多花 1 点")
	_step(r)
	t.eq([m.held().origin, r.board.has_item(stop.uid)], [Vector2i(8, 0), true], "停在原地，东西没丢")
	t.eq(m._swing_cost(next, 0), 0, "不出事的那几步照旧")
	var mid := _haul(t, c, &"clockwork_hourglass", Vector2i(4, 0))
	_add(mid, &"knife", Vector2i(0, 0))
	_step(mid, 4)
	t.eq([TrophyModule.of(mid).held().origin, TrophyModule.of(mid).swing_blocked()], [Vector2i(4, 0), false], "正中不动，也不算撞")


## 真走：侵蚀、地点事件、猎手都关掉，只留「走了」那一下
static func _bare(r: RunState) -> void:
	r.travel.retained_erosion = null
	r.travel.on_node_event = Callable()
	r.travel.arrival_gate = func(i: MoveIntent, _first: bool) -> bool:
		r.walking.emit(i)
		return false


## 几条 [param n] 步、不走回头路、不进首领的路；岔口从 [param turn] 挑起
static func _road(r: RunState, n: int, turn: int, path: Array[int] = []) -> Array[int]:
	if path.size() == n:
		return path
	var at: int = path.back() if not path.is_empty() else r.travel.current_id
	var nexts := r.map.neighbors(at)
	for i in nexts.size():
		var to: int = nexts[(i + turn) % nexts.size()]
		if path.has(to) or to == r.travel.current_id or r.map.get_node(to).type == &"core":
			continue
		var got := _road(r, n, turn, path + ([to] as Array[int]))
		if not got.is_empty():
			return got
	return [] as Array[int]


static func run_pendulum_ahead(t: TestCase) -> void:
	t.begin("CHK-1225-60 · 钟摆被挡住：画路、星路、日志袋只在真会撞的那几步多算 1 点，和真走一样")
	var c := _content()
	for steps in 4:
		for turn in 3:
			var r := _haul(t, c, &"clockwork_hourglass")
			_add(r, &"knife", Vector2i(8, 0))
			_bare(r)
			TrophyModule.of(r).steps = steps
			var path := _road(r, 7, turn)
			if turn > 0:
				var plan := Guide.plan(r.travel, &"extract", -1, -1, Callable())
				path.assign((plan["path"] as Array).slice(1))
				var bag := PackBagModule.new()
				bag._run = r
				if turn == 1:
					t.eq(int(plan["cost"]), int(ActionPreview.of(r, path)[ActionPreview.ACTIONS]), "攒了 %d 步：星路和画路一样" % steps)
				else:
					var target := r.map.get_node(int(plan["target"]))
					var best := Guide._collect_paths(r.travel, target.id, 1, Callable(), -1, target)
					path.assign((best[0]["path"] as Array).slice(1))
					t.eq(int(bag._costs()[target.id]), int(ActionPreview.of(r, path)[ActionPreview.COUNTDOWN]), "攒了 %d 步：日志袋写的是最省那条" % steps)
			var told := int(ActionPreview.of(r, path)[ActionPreview.ACTIONS])
			var from := r.travel.clock.total
			for id in path:
				r.travel.step_to(id)
			t.eq(told, r.travel.clock.total - from, "攒了 %d 步，第 %d 条路" % [steps, turn])
			@warning_ignore("integer_division")
			t.check(told >= path.size() + (steps + path.size()) / 4, "撞的那几下算进去了")


static func run_slab_ahead(t: TestCase) -> void:
	t.begin("CHK-1225-62 · 搬着冰：走之前就说清寒意会到几级、扣几点体力，满级和路过休息点也对")
	var c := _content()
	var top := 0
	var hurt := 0
	for steps in 4:
		for level in [0, 2, 99]:
			for turn in 2:
				var r := _haul(t, c, &"frozen_ford")
				_bare(r)
				var chill := ChillModule.of(r)
				chill.level = mini(level, chill.rule.max_level)
				TrophyModule.of(r).steps = steps
				var was := chill.level
				var path := _road(r, 6, turn)
				for id in path:
					r.map.get_node(id).type = &"combat"
				if turn == 1:
					r.map.get_node(path[3]).type = &"rest"
				var told: Array = ActionPreview.of(r, path)[ActionPreview.CHILL]
				var vit := r.vitality.current
				for id in path:
					r.travel.step_to(id)
					chill._on_arrived(id, true)
				var real: Array = [was, chill.level, vit - r.vitality.current]
				t.eq(told if not told.is_empty() else [was, was, 0], real, "攒了 %d 步，寒意 %d 级，第 %d 条路" % [steps, was, turn])
				top = maxi(top, chill.level - was)
				hurt = maxi(hurt, int(real[2]))
	t.check(top >= 3 and hurt >= 3, "真的连升过几级，也扣过体力")


static func run_anvil(t: TestCase) -> void:
	t.begin("TROPHY-01 · 砧：挨着的每件金属东西，开战先挨 6 点雷电；木头的、没挨着的不算；山路能往下走了")
	var c := _content()
	var r := _haul(t, c, &"thunder_ridge", Vector2i(2, 2))
	t.eq(TrophyModule.sparks(r), 0, "旁边没东西")
	var near := _add(r, &"knife", Vector2i(4, 2))
	t.eq([near.def.material, TrophyModule.sparks(r)], ["metal", 1], "匕首挨着")
	_add(r, &"knife", Vector2i(8, 0))
	t.eq(TrophyModule.sparks(r), 1, "远的不算")
	var input := CompileInput.new()
	TrophyModule.compile_into(input, r)
	var hit := input.rules[0].effects[0] as DealDamage
	t.eq([input.rules.size(), hit.amount, hit.damage_type, hit.target], [1, 6.0, DamageTypes.LIGHTNING, CombatEffect.Target.SELF], "开战 6 点雷电")
	t.check(r.map.edges.all(func(e: MapEdge) -> bool: return not e.directed), "路都能走回头")
	t.check(MapNavigator.distance_map(r.map, r.travel.current_id).keys().any(func(id: int) -> bool: return r.map.get_node(id).type == &"extract"), "走得到撤离点")


static func run_heart(t: TestCase) -> void:
	t.begin("TROPHY-01 · 还在跳的根：矿井里本来不长根须，搬着它每 3 步长一格，拔得掉；放下就不长")
	var r := _haul(t, _content(), &"sunken_mine")
	var m := TrophyModule.of(r)
	_step(r, 2)
	t.eq(r.board.root_cells().size(), 0, "两步还没长")
	_step(r)
	t.eq(r.board.root_cells().size(), 1, "长了一格")
	_step(r, 3)
	t.eq(r.board.root_cells().size(), 2, "又一格")
	t.check(RootModule.of(r) != null, "根须能拔")
	var it := r.board.remove(m.held().uid)
	r.storage.insert(it)
	_step(r, 6)
	t.eq(r.board.root_cells().size(), 2, "没带着就不长")


static func run_slab(t: TestCase) -> void:
	t.begin("TROPHY-01 · 冰：每 4 步寒意另升一级")
	var r := _haul(t, _content(), &"frozen_ford")
	var chill := ChillModule.of(r)
	r.walking.disconnect(chill._on_walking)     # 只看冰的
	_step(r, 3)
	t.eq(chill.level, 0, "三步还没升")
	_step(r)
	t.eq(chill.level, 1, "升一级")


static func run_ring(t: TestCase) -> void:
	t.begin("TROPHY-01 · 树桩圈：中间有东西就跟着走，空着走一步滚回上一个点，回去还能拿")
	var r := _haul(t, _content(), &"tangled_wood")
	var m := TrophyModule.of(r)
	var fill := _add(r, &"beast_fang", Vector2i(1, 1))
	t.check(fill.container_id == r.board.id and m.ring_full(m.held()), "中间塞得进一件")
	_step(r, 2)
	t.not_null(m.held(), "跟着走")
	r.board.remove(fill.uid)
	r.board.remove_roots(r.board.root_cells())
	var from: int = r.travel.current_id
	var uid := m.held().uid
	_step(r)
	t.eq(m.held(), null, "滚走了")
	r._arrived_again(from)
	t.check(r.storage.has_item(uid), "在上一个点的地上")


static func run_anchor(t: TestCase) -> void:
	t.begin("TROPHY-01 · 锚：摆在哪边，船往哪边多倾一档；摆正中不算")
	var c := _content()
	for row: Array in [[Vector2i(0, 0), -1], [Vector2i(6, 0), 1], [Vector2i(3, 0), 0]]:
		var r := _haul(t, c, &"stranded_hulk", row[0])
		var hull := HullModule.of(r)
		for total in [0, hull.rule.period, hull.rule.period * 2]:
			@warning_ignore("integer_division")
			var plain: int = HullModule.CYCLE[(total / hull.rule.period) % 4]
			t.eq(hull.low_at(total), clampi(plain + int(row[1]), -1, 1), "%s 钟 %d" % [row[0], total])


static func run_road(t: TestCase) -> void:
	t.begin("TROPHY-01 · 搬着走：不能就地离开；钟多 6 点，关了的撤离点不会再开；猎手知道人在哪；存读一样；王座只是重")
	var c := _content()
	var r := _haul(t, c, &"free_mode")
	t.eq([r.extract_after_boss(), r.is_over()], [false, false], "不能从首领那里走")
	var cd := CountdownModule.of(r)
	r.travel.clock.total = 20
	t.eq(cd.limit() - cd.left(), 14, "多 6 点")
	var exit: MapNode = r.map.get_node(cd.closing_extract_id()) if cd.closing_extract_id() >= 0 else null
	if exit != null:
		r.travel.clock.total = cd.limit() - PaidExtracts.closes_at(exit)
		cd.evaluate_status()
		t.check(cd.extract_closed(exit), "照原来的钟关")
	t.check(TrophyModule.hunted(r), "猎手知道")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, c.items, c.enemies, c.sets, null)
	t.eq(TrophyModule.of(back).to_dict(), TrophyModule.of(r).to_dict(), "存读一样")
	t.check(TrophyModule.hauling(back) and TrophyModule.of(back).held() != null, "还搬着")


#region 整条流程
static func _won(t: TestCase, c: TestSupport.Content) -> GameFlow:
	var f := Link._flow(t, c)
	f.run.boss_cleared = true
	f.run.tally["boss_won"] = 1
	f._flush()
	return f


static func _pick_up(f: GameFlow) -> bool:
	var c := TestSupport.Content.new()
	c.items = f.items
	var g := _board(c)
	f.run.board = g
	return InventoryService.transfer_auto(f.run.cart.bed, f.run.cart.bed.items()[0].uid, g)


static func run_flow(t: TestCase) -> void:
	t.begin("TROPHY-01 · 打赢以后先问搬不搬；没拿进包搬不走，拿着走不了；搬了落在地图上，撤离得 200 金和一座陈列；再搬一次 90")
	var c := _content()
	var f := _won(t, c)
	t.eq(f.screen, GameFlow.Screen.TROPHY, "先问大件")
	t.eq([f.haul_trophy(), f.hide_overlay()], [false, false], "没拿进包搬不走，也收不起来")
	t.check(_pick_up(f), "拿进包")
	t.check(not f.leave_trophy(), "拿着就不能直接离开")
	t.check(f.haul_trophy(), "搬着走")
	t.eq([f.screen, f.run.is_over()], [GameFlow.Screen.MAP, false], "还在图上")
	f._flush()
	t.eq(f.screen, GameFlow.Screen.MAP, "不再问，也不自己撤离")
	var g := Link._reload(f, c)
	t.check(Link.t_ok and TrophyModule.hauling(g.run) and g.screen == GameFlow.Screen.MAP, "退出再进还搬着")
	var funds := f.meta.funds
	var ware := f.meta.warehouse.items().size()
	f.run.force_extract()
	f._flush()
	t.eq([f.last_trophy, f.meta.trophies], [{"id": "trophy_throne", "gold": 200, "first": true}, {"trophy_throne": 1}], "头一次 200")
	t.check(f.meta.funds >= funds + 200, "进了账")
	t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return TrophyModule.is_trophy(i.def)).size(), 0, "不进仓库（原有 %d 件）" % ware)
	t.eq(f.meta.gallery.statues.map(func(s: Dictionary) -> String: return s["kind"]), ["trophy"], "陈列室占一块地方")
	t.eq(f.meta.gallery.cost(), 0, "头一座雕像照旧免费")
	var again := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), c.items)
	t.eq([again.trophies, again.gallery.statues.size()], [f.meta.trophies, 1], "局外存读一样")
	t.eq(Trophies.bring(f.meta, &"trophy_throne", null, c.items), {"id": "trophy_throne", "gold": 90, "first": false}, "以后 90")
	t.eq(f.meta.gallery.statues.size(), 1, "只占一块")
	for id: StringName in TrophyModule.OF_MAP.values():
		t.check(not Trophies.all_home(f.meta), "还没齐")
		Trophies.bring(f.meta, id, null, c.items)
	t.check(Trophies.all_home(f.meta), "七件齐了")
	Support.cleanup(Link.PREFIX)


static func run_change(t: TestCase) -> void:
	t.begin("TROPHY-01 · 放下再拿；走回首领那儿能改主意，留下直接离开；没带着撤离、战败都没有")
	var c := _content()
	var f := _won(t, c)
	_pick_up(f)
	var core := f.run.travel.current_id
	f.run.map.get_node(core).type = &"core"     # 【构造】没真走到核心
	f.haul_trophy()
	var it := TrophyModule.of(f.run).held()
	f.run.board.remove(it.uid)
	f.run.storage.insert(it)
	t.check(f.can_reopen() and f.reopen_node() and f.screen == GameFlow.Screen.TROPHY, "站在首领那儿能再打开")
	t.check(f.run.cart.bed.has_item(it.uid), "放下的还在")
	t.check(f.hide_overlay() and f.run.storage.has_item(it.uid), "收起来，还在地上")
	f.reopen_node()
	t.check(f.leave_trophy(), "改主意")
	t.eq([f.screen, f.meta.trophies], [GameFlow.Screen.LINK if f.run != null and not f.run.is_over() else GameFlow.Screen.RESULT, {}], "照打赢首领离开，什么也没得")
	for how: String in ["put_down", "died"]:
		var g := _won(t, c)
		_pick_up(g)
		g.haul_trophy()
		if how == "put_down":
			g.run.board.remove(TrophyModule.of(g.run).held().uid)
			g.run.force_extract()
		else:
			g.run.fail(&"vitality_depleted")
		g._flush()
		t.eq([g.meta.trophies, g.last_trophy], [{}, {}], how)
	Support.cleanup(Link.PREFIX)


static func run_left_on_road(t: TestCase) -> void:
	t.begin("CHK-1225-26 · 放在半路，回首领那儿说不搬、又暂不撤离：半路那件还在，拿起来就接着算搬，带出去有奖励")
	var c := _content()
	var f := _won(t, c)
	_pick_up(f)
	TrophyModule.of(f.run).install(f.run)     # 【构造】上一句换了整块背包，重新接上
	var core := f.run.travel.current_id
	f.run.map.get_node(core).type = &"core"     # 【构造】没真走到核心
	f.run.map.get_node(core).state = MapNode.State.VISITED
	f.haul_trophy()
	var it := TrophyModule.of(f.run).held()
	var road: int = f.run.map.neighbors(core)[0]
	f.run.board.remove(it.uid)
	f.run.leave_on_node(road, [it])
	t.check(f.reopen_node() and f.leave_trophy() and f.stay_after_boss(), "不搬，暂不撤离")
	t.eq([TrophyModule.hauling(f.run), f.screen], [false, GameFlow.Screen.MAP], "不算搬着")
	f.run.travel.current_id = road
	f.run._arrived_again(road)
	t.check(f.run.storage.has_item(it.uid), "半路那件还在地上")
	var said: Array[String] = []
	TrophyModule.of(f.run).notice.connect(func(text: String) -> void: said.append(text))
	f.run.storage.remove(it.uid)
	t.check(f.run.board.admit(it), "放进背包")
	t.eq([TrophyModule.hauling(f.run), TrophyModule.clock(f.run), said.size()], [true, TrophyModule.CLOCK, 1], "接着算搬，说一句")
	f.save()
	var g := Link._reload(f, c)
	t.check(TrophyModule.hauling(g.run), "读档还搬着")
	g.run.force_extract()
	g._flush()
	t.eq(g.last_trophy, {"id": "trophy_throne", "gold": 200, "first": true}, "带出去照给")
	Support.cleanup(Link.PREFIX)


static func run_not_taken(t: TestCase) -> void:
	t.begin("TROPHY-01 · 不搬：和没有大件时一样结算；教学、固定地图、谈判过关没有")
	var c := _content()
	var got := []
	for on: bool in [true, false]:
		var f := Link._flow(t, c)
		f.run.boss_cleared = true
		if on:
			f._flush()
			f.leave_trophy()
		else:
			var m := TrophyModule.new()     # 【构造】当作从来没有
			m.stage = TrophyModule.LEFT
			f.run.modules[TrophyModule.ID] = m
			f._flush()
		if f.screen == GameFlow.Screen.LINK:
			f.link_home()
		var d := f.result
		got.append([d.reason, d.steps, d.balance, d.carried.size(), f.meta.funds, f.meta.trophies, JSON.stringify(f.run.rng.to_dict())])
	t.eq(got[0], got[1], "一样")
	var r := Link._flow(t, c).run
	t.eq(TrophyModule.for_run(r), &"", "首领还在时没有")
	r.boss_cleared = true
	t.eq(TrophyModule.for_run(r), &"trophy_throne", "打赢了有")
	r.core_negotiated = true
	t.eq(TrophyModule.for_run(r), &"", "谈判的没有")
	Support.cleanup(Link.PREFIX)


static func run_sent_home(t: TestCase) -> void:
	t.begin("TROPHY-01 · 接着走之前先送回营：占满 3×3，别的摆不下；换图时记账一次，读档不重复")
	var c := _content()
	var f := _won(t, c)
	f.leave_trophy()
	t.eq(f.screen, GameFlow.Screen.LINK, "问接着走")
	var bed := f.run.cart as HomeBed
	t.eq(bed.big_id(), &"trophy_throne", "能送")
	t.check(bed.toggle_big() and bed.bed.items().size() == 1 and not bed.bed.can_admit(c.items.get_def(&"knife")), "占满了")
	t.check(bed.picked().is_empty(), "不算送回去的道具")
	t.check(bed.toggle_big() and bed.bed.items().is_empty() and bed.toggle_big(), "能拿下来再放上去")
	var funds := f.meta.funds
	t.eq(f.take_link(f.link_targets()[0]), "", "接着走")
	t.eq([f.meta.trophies, f.meta.funds], [{"trophy_throne": 1}, funds + 200], "记账")
	t.check(TrophyModule.of(f.run) == null and f.run.board.items().all(func(i: ItemInstance) -> bool: return not TrophyModule.is_trophy(i.def)), "第二张图身上没有")
	var g := Link._reload(f, c)
	t.eq([Link.t_ok, g.meta.trophies], [true, {"trophy_throne": 1}], "读档不重复给")
	Support.cleanup(Link.PREFIX)
#endregion
