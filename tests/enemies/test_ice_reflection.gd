## FORD-BOSS-03：冰下的人（设计稿 docs/plans/2026-12-24-under-the-ice.md）——
## 棋盘是玩家开战那一刻的背包左右翻过来；打六折、没有的几类；左右轮着掉列；准备界面挪一件跟着变；三位首领机会一样、另两位逐种子不变
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Mine := preload("res://tests/map/test_map04_sunken_mine.gd")
const Ford := preload("res://tests/battle/test_map05_d_bosses.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const BOSS := IceTwin.ENEMY
const SIZE := Vector2i(8, 6)


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("frozen_ford", ["carry"])


## [param rows] = [[道具 id, 位置, 朝向]…]，铺满包
static func _board(t: TestCase, c: TestSupport.Content, rows: Array) -> GridInventory:
	var b := GridInventory.new(SIZE, 0, false)
	for r: Array in rows:
		t.check(b.place(ItemInstance.create(c.items.get_def(StringName(r[0])), 0), r[1], r[2] if r.size() > 2 else 0), "摆下 %s" % [r])
	return b


static func _content() -> Dictionary:
	return {"enemy": String(BOSS), "strength": 3, "board": [5, 4], "items": []}


static func _twin(c: TestSupport.Content, b: GridInventory) -> GridInventory:
	return EnemyKit.board_of(IceTwin.learn(_content(), b), c.items)


static func _spec(c: TestSupport.Content, b: GridInventory) -> CombatantSpec:
	return EnemyKit.spec_of(IceTwin.learn(_content(), b), c.enemies, c.pool, c.items)


static func _cells(b: GridInventory, id: StringName) -> Array:
	for raw in b.items():
		var it := raw as ItemInstance
		if it.def.id == id:
			var out := it.cells().map(func(p: Vector2i) -> Vector2i: return it.origin + p)
			out.sort()
			return out
	return []


static func _mirror(cells: Array) -> Array:
	var out := cells.map(func(p: Vector2i) -> Vector2i: return Vector2i(SIZE.x - 1 - p.x, p.y))
	out.sort()
	return out


static func run_mirror(t: TestCase) -> void:
	t.begin("FORD-BOSS-03 · 左右翻过来：全部武器、盾、护甲、饰物、包，四个朝向逐格核对（长件、带角的件都在里面）")
	var c := _c()
	var seen := 0
	var bad: Array = []
	var odd := 0
	for id: StringName in c.items.all_ids():
		var def := c.items.get_def(id)
		if def.shape == null or not IceTwin.fights(def):
			continue
		for rot in 4:
			var b := GridInventory.new(SIZE, 0, false)
			var it := ItemInstance.create(def, 0)
			if not b.place(it, Vector2i(1, 1), rot) or not IceTwin.copies(b, it):
				continue
			seen += 1
			var got := _cells(_twin(c, b), id)
			var want := _mirror(_cells(b, id))
			if got != want:
				bad.append([id, rot])
			var box: Array = _cells(b, id)
			odd += 1 if want.map(func(p: Vector2i) -> int: return p.x - (want[0] as Vector2i).x) != box.map(func(p: Vector2i) -> int: return p.x - (box[0] as Vector2i).x) else 0
	t.eq(bad, [], "逐格都是镜像")
	t.check(seen > 300 and odd > 30, "看了 %d 种摆法，其中 %d 种翻过来不是原样" % [seen, odd])


static func run_links(t: TestCase) -> void:
	t.begin("FORD-BOSS-03 · 标记格：左右两侧的不跟着翻，联动断；头顶脚下的跟着翻，联动还在")
	var c := _c()
	var sides := 0
	var stands := 0
	var wrong: Array = []
	for id: StringName in c.items.all_ids():
		var def := c.items.get_def(id)
		if def.adjacency == null or def.adjacency.grant_cells.is_empty() or def.shape == null:
			continue
		for rot in 4:
			var w := def.shape.size_rotated(rot).x
			var flip := IceTwin.flipped(def, rot)
			for i in def.adjacency.grant_cells.size():
				var was := def.shape.transform_point(def.adjacency.grant_cells[i], rot)
				var now := flip.shape.transform_point(flip.adjacency.grant_cells[i], posmod(-rot, 4))
				var side := was.x < 0 or was.x >= w
				sides += 1 if side else 0
				stands += 0 if side else 1
				if now != (was if side else Vector2i(w - 1 - was.x, was.y)):
					wrong.append([id, rot, was, now])
	t.eq(wrong, [], "每个标记格都在该在的那一侧")
	t.check(sides > 10 and stands > 10, "两种都看过：侧面 %d，上下 %d" % [sides, stands])


static func run_weaker(t: TestCase) -> void:
	t.begin("FORD-BOSS-03 · 伤害、格挡、护甲各打六折，生命只算它自己的；词条和品质一起照过去")
	var c := _c()
	var b := _board(t, c, [["shortsword", Vector2i(0, 0)], ["round_shield", Vector2i(3, 0)], ["chain_mail", Vector2i(5, 0)]])
	for raw in b.items():
		(raw as ItemInstance).set_new_quality(1)
	var me := BattleCompiler.compile(b)
	var it := _spec(c, b)
	t.eq(it.items.size(), 3, "三件都照过去")
	for id: StringName in [&"shortsword", &"round_shield", &"chain_mail"]:
		var mine := (me.items.filter(func(x: CompiledItem) -> bool: return x.def_id == id)[0] as CompiledItem).stats
		var its := (it.items.filter(func(x: CompiledItem) -> bool: return x.def_id == id)[0] as CompiledItem).stats
		for key: StringName in [BattleStats.DAMAGE, BattleStats.MAX_ARMOR]:
			if mine.has(key):
				t.check(absf(StatMath.to_float(its.total_of(key)) - StatMath.to_float(mine.total_of(key)) * 0.6) < 0.02, "%s 的 %s 六折" % [id, key])
		if mine.has(BattleStats.BLOCK):
			t.eq(its.total_of(BattleStats.BLOCK), roundi(StatMath.to_float(mine.total_of(BattleStats.BLOCK)) * 0.6) * StatMath.ONE, "格挡六折取整")
	var bare := _spec(c, GridInventory.new(SIZE, 0, false))
	t.eq(it.max_hp, bare.max_hp, "生命和照了什么无关（%d）" % it.max_hp_int())
	t.check(it.max_hp_int() >= 540 and it.max_hp_int() <= 600, "和另两位首领差不多（%d）" % it.max_hp_int())
	for raw in _twin(c, b).items():
		t.eq((raw as ItemInstance).state, b.items().filter(func(x: ItemInstance) -> bool: return x.def.id == (raw as ItemInstance).def.id)[0].state, "品质照过去")


static func run_absent(t: TestCase) -> void:
	t.begin("FORD-BOSS-03 · 它没有的：药、吃的、宠物、扔的罐子、角色牌、材料；标了不参战的也没有；信仰没有")
	var c := _c()
	for id: StringName in [&"salve", &"meat_stew", &"pet_ram_lamb", &"fire_jar", &"spyglass", &"iron_ore"]:
		var b := GridInventory.new(SIZE, 0, false)
		t.check(b.try_add(ItemInstance.create(c.items.get_def(id), 0)), "摆下 %s" % id)
		t.eq(_twin(c, b).items().size(), 0, "%s 不照" % id)
	var b2 := _board(t, c, [["shortsword", Vector2i(0, 0)], ["blessed_shield", Vector2i(3, 0)]])
	(b2.items()[0] as ItemInstance).set_benched(true)
	t.eq(_cells(_twin(c, b2), &"shortsword"), [], "不参战的不照")
	t.eq(_spec(c, b2).faith, &"", "不奉神")
	var before := b2.to_dict()
	_spec(c, b2)
	t.eq(b2.to_dict(), before, "玩家自己的背包没动")
	t.eq(IceTwin.learn({"enemy": "white_elk", "items": []}, b2), {"enemy": "white_elk", "items": []}, "别的敌人原样")


static func _falls(r: BattleResult) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"trick") == IceTwin.TRICK)


static func run_fall(t: TestCase) -> void:
	t.begin("FORD-BOSS-03 · 每 5 秒掉一列：先左后右轮着来，掉了不再出手，盾掉了格挡没了；掉完为止；回放一致")
	var c := _c()
	# 玩家从左到右：短剑、匕首、圆盾、长剑；它那边反过来
	var b := _board(t, c, [["shortsword", Vector2i(0, 0)], ["knife", Vector2i(3, 0)], ["round_shield", Vector2i(4, 0)], ["longsword", Vector2i(7, 0)]])
	var foe := _spec(c, b)
	var name_of := func(uid: int) -> String: return String(foe.item_of(uid).def_id)
	var me := CombatantBaseline.new()
	me.base_stats = {"max_hp": 90000.0}
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var r := BattleSim.run(BattleCompiler.compile(null, CompileInput.of(me)), foe, rng, 32.0)
	var falls := _falls(r)
	t.eq(falls.map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time)), [5.0, 10.0, 15.0, 20.0], "四列，掉完就停")
	t.eq(falls.map(func(e: BattleEvent) -> Array: return (e.payload["stopped"] as Array).map(name_of)), [["longsword"], ["shortsword"], ["round_shield"], ["knife"]], "先左后右")
	var late := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 1 and e.time > 20 * StatMath.ONE)
	t.eq(late.size(), 0, "掉完以后一下都不出")
	for e: BattleEvent in falls:
		for uid: int in e.payload["stopped"]:
			t.check(not r.log.any(func(f: BattleEvent) -> bool: return f.name == BattleEvent.ITEM_FIRED and f.side == 1 and f.get_int(&"uid") == uid and f.time > e.time), "%s 掉了就不再出手" % name_of.call(uid))
	t.check(FoeTrick.message(falls[0], func(uid: int) -> String: return name_of.call(uid)).contains("longsword"), "战记写掉了什么")
	t.check(FoeTrick.intel(foe).contains(Names.of(c.items.get_def(&"longsword"))), "敌情写先掉哪件：%s" % FoeTrick.intel(foe))
	var rt := CombatantRuntime.from_spec(foe, 1)
	t.check(rt.block_effective_layer() > 0, "开战时有格挡")
	var rules: Array[AbilityRule] = []
	var again := BattleInputCodec.decode(BattleInputCodec.encode(foe, rules, {}), rules)
	rng.seed = 3
	t.eq(BattleSim.run(BattleCompiler.compile(null, CompileInput.of(me)), again, rng, 32.0).log.size(), r.log.size(), "战斗包存下再打，一样")
	t.eq(_falls(BattleSim.run(BattleCompiler.compile(null, CompileInput.of(me)), _spec(c, GridInventory.new(SIZE, 0, false)), rng, 12.0)).size(), 0, "空包进去：没东西可掉，不出错")


static func run_shield_gone(t: TestCase) -> void:
	t.begin("FORD-BOSS-03 · 盾掉下去以后，挨的打不再减")
	var c := _c()
	var foe := _spec(c, _board(t, c, [["tower_shield", Vector2i(0, 0)]]))
	var b := GridInventory.new(SIZE, 0, false)
	b.try_add(ItemInstance.create(c.items.get_def(&"knife"), 0))
	var rng := RandomNumberGenerator.new()
	var r := BattleSim.run(BattleCompiler.compile(b), foe, rng, 12.0)
	var early := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.time < 5 * StatMath.ONE)
	var late := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.time > 5 * StatMath.ONE)
	t.check(not early.is_empty() and not late.is_empty(), "前后都挨过")
	if not early.is_empty() and not late.is_empty():
		t.check((early[0] as BattleEvent).get_int(&"block") > 0 and (late[-1] as BattleEvent).get_int(&"block") == 0, "先挡后不挡：%s / %s" % [early[0].payload, late[-1].payload])


static func run_pick(t: TestCase) -> void:
	t.begin("FORD-BOSS-03 · 三位机会一样；没轮到第三位的种子，核心点内容和以前逐字一样")
	var seen := {}
	for s in 6000:
		var k := FordCore.third(s)
		seen[k] = int(seen.get(k, 0)) + 1
	t.check(absf(float(seen[true]) / 6000.0 - 1.0 / 3.0) < 0.02, "三分之一（%d / 6000）" % seen[true])
	var c := Base._content()
	var kept := 0
	var swapped := 0
	for s in 24:
		var got: Array = Ford._start(t, c, 100 + s)
		if got.is_empty():
			continue
		var r: RunState = got[1]
		var core := FordCore.core_node(r)
		var pool_pick := EnemyPlacer.pick(r.pool, r.enemies, core, 3, RandomNumberGenerator.new())
		t.check(pool_pick == null or pool_pick.enemy != BOSS, "敌池自己不抽它")
		if FordCore.boss_of(r) == BOSS:
			swapped += 1
			t.check(FordCore.third(r.run_seed), "只在轮到的种子出现")
			t.eq(core.content.get("spoils"), ["clear_ice"], "必掉不化的冰")
			t.check(not (core.content.get("items", []) as Array).any(func(e: Dictionary) -> bool: return not bool(e.get("carried", false))), "原内容里没有玩家的东西，也没有别的首领的武器")
		else:
			kept += 1
			t.check(not FordCore.third(r.run_seed) and not core.content.has("twin"), "没轮到的照旧")
		r.dispose()
	t.check(kept > 0 and swapped > 0, "两种都见过（%d / %d）" % [kept, swapped])
	S.cleanup(Mine.SLOT)


static func run_in_run(t: TestCase) -> void:
	t.begin("FORD-BOSS-03 · 正式战：挪一件它跟着变；打赢掉不化的冰、不掉玩家的东西；百科记下第一次的摆法，之后不改；读档还在")
	var c := Base._content()
	var got: Array = Ford._with_boss(t, c, BOSS)
	if got.is_empty():
		return
	var f: GameFlow = got[0]
	var r: RunState = got[1]
	t.check(String(Signs._clue(String(BOSS)).get("zh", "")).contains("冰下面有灯"), "迹象")
	r.player_baseline = CombatantBaseline.with_hp(100000)
	S.activate(r, &"war_pack")
	S.activate(r, &"shortsword")
	var core := FordCore.core_node(r)
	r.travel.start_at(core.id)
	r.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	t.check(String(Signs._fact(r, r.events.pending_battle_spec(), core).get("zh", "")).contains("左右翻过来"), "敌情说明")
	var mine: ItemInstance = r.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"shortsword")[0]
	var before := _cells(r.events.pending_battle_board(), &"shortsword")
	t.eq(before.size(), mine.cells().size(), "它也有一把短剑")
	var spot := Vector2i(-1, -1)
	for x in r.board.size.x:
		for y in r.board.size.y:
			if spot.x < 0 and Vector2i(x, y) != mine.origin and r.board.can_place_item(mine, Vector2i(x, y), mine.rotation):
				spot = Vector2i(x, y)
	if spot.x >= 0:
		var rot := mine.rotation
		r.board.remove(mine.uid)
		r.board.place(mine, spot, rot)
		t.check(_cells(r.events.pending_battle_board(), &"shortsword") != before, "挪一下它也挪")
	else:
		r.board.remove(mine.uid)
		t.eq(_cells(r.events.pending_battle_board(), &"shortsword"), [], "拿走它也没了")
	t.eq(f.encyclopedia().has_page(String(TwinPage.PAGE)), false, "没赢过：百科没有这一页")
	var layout := RunState.layout_of(r.battle_board())
	r.events.start_pending_battle()
	t.check(r.boss_cleared, "打掉了首领")
	t.eq(f.meta.twin_layout.get("layout"), layout, "记下这一场的摆法")
	t.eq(f.encyclopedia().has_page(String(TwinPage.PAGE)), true, "百科多一页")
	f.show_encyclopedia(String(TwinPage.PAGE))
	t.eq(f.screen, GameFlow.Screen.ENCYCLOPEDIA, "翻得到那一页")
	t.eq(TwinPage.record(f.meta, BOSS, r.compile_player(true)), false, "只记第一次")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), r.items, f.meta.rules)
	var page := TwinPage.board_of(back, r.items)
	t.eq(page.items().size() if page != null else -1, layout.size(), "读档还在，摆得出来")
	t.eq(TwinPage.clean({"size": "x"}), {}, "认不出的当没有")
	r.dispose()
	S.cleanup(Mine.SLOT)
