## MAP05-E：冰封渡口的慢燃木、雪绒、白鹿角、冠上霜、手炉。
## 慢燃木、雪绒是渡口特产；白鹿角、冠上霜打赢对应首领必得一件；手炉 = 铜锭 + 慢燃木，
## 头顶（屏幕上方）放着能烧的东西才热：拿走立刻凉，放回又热；热着每 4 秒清自己 1 层【寒冷】。
## 自动添火接在 MAP05-B 的寒意上，不在这里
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
	t.begin("MAP05-E · 什么能烧：木、布材料加挂毯和木雕神像；武器、背包、金属和借来的不行")
	var db := T110._db()
	for id in [WOOD, &"snow_down", &"pine_resin", &"wool_cloth", &"silk_bolt", &"tapestry", &"brocade_tapestry", &"wooden_idol", &"hardwood_plank"]:
		t.check(Fuel.burnable(db.get_def(id)), "%s 能烧" % id)
	for id in [&"copper_ingot", &"shortsword", &"glowcap", ANTLER, WARMER]:
		t.check(not Fuel.burnable(db.get_def(id)), "%s 不能烧" % id)
	for id in db.ids(true):
		var d: ItemDef = db.get_def(id)
		if (d.is_bag or d.tags.has(&"weapon") or d.is_commission()) and Fuel.burnable(d):
			t.check(false, "%s 是武器、背包或任务物，不该能烧" % id)
	var plank := ItemInstance.create(db.get_def(&"hardwood_plank"))
	t.check(Fuel.can_burn(plank), "自己的木板能烧")
	plank.set_pinned(true)
	t.check(not Fuel.can_burn(plank), "钉死的借件不能烧")


static func run_hot(t: TestCase) -> void:
	t.begin("MAP05-E · 手炉：头顶有燃料才热；拿走立刻凉，放回又热；不能烧的、摆在旁边的不算；转了朝向还是看屏幕上方")
	var db := T110._db()
	var board := GridInventory.new(Vector2i(4, 4), 1, false)
	var warmer := ItemInstance.create(db.get_def(WARMER))
	t.check(board.place(warmer, Vector2i(1, 2), 0), "手炉竖着摆")
	t.check(not Fuel.hot(board, warmer) and not _in_spec(board, warmer.uid), "头顶空着：凉，不参战")
	var wood := ItemInstance.create(db.get_def(WOOD))
	board.place(wood, Vector2i(1, 0), 0)
	t.check(Fuel.hot(board, warmer) and _in_spec(board, warmer.uid), "头顶放慢燃木：热，参战")
	t.check(Fuel.above(board, warmer) == wood, "烧的会是头顶那一件")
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
	t.check(Fuel.hot(board, warmer), "横着放：两列里有一列头顶是燃料就热")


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
	Support.cleanup(PREFIX)
	var p := Support.paths(PREFIX)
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
		_close(game)
		return
	flow.next_run_seed = 5
	setup.show_page(2)
	if setup.needs_spawn():
		setup.pick_spawn(setup._preview.entry_ids()[0])
	t.check(Support.depart(setup), "出发")
	var run: RunState = flow.run
	if run == null:
		_close(game)
		return
	Support.skip_opening_pick(game.base(), run)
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


static func _close(game) -> void:
	game.flow.to_main_menu()
	game.queue_free()
	Support.cleanup(PREFIX)
