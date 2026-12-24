## TERRAIN-01：战场地形（设计稿 docs/plans/2026-12-24-battle-ground.md）—— 抽取只用自己的种子、落在哪几格、
## 六种各打一场双方都受影响、画的那几格就是受影响的那几格、读档不变、平地的局一个数都没变
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Elite := preload("res://tests/enemies/test_elite_01.gd")
const T180 := preload("res://tests/ui/test_setup_180.gd")
const SLOT := "user://terrain_01"
const MAPS: Array[StringName] = [&"free_mode", &"sunken_mine", &"thunder_ridge", &"frozen_ford", &"stranded_hulk", &"clockwork_hourglass", &"tangled_wood"]


## 开放的 6×5 棋盘，[param rows] = [[道具, x, y, 转几下], …]
static func _board(c: TestSupport.Content, rows: Array, size := Vector2i(6, 5)) -> GridInventory:
	var b := GridInventory.new(size, 0, false)
	for r: Array in rows:
		var ok := b.place(ItemInstance.create(c.items.get_def(StringName(r[0]))), Vector2i(r[1], r[2]), r[3] if r.size() > 3 else 0)
		assert(ok, "摆不下 %s" % str(r))
	return b


static func _spec(board: GridInventory, id: StringName, hp := 5000.0, seed_ := 7) -> CombatantSpec:
	var body := CombatantBaseline.new()
	body.base_stats = {"max_hp": hp, "max_stamina": 900.0, "regen_stamina": 30.0}
	var input := CompileInput.of(body)
	if id != &"":
		input.terrain = Terrain.make(id, seed_)
	return BattleCompiler.compile(board, input)


static func _sec(v: int) -> float:
	return StatMath.to_float(v)


static func _fires(r: BattleResult, side: int, uid: int) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == side and e.get_int(&"uid") == uid) \
		.map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time))


static func _notes(r: BattleResult, id: StringName, side: int) -> Array:
	return Elite._events(r, Terrain.EFFECT).filter(func(e: BattleEvent) -> bool: return e.get_name(&"terrain") == id and e.side == side)


static func _uids(board: GridInventory) -> Array:
	return board.items().map(func(i: ItemInstance) -> int: return i.uid)


static func _cost(it: CompiledItem) -> float:
	return _sec(it.stats.percent_factor(BattleStats.STAMINA_COST))


static func _near(t: TestCase, got: float, want: float, slack: float, msg: String) -> void:
	t.check(absf(got - want) <= slack, "%s：%s，应当是 %s" % [msg, got, want])


#region 抽
static func run_roll(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 抽：主图的普通和精英战斗点约三成，按图的样子来；同一种子每次一样；抹掉地形，图上别的内容一个字不变")
	var f := NodeTrial.new_flow(SLOT)
	var fights := 0
	var with := 0
	var seen := {}
	for map in MAPS:
		for run_seed in [3, 11, 29]:
			var r := RunState.start(f.chapter_of(map), run_seed, f.items, f.enemies, f.sets)
			var before := JSON.stringify(r.map.to_dict())
			for id in r.map.node_ids():
				var n := r.map.get_node(id)
				var ground := Terrain.of(n.content)
				if n.type in [&"battle", &"elite"]:
					fights += 1
				if ground.is_empty():
					continue
				with += 1
				seen[Terrain.id_of(ground)] = true
				t.check(n.type in [&"battle", &"elite"], "%s %d 号点是普通或精英战斗" % [map, id])
				t.check((Terrain.OF_MAP[map] as Array).has(Terrain.id_of(ground)), "%s 有 %s" % [map, ground])
				n.content.erase(Terrain.KEY)
			var bare := JSON.stringify(r.map.to_dict())
			TerrainRoll.roll_map(r)
			t.eq(JSON.stringify(r.map.to_dict()), before, "%s 种子 %d：再抽一次还是一样" % [map, run_seed])
			for id in r.map.node_ids():
				r.map.get_node(id).content.erase(Terrain.KEY)
			var fixed := RunState.new()
			fixed.run_seed = run_seed
			fixed.chapter = f.chapter_of(map).on_fixed_map("x")
			fixed.map = r.map
			TerrainRoll.roll_map(fixed)
			t.eq(JSON.stringify(r.map.to_dict()), bare, "固定地图不抽")
			r.dispose()
	t.eq(seen.size(), 6, "六种都抽得到")
	t.check(with * 100 > fights * 20 and with * 100 < fights * 40, "%d 个战斗点，%d 个有地形" % [fights, with])
	for id: StringName in [&"prologue", &"prologue_2", &"empty_market", &"moving_day"]:
		if f.chapter_of(id) == null:
			continue
		var r := RunState.start(f.chapter_of(id), 3, f.items, f.enemies, f.sets)
		t.check(r.map.node_ids().all(func(n: int) -> bool: return Terrain.of(r.map.get_node(n).content).is_empty()), "%s 没有地形" % id)
		r.dispose()
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
#endregion


#region 落在哪几格
static func run_cells(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 格子：几只包拼起来按整块的最外沿算；包太小就按现有的格子；碎石三格都落在能放东西的地方")
	var c := Elite._c()
	var bag := c.items.get_def(&"bag_leather")
	var packed := GridInventory.new(Vector2i(10, 8), 0, true)
	t.check(packed.place(ItemInstance.create(bag), Vector2i(1, 1)) and packed.place(ItemInstance.create(bag), Vector2i(4, 1)) and packed.place(ItemInstance.create(bag), Vector2i(1, 4)), "三只 3×3 的包拼成 L 形")
	var at := func(b: GridInventory, id: StringName) -> Array[Vector2i]: return Terrain.cells(b, Terrain.make(id, 7))
	var wide: Array[Vector2i] = at.call(packed, Terrain.PASS)
	t.eq(wide.filter(func(p: Vector2i) -> bool: return p.x == 1).size(), 6, "最左一列六格")
	t.eq(wide.filter(func(p: Vector2i) -> bool: return p.x == 6).size(), 3, "最右一列只有上面那只包的三格")
	t.eq(wide.size(), 9, "中间拼缝不算边")
	t.eq(at.call(packed, Terrain.WATER).size(), 6, "最下面两行只有下面那只包")
	t.eq(at.call(packed, Terrain.WIND).size(), 6, "最上面一行两只包都算")
	t.eq(at.call(packed, Terrain.MOSS), [Vector2i(1, 5), Vector2i(2, 5), Vector2i(1, 6), Vector2i(2, 6)] as Array[Vector2i], "左下 2×2")
	t.eq(at.call(packed, Terrain.GEAR), [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4)] as Array[Vector2i], "正中 2×2 有一格没包，只剩三格")
	var stones: Array[Vector2i] = at.call(packed, Terrain.GRAVEL)
	t.check(stones.size() == 3 and stones.all(func(p: Vector2i) -> bool: return packed.is_covered(p)), "三块石头都在包里：%s" % str(stones))
	t.eq(at.call(packed, Terrain.GRAVEL), stones, "每次算都一样")
	t.check(range(20).any(func(i: int) -> bool: return Terrain.cells(packed, Terrain.make(Terrain.GRAVEL, i)) != stones), "换一场换三格")
	var one := GridInventory.new(Vector2i(1, 1), 0, false)
	for id in Terrain.ALL:
		t.eq(at.call(one, id).size(), 1, "只有一格的背包，%s 就是那一格" % id)
	t.eq(at.call(GridInventory.new(Vector2i(4, 4), 0, true), Terrain.PASS).size(), 0, "一只包都没有：哪格也不受影响")


static func run_once(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 一件东西占几格受影响的格子都只算一次；叠在上面的照样算")
	var c := Elite._c()
	var tall := _board(c, [["hardwood_spear", 0, 0]])
	var spear: ItemInstance = tall.items()[0]
	var on := Terrain.cells(tall, Terrain.make(Terrain.PASS))
	t.check(spear.cells().filter(func(p: Vector2i) -> bool: return on.has(spear.origin + p)).size() > 1, "长矛压着最左那列好几格")
	t.eq(Terrain.standing(tall, on).size(), 1, "只算一件")
	var low := _board(c, [["hardwood_spear", 0, 5 - (spear.cells().size())]])
	var plain := _spec(low, &"").item_of(_uids(low)[0])
	var wet := _spec(low, Terrain.WATER).item_of(_uids(low)[0])
	_near(t, _cost(wet) / _cost(plain), 0.8, 0.001, "压着两行，也只省一次")
#endregion


#region 六种各打一场
## 双方同一块摆法、同一种地形
static func _duel(board: GridInventory, id: StringName, sec := 20.0) -> BattleResult:
	return BattleSim.run(_spec(board, id), _spec(board, id), Trio._rng(["terrain", id]), sec)


static func run_pass(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 窄道：两边那两列的武器头几秒不出手，双方都是；中间的照常；别的道具不管")
	var c := Elite._c()
	var b := _board(c, [["knife", 0, 0], ["knife", 3, 0]])
	var ids := _uids(b)
	var plain := _duel(b, &"")
	var r := _duel(b, Terrain.PASS)
	for side in 2:
		t.check(float(_fires(plain, side, ids[0])[0]) < Terrain.PASS_SEC, "平地上早就出手了")
		_near(t, _fires(r, side, ids[0])[0], float(Terrain.PASS_SEC), 0.001, "第 %d 方靠边的那把第一次出手" % side)
		t.eq(_fires(r, side, ids[1])[0], _fires(plain, side, ids[1])[0], "中间那把没变")
		_near(t, r.initial.cooldowns[side][ids[0]], float(Terrain.PASS_SEC * StatMath.ONE) if r.initial.cooldowns[side][ids[0]] is int else float(Terrain.PASS_SEC), 0.001, "回放开场的冷却就画到那一秒")
	var heap := ScheduleHeap.new()
	var rule := RuleRuntime.create(null, 9, null, 0)
	heap.push(StatMath.ONE, rule)
	heap.hold_item(0, 9, 4 * StatMath.ONE)
	t.eq(heap.advance_time(rule, 3 * StatMath.ONE, StatMath.ONE), 4 * StatMath.ONE, "别的效果催它，也不会早过 4 秒")


static func run_water(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 齐踝的水：最下面两行的东西少耗两成耐力、慢一成，双方都是")
	var c := Elite._c()
	var b := _board(c, [["knife", 0, 0], ["knife", 0, 3]])
	var ids := _uids(b)
	var plain := _spec(b, &"")
	var wet := _spec(b, Terrain.WATER)
	_near(t, _cost(wet.item_of(ids[1])), _cost(plain.item_of(ids[1])) * 0.8, 0.01, "耐力")
	_near(t, _sec(wet.item_of(ids[1]).stats.total_of(BattleStats.HASTE)), _sec(plain.item_of(ids[1]).stats.total_of(BattleStats.HASTE)) * 0.9, 0.01, "出手")
	t.eq(wet.item_of(ids[0]).stats.total_of(BattleStats.HASTE), plain.item_of(ids[0]).stats.total_of(BattleStats.HASTE), "上面那把没变")
	var r := _duel(b, Terrain.WATER)
	for side in 2:
		t.check(_fires(r, side, ids[1]).size() < _fires(r, side, ids[0]).size(), "第 %d 方泡在水里的那把出手少" % side)


static func run_gravel(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 碎石坡：压着石头的武器约一成多付一份耐力，别的不会；三格都空着，开战多 12 点护甲")
	var c := Elite._c()
	var empty := GridInventory.new(Vector2i(6, 5), 0, false)
	var stones := Terrain.cells(empty, Terrain.make(Terrain.GRAVEL, 7))
	var dry := _board(c, [["knife", 0, 0]])
	var spot := Vector2i(-1, -1)
	for y in 4:
		for x in 6:
			var both := [Vector2i(x, y), Vector2i(x, y + 1)]
			if spot.x < 0 and not both.any(func(p: Vector2i) -> bool: return stones.has(p)):
				spot = Vector2i(x, y)
	dry = _board(c, [["knife", spot.x, spot.y]])
	var base := _sec(_spec(dry, &"").baseline.total_of(BattleStats.MAX_ARMOR))
	_near(t, _sec(_spec(dry, Terrain.GRAVEL).baseline.total_of(BattleStats.MAX_ARMOR)) - base, 12.0, 0.001, "避开石头")
	var on := _board(c, [["knife", stones[0].x, mini(stones[0].y, 3)]])
	_near(t, _sec(_spec(on, Terrain.GRAVEL).baseline.total_of(BattleStats.MAX_ARMOR)), base, 0.001, "压着一块就没有")
	var uid: int = _uids(on)[0]
	var slips := [0, 0]
	var fired := [0, 0]
	for i in 12:
		var r := BattleSim.run(_spec(on, Terrain.GRAVEL, 90000.0), _spec(on, Terrain.GRAVEL, 90000.0), Trio._rng(["slip", i]), 60.0)
		for side in 2:
			slips[side] += _notes(r, Terrain.GRAVEL, side).size()
			fired[side] += _fires(r, side, uid).size()
			for e: BattleEvent in _notes(r, Terrain.GRAVEL, side):
				t.check(e.get_int(&"uid") == uid and e.get_int(&"amount") > 0, "记着是哪一把、多付多少")
		if i == 0:
			t.check("\n".join(Elite._text(r)).contains("碎石"), "战记里写着")
	for side in 2:
		var pct: float = slips[side] * 100.0 / fired[side]
		t.check(pct > 5.0 and pct < 15.0, "第 %d 方 %d 次出手，踩滑 %d 次" % [side, fired[side], slips[side]])


static func run_wind(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 顺风口：最上面一行轻武器快一成五；重的、不在那一行的、不是武器的都不动")
	var c := Elite._c()
	var b := _board(c, [["knife", 0, 0], ["steel_greatsword", 1, 0], ["knife", 5, 3]])
	var ids := _uids(b)
	t.check(ItemWeight.of(b.get_item(ids[0]).def) <= Terrain.WIND_WEIGHT and ItemWeight.of(b.get_item(ids[1]).def) > Terrain.WIND_WEIGHT, "一轻一重")
	var plain := _spec(b, &"")
	var wind := _spec(b, Terrain.WIND)
	var ratio := func(i: int) -> float: return _sec(wind.item_of(ids[i]).stats.total_of(BattleStats.HASTE)) / _sec(plain.item_of(ids[i]).stats.total_of(BattleStats.HASTE))
	_near(t, ratio.call(0), 1.15, 0.001, "轻的")
	_near(t, ratio.call(1), 1.0, 0.0, "重的")
	_near(t, ratio.call(2), 1.0, 0.0, "下面的")
	var r := _duel(b, Terrain.WIND, 40.0)
	for side in 2:
		t.check(_fires(r, side, ids[0]).size() > _fires(r, side, ids[2]).size(), "第 %d 方顶上那把出手多" % side)


static func run_gear(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 会转的地板：每 6 秒，正中四格上的武器少等一会儿，双方都是；不推别的")
	var c := Elite._c()
	var b := _board(c, [["steel_greatsword", 2, 0], ["knife", 5, 0]])
	var ids := _uids(b)
	t.eq(_spec(b, Terrain.GEAR).terrain["uids"], [ids[0]], "只有正中那把")
	var r := _duel(b, Terrain.GEAR, 20.0)
	for side in 2:
		var turns := _notes(r, Terrain.GEAR, side)
		t.check(turns.size() >= 2, "第 %d 方转了 %d 次" % [side, turns.size()])
		for e: BattleEvent in turns:
			var moved: Dictionary = e.payload["moved"]
			t.check(e.time % (6 * StatMath.ONE) == 0 and moved.keys() == [ids[0]] and int(moved[ids[0]]) <= roundi(Terrain.TURN_CUT * StatMath.ONE), "%s 秒：%s" % [_sec(e.time), str(moved)])
	t.check("\n".join(Elite._text(r)).contains("转了一下"), "战记里写着")


static func run_moss(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 厚苔：左下四格没有武器，每 3 秒回几点生命；放了武器就没有，放别的不碍事")
	var c := Elite._c()
	var clear := _board(c, [["knife", 4, 0], ["rope_coil", 0, 3]])
	var r := _duel(clear, Terrain.MOSS, 20.0)
	for side in 2:
		var heals := _notes(r, Terrain.MOSS, side)
		t.check(heals.size() >= 4, "第 %d 方回了 %d 口" % [side, heals.size()])
		for e: BattleEvent in heals:
			t.check(e.time % (3 * StatMath.ONE) == 0 and e.get_int(&"amount") <= Terrain.MOSS_HEAL * StatMath.ONE, "%s 秒回了 %s" % [_sec(e.time), _sec(e.get_int(&"amount"))])
	t.check("\n".join(Elite._text(r)).contains("厚苔"), "战记里写着")
	t.eq(_notes(_duel(_board(c, [["knife", 0, 3]]), Terrain.MOSS), Terrain.MOSS, 0).size(), 0, "压着武器：不回")


static func run_codec(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 诊断包编了再解，重打一遍一样；平地的包里没有这一项")
	var c := Elite._c()
	var b := _board(c, [["knife", 0, 0], ["steel_greatsword", 2, 0], ["knife", 5, 3]])
	for id in Terrain.ALL:
		var rules: Array[AbilityRule] = []
		var one := _spec(b, id)
		var back := BattleInputCodec.decode(BattleInputCodec.encode(one, rules, {}), rules)
		t.eq(back.terrain, one.terrain, String(id))
		var foe := _spec(b, id)
		var first := BattleSim.run(one, foe, Trio._rng(3), 20.0)
		var again := BattleSim.run(back, foe, Trio._rng(3), 20.0)
		t.eq(Elite._text(again), Elite._text(first), "%s：重打一样" % id)
	var none: Array[AbilityRule] = []
	t.check(not BattleInputCodec.encode(_spec(b, &""), none, {}).has("terrain"), "平地")
#endregion


#region 一局里
static func run_trial(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 试用台各打一场：地图提示和敌情同一句；双方都带着；读档不变；换成别的点就没了")
	var f := NodeTrial.new_flow(SLOT)
	for id in Terrain.ALL:
		var why := NodeTrial.enter(f, {"kind": "battle", "id": "raider", "terrain": String(id)})
		t.eq(why, "", "%s：站得上去" % id)
		if why != "":
			continue
		t.check(f.continue_run(), "读得回来")
		var r := f.run
		var node := r.current_node()
		t.eq(Terrain.id_of(Terrain.of(node.content)), id, "读档还是那一种")
		t.check(NodeTooltip.text_for(r, r.chapter, node).contains(Terrain.intel(node.content)), "地图提示")
		t.eq(Terrain.id_of(r.compile_player(true).terrain), id, "战前算的就带着地形")
		r.player_baseline = CombatantBaseline.with_hp(100000.0)
		f.start_battle()
		for who: String in ["player", "enemy"]:
			t.eq(Terrain.id_of((f.last_payload[who] as CombatantSpec).terrain), id, "%s：%s" % [id, who])
		t.check(r.events.fight_terrain.is_empty(), "打完就没了")
	t.check(NodeTrial.enter(f, {"kind": "shop", "terrain": "tail_wind"}) != "", "商店不能有地形")
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "terrain": "tail_wind"})
	f.run.events.retype(f.run.current_node(), &"rest")
	t.check(Terrain.of(f.run.current_node().content).is_empty(), "改成休息点：地形跟着去掉")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_text(t: TestCase) -> void:
	t.begin("TERRAIN-01 · 六种各有各的一句，中英都写全了数字")
	var lang := UiText.lang
	for l: String in ["zh", "en"]:
		UiText.lang = l
		var seen := {}
		for id in Terrain.ALL:
			var line := Terrain.intel({Terrain.KEY: Terrain.make(id)})
			t.check(line.begins_with(Terrain.title(id)) and not line.contains("%d") and not line.contains("%.") and not line.contains("terrain."), line)
			seen[line] = true
		t.eq(seen.size(), 6, l)
	UiText.lang = lang
	t.eq(Terrain.intel({}), "", "平地没有这一行")


static func frame_screen(t: TestCase, root: Window) -> void:
	t.begin("TERRAIN-01 · 战前两块棋盘和战斗里两块棋盘都画着这一种，敌情有一行")
	var game: Node = T180._game(root, "terrain_01_ui")
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "terrain": "narrow_pass"})
	f._flush()
	var views := func() -> Array: return game.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is InventoryView and Terrain.id_of((n as InventoryView).terrain) == Terrain.PASS)
	t.check(views.call().size() >= 2, "战前 %d 块" % views.call().size())
	var line: Node = game.find_child("TerrainLine", true, false)
	t.check(line != null and (line as Control).visible and (line.get_child(1) as Label).text == Terrain.intel(f.run.current_node().content), "敌情那一行")
	f.start_battle()
	f._flush()
	t.check(views.call().size() >= 2, "战斗里 %d 块" % views.call().size())
	game.queue_free()
	S.cleanup("terrain_01_ui")
#endregion
