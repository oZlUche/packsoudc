## MAP05-E：冰封渡口的慢燃木、雪绒、白鹿角、冠上霜、手炉。
## 慢燃木、雪绒是渡口特产；白鹿角、冠上霜打赢对应首领必得一件；手炉 = 铜锭 + 慢燃木，
## 指着的那格（没转时朝上）放着能烧的东西才热：拿走立刻凉，放回又热；热着每 4 秒清自己 1 层【寒冷】。
## 寒意要升级时自动烧掉它指着的那件抵掉一次：一次一件、不花行动钟、预告和真走一致、报出烧了什么；上了锁的不烧
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const T110 := preload("res://tests/meta/test_tech.gd")
const Bosses := preload("res://tests/battle/test_map05_d_bosses.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const PREFIX := "map05_e"
const FORD := &"frozen_ford"
const WOOD := &"slowburn_wood"
const ANTLER := &"white_antler"
const SHARD := &"crown_shard"
const WARMER := &"hand_warmer"
const LOCAL: Array[StringName] = [&"slowburn_wood", &"snow_down"]


static func run_def(t: TestCase) -> void:
	t.begin("MAP05-E · 数据：五件都在、不进全局随机来源、说明留空；形状、重量、稀有度、材质照设计稿")
	var db := T110._db()
	var want := {WOOD: [2, 3, 1, "wood"], &"snow_down": [1, 1, 1, "cloth"], ANTLER: [3, 6, 3, "bone"], SHARD: [1, 1, 3, "gem"], WARMER: [2, 4, 2, "metal"]}
	for id: StringName in want:
		var d: ItemDef = db.get_def(id)
		t.not_null(d, "有 %s" % id)
		if d == null:
			continue
		t.eq([d.cell_count(), ItemWeight.of(d), d.rarity, d.material], want[id], "%s：格数、重量、稀有度、材质" % id)
		t.check(d.is_no_random_source() and not db.ids().has(id), "%s 平时不在随机池" % id)
		t.eq(d.description + String(d.descriptions.get("en", "")), "", "%s 说明留空" % id)
	t.check((db.get_def(WARMER) as ItemDef).needs_fuel_above and (db.get_def(WARMER) as ItemDef).tags.has(&"trinket"), "手炉是饰物，头顶要有燃料")


static func run_boss_drops(t: TestCase) -> void:
	t.begin("MAP05-E · 首领掉落：渡口核心点打赢白角鹿王必得一件白鹿角，霜冠必得一件冠上霜；谁的归谁")
	var c := Base._content()
	var own := {&"white_elk": ANTLER, &"frost_crown": SHARD}
	for boss: StringName in own:
		var got := Bosses._with_boss(t, c, boss)
		if got.is_empty():
			continue
		var r: RunState = got[1]
		var content: Dictionary = FordCore.core_node(r).content
		for s in 20:
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			var rolled := DropResolver.roll(content, r.drop_rule, null, r.items, rng, true)
			var drops: Array = rolled["dropped"]
			if drops.count(own[boss]) != 1:
				t.eq(drops.count(own[boss]), 1, "%s 种子 %d 必得一件 %s" % [boss, s, own[boss]])
		for id in own.values():
			t.eq((content.get("spoils", []) as Array).count(String(id)), 1 if id == own[boss] else 0, "%s 的战利品里 %s 的件数" % [boss, id])
		r.dispose()
	Support.cleanup(preload("res://tests/map/test_map04_sunken_mine.gd").SLOT)


static func run_burnable(t: TestCase) -> void:
	t.begin("MAP05-E · 什么能烧：木、布材料加挂毯和木雕神像；武器、背包、金属和任务物不行")
	var db := T110._db()
	for id in [WOOD, &"snow_down", &"pine_resin", &"wool_cloth", &"silk_bolt", &"tapestry", &"brocade_tapestry", &"wooden_idol", &"hardwood_plank"]:
		t.check(Fuel.burnable(db.get_def(id)), "%s 能烧" % id)
	for id in [&"copper_ingot", &"shortsword", &"glowcap", ANTLER, WARMER]:
		t.check(not Fuel.burnable(db.get_def(id)), "%s 不能烧" % id)
	for id in db.ids(true):
		var d: ItemDef = db.get_def(id)
		if (d.is_bag or d.tags.has(&"weapon") or d.is_commission()) and Fuel.burnable(d):
			t.check(false, "%s 是武器、背包或任务物，不该能烧" % id)
	var ford: ChapterDef = null
	for ch in TestSupport.content().chapters:
		if ch.id == FORD:
			ford = ch
	var differ: Array[String] = []
	for id in db.ids(true):     # 火堆的名单写在章节配置里，手炉的写在代码里：谁改了名单这里都会报
		var d: ItemDef = db.get_def(id)
		if not d.is_bag and not d.tags.has(&"weapon") and not d.is_commission() and Fuel.burnable(d) != ford.chill_rule.burns(d):
			differ.append(String(id))
	t.eq(differ, [] as Array[String], "手炉和渡口火堆认的燃料一样")


static func run_hot(t: TestCase) -> void:
	t.begin("MAP05-E · 手炉：头顶有燃料才热；拿走立刻凉，放回又热；不能烧的、摆在旁边的不算；转了就看另一边")
	var db := T110._db()
	var board := GridInventory.new(Vector2i(4, 4), 1, false)
	var warmer := ItemInstance.create(db.get_def(WARMER))
	t.check(board.place(warmer, Vector2i(1, 2), 0), "手炉竖着摆")
	t.check(not Fuel.hot(board, warmer) and not _in_spec(board, warmer.uid), "头顶空着：凉，不参战")
	var wood := ItemInstance.create(db.get_def(WOOD))
	board.place(wood, Vector2i(1, 0), 0)
	t.check(Fuel.hot(board, warmer) and _in_spec(board, warmer.uid), "头顶放慢燃木：热，参战")
	t.eq(Fuel.above(board, warmer), [wood] as Array[ItemInstance], "燃料是头顶那一件")
	board.remove(wood.uid)
	t.check(not Fuel.hot(board, warmer) and not _in_spec(board, warmer.uid), "拿走立刻凉")
	board.place(wood, Vector2i(1, 0), 0)
	t.check(Fuel.hot(board, warmer), "放回又热")
	board.remove(wood.uid)
	board.place(wood, Vector2i(0, 2), 0)
	t.check(not Fuel.hot(board, warmer), "摆在旁边不算")
	board.remove(wood.uid)
	var ingot := ItemInstance.create(db.get_def(&"glowcap"))
	board.place(ingot, Vector2i(1, 1), 0)
	t.check(not Fuel.hot(board, warmer), "头顶是不能烧的：凉")
	board.remove(ingot.uid)
	board.remove(warmer.uid)
	board.place(warmer, Vector2i(1, 2), 1)
	var down := ItemInstance.create(db.get_def(&"snow_down"))
	board.place(down, Vector2i(2, 1), 0)
	t.check(not Fuel.hot(board, warmer), "转一下朝右：上方的燃料不算")
	board.remove(down.uid)
	board.place(down, Vector2i(3, 2), 0)
	t.check(Fuel.hot(board, warmer), "转一下朝右：右边是燃料就热")


static func run_battle(t: TestCase) -> void:
	t.begin("MAP05-E · 手炉开战：热着每 4 秒清 1 层【寒冷】，凉着一次不清；同一种子重放一样")
	var db := T110._db()
	var hot := _fight(db, true, 7)
	var cold := _fight(db, false, 7)
	var fires := _warmer_fires(hot)
	t.eq(fires, [4.0, 8.0, 12.0, 16.0, 20.0].slice(0, fires.size()), "热着每 4 秒出手一次")
	t.check(fires.size() >= 4, "20 秒至少出手 4 次（%d）" % fires.size())
	t.eq(_warmer_fires(cold).size(), 0, "凉着不出手")
	t.check(_chill(hot) < _chill(cold), "打完身上的【寒冷】：热着 %d 层 < 凉着 %d 层" % [_chill(hot), _chill(cold)])
	t.eq(_no_uid(JSON.stringify(hot.final)), _no_uid(JSON.stringify(_fight(db, true, 7).final)), "同一种子重放一样")


static func run_auto_fuel(t: TestCase) -> void:
	t.begin("MAP05-E · 自动添火：寒意要升级时烧掉手炉指着的一件，等级不升、不花行动钟；烧完就凉、照常升级；满级时抵掉扣体力；上了锁的不烧；存读后照样")
	var c := Base._content()
	var got := Bosses._start(t, c, 100)
	if got.is_empty():
		return
	var f: GameFlow = got[0]
	var r: RunState = got[1]
	r.hunters = null
	var m := ChillModule.of(r)
	t.not_null(m, "渡口有寒意")
	if m == null:
		return
	for i in r.board.items().duplicate():
		r.board.remove((i as ItemInstance).uid)
	r.board.try_add(ItemInstance.create(r.items.get_def(&"bag_leather")))
	var spot := _stack_spot(r.board)
	t.check(spot.x >= 0, "棋盘上找得到两格见方")
	if spot.x < 0:
		return
	var warmer := ItemInstance.create(r.items.get_def(WARMER))
	var wood := ItemInstance.create(r.items.get_def(WOOD))
	t.check(r.board.place(warmer, spot, 1) and r.board.place(wood, spot + Vector2i(2, 0), 0), "手炉转一下朝右，慢燃木竖在右边")
	var next := -1
	for id in r.travel.available_moves():
		if NodeEvents.effective_type(r.map.get_node(id)) != &"rest":
			next = id
	var step := MapNavigator.resolve_step(r.map, r.travel.current_id, next)
	var burned: Array[StringName] = []
	r.item_destroyed.connect(func(inst: ItemInstance, why: StringName) -> void:
		if why == HandWarmer.REASON:
			burned.append(inst.def.id))
	m.level = 2
	m.steps = m.rule.steps_per_level - 1
	var want := m.forecast(step)
	t.eq([want["level"], want["spared"]], [2, 1], "预告：等级不升，烧一件")
	t.check(r.board.has_item(wood.uid), "预告不真烧")
	var shown := ActionPreview.of(r, [next] as Array[int])
	t.eq(shown[ActionPreview.BURNED], ["慢燃木"] as Array[String], "走路浮窗写出要烧什么")
	t.check(ActionPreview.lines(shown).contains("手炉烧掉：慢燃木"), "浮窗那一行")
	wood.set_locked(true)
	t.check(Fuel.hot(r.board, warmer) and m.forecast(step)["spared"] == 0, "上了锁：手炉照样热，但不会自动烧")
	wood.set_locked(false)
	if f.save() and f.continue_run():     # 读回来的手炉照样接着
		var again := ChillModule.of(f.run)
		t.check(again != null and again.spare.is_valid() and HandWarmer.fuel_of(f.run).size() == 1, "读档后自动添火照样接着")
	var clock: int = r.travel.clock.total
	m._on_walking(step)
	t.eq([m.level, m.steps], [2, 0], "真走：等级不升，步数归零")
	t.eq(burned, [WOOD] as Array[StringName], "只烧一件，报出来的是慢燃木")
	t.check(not r.board.has_item(wood.uid), "慢燃木没了")
	t.eq(r.travel.clock.total, clock, "不花行动钟")
	t.check(not Fuel.hot(r.board, warmer), "没了燃料：凉")
	m.steps = m.rule.steps_per_level - 1
	m._on_walking(step)
	t.eq(m.level, 3, "没有燃料：照常升级")
	t.eq(burned.size(), 1, "没有第二件可烧")
	var down := ItemInstance.create(r.items.get_def(&"snow_down"))
	t.check(r.board.place(down, spot + Vector2i(2, 0), 0), "右边换成雪绒")
	m.level = m.rule.max_level
	m.steps = m.rule.steps_per_level - 1
	var vit: int = r.vitality.current
	m._on_walking(step)
	t.eq([m.level, r.vitality.current, burned.size()], [m.rule.max_level, vit, 2], "满级：烧一件抵掉扣体力")
	r.dispose()
	Support.cleanup(preload("res://tests/map/test_map04_sunken_mine.gd").SLOT)


static func run_economy(t: TestCase) -> void:
	t.begin("MAP05-E · 经济：手炉卖价不高过两样料加工钱；导入时的闭环检查另外把关")
	var db := T110._db()
	var r := SmithRecipeDef.find(SmithRecipeDef.load_all(), &"smith_hand_warmer")
	t.not_null(r, "有手炉配方")
	if r == null:
		return
	t.eq([r.output, r.group, r.inputs], [WARMER, "trinket", {&"copper_ingot": 1, &"slowburn_wood": 1}], "饰物：铜锭 + 慢燃木")
	var cost := r.funds + ItemValue.of(db.get_def(&"copper_ingot")) + ItemValue.of(db.get_def(WOOD))
	t.check(ItemValue.of(db.get_def(WARMER)) < cost, "手炉价 %d < 料和工钱 %d" % [ItemValue.of(db.get_def(WARMER)), cost])


static func frame_carry_back(t: TestCase, root: Window) -> void:
	t.begin("MAP05-E · 正式流程：渡口局里 → 四种材料撤离带回仓库 → 铁匠铺打出手炉 → 回营地随机池收回")
	var game = open_ford(t, root, PREFIX)
	if game == null:
		return
	var flow: GameFlow = game.flow
	var run: RunState = flow.run
	for id in LOCAL:
		t.check(flow.items.ids().has(id), "局里 %s 在随机来源里" % id)
	for id in [ANTLER, SHARD, WARMER]:
		t.check(not flow.items.ids().has(id), "局里 %s 不在随机来源里" % id)
	var got := 0
	for id in LOCAL + ([ANTLER, SHARD, &"copper_ingot"] as Array[StringName]):
		if run.board.try_add(ItemInstance.create(flow.items.get_def(id))):
			got += 1
	t.eq(got, 5, "四种材料和一块铜锭摆上棋盘")
	run.force_extract()
	flow.resume()
	t.eq(flow.screen, GameFlow.Screen.RESULT, "→ 结算")
	flow.finish_result()
	flow.store_all()
	for id in LOCAL + ([ANTLER, SHARD] as Array[StringName]):
		t.eq(_count(flow.meta, id), 1, "%s 进了仓库" % id)
		t.check(not flow.items.ids().has(id), "回营地 %s 不在随机来源" % id)
	flow.meta.funds += 200
	t.eq(flow.forge(&"smith_hand_warmer"), "", "铁匠铺打出手炉")
	t.eq(_count(flow.meta, WARMER), 1, "手炉进仓库")
	t.eq(_count(flow.meta, WOOD), 0, "慢燃木用掉了")
	_close(game)


## ---- 帮手 ----

## 从主菜单走正式流程，出发进冰封渡口；中途不成返回 null（已收好）
static func open_ford(t: TestCase, root: Window, prefix: String) -> Node:
	Support.cleanup(prefix)
	var p := Support.paths(prefix)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	for ch in flow.chapters:
		if ch.grants_unlock != &"":
			flow.meta.grant_unlock(ch.grants_unlock)
		if ch.requires_unlock != &"":
			flow.meta.grant_unlock(ch.requires_unlock)
	flow.meta.grant_unlock(StringName("main:" + String(FORD)))
	flow.new_run()
	var setup = game.base()
	setup.choose_character(0)
	var picked := false
	for i in setup._chapters.size():
		if setup._chapters[i].id == FORD:
			setup.choose_chapter(i)
			picked = true
			break
	t.check(picked, "能选冰封渡口")
	if not picked:
		_close(game, prefix)
		return null
	flow.next_run_seed = 5
	setup.show_page(2)
	if setup.needs_spawn():
		setup.pick_spawn(setup._preview.entry_ids()[0])
	t.check(Support.depart(setup), "出发")
	var run: RunState = flow.run
	if run == null:
		_close(game, prefix)
		return null
	Support.skip_opening_pick(game.base(), run)
	return game


## 棋盘上两格见方、都能放东西又都空着的地方（返回左上那格）；没有返回 (-1, -1)
static func _stack_spot(board: GridInventory) -> Vector2i:
	for y in board.size.y - 1:
		for x in board.size.x - 1:
			var ok := true
			for c in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]:
				ok = ok and board.is_covered(c) and board.cell_uid(c) == GridInventory.EMPTY_UID
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


static func _in_spec(board: GridInventory, uid: int) -> bool:
	var spec := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(100)))
	for it in spec.items:
		if (it as CompiledItem).source_uid == uid:
			return true
	return false


## 手炉摆在 (1,1)，头顶有没有慢燃木看 [param fuel]；对手一把挨着寒泪的短剑（出手上【寒冷】）
static func _fight(db: ItemDatabase, fuel: bool, seed_: int) -> BattleResult:
	var board := GridInventory.new(Vector2i(3, 4), 1, false)
	board.place(ItemInstance.create(db.get_def(WARMER)), Vector2i(1, 2), 0)
	if fuel:
		board.place(ItemInstance.create(db.get_def(WOOD)), Vector2i(1, 0), 0)
	var spec := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(3000)))
	var fb := GridInventory.new(Vector2i(3, 3), 1, false)
	fb.place(ItemInstance.create(db.get_def(&"shortsword")), Vector2i(0, 0), 0)
	fb.place(ItemInstance.create(db.get_def(&"frigid_tear")), Vector2i(1, 0), 0)     # 挨着短剑：每次出手上一层寒冷
	var foe := BattleCompiler.compile(fb, CompileInput.of(CombatantBaseline.with_hp(3000)))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return BattleSim.run(spec, foe, rng, 20.0)


static func _no_uid(text: String) -> String:
	return RegEx.create_from_string("\"uid\":\\d+").sub(text, "\"uid\":0", true)


## 手炉每次出手的时刻（秒）
static func _warmer_fires(r: BattleResult) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0).map(func(e: BattleEvent) -> float: return snappedf(StatMath.to_float(e.time), 0.01))


static func _chill(r: BattleResult) -> int:
	return int(r.final["sides"][0]["buffs"].get("chill", 0))


static func _count(m: MetaState, id: StringName) -> int:
	return m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


static func _close(game, prefix: String = PREFIX) -> void:
	game.flow.to_main_menu()
	game.queue_free()
	Support.cleanup(prefix)
