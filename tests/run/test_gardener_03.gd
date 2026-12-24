## GARDENER-03 园丁：嫁接（四类各一场、混搭、提示同序）、连根（跨包、隔着空格不算）、篱笆（卡表的例子、缺一角失效、不叠加）、
## 九张基础专属每级各一次；没带作物时战斗逐条不变；存读
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const CatTest := preload("res://tests/run/test_collector_catalog.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Garden := preload("res://core/battle/roles/gardener_battle.gd")
const Codec := preload("res://core/battle/battle_input_codec.gd")
const PREFIX := "gardener_03"
const ONE := StatMath.ONE


static func _near(t: TestCase, got: float, want: float, eps: float, why: String) -> void:
	t.check(absf(got - want) <= eps, "%s（得 %s，要 %s）" % [why, got, want])


#region 摆法
static func _board(size := Vector2i(8, 8), loose := true) -> GridInventory:
	var b := GridInventory.new(size, 1, true)
	b.loose_cells = loose
	return b


static func _put(t: TestCase, b: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, rot: int = 0) -> int:
	var inst := ItemInstance.create(db.get_def(id))
	t.check(b.place(inst, at, rot), "摆 %s 在 %s" % [id, at])
	return inst.uid


## 「植剑空」这样的行：植 = 黑豆，石 = 铜矿石（1 格），点 = 空
static func _rows(t: TestCase, b: GridInventory, db: ItemDatabase, rows: Array, at: Vector2i) -> Dictionary:
	var out := {}
	for y in rows.size():
		for x in String(rows[y]).length():
			var c := String(rows[y])[x]
			if c != ".":
				out[Vector2i(x, y)] = _put(t, b, db, &"black_bean" if c == "p" else &"copper_ore", at + Vector2i(x, y))
	return out


static func _free(b: GridInventory) -> Array:
	var got: Array = (GardenerCards.layout(b, false, false, true)["exempt"] as Dictionary).keys()
	got.sort()
	return got


static func run_fence(t: TestCase) -> void:
	t.begin("GARDENER-03 · 篱笆：三个例子、四个方向、缺角漏出、单排不算、只借一条边、外圈作物照样计重")
	var db := TestSupport.load_content("free_mode", []).items
	var b := _board()
	var ring := _rows(t, b, db, ["ppp", "pop", "ppp"], Vector2i(2, 2))
	t.eq(_free(b), [ring[Vector2i(1, 1)]], "围一圈：中间的免重，外圈照重")
	b.remove(ring[Vector2i(0, 0)])
	t.eq(_free(b), [], "缺一个角：斜着漏出去，立刻恢复")

	for turn: Array in [[["pop", "ppp"], Vector2i(2, 0)], [["ppp", "pop"], Vector2i(2, 6)], [["pp", "op", "pp"], Vector2i(0, 2)], [["pp", "po", "pp"], Vector2i(6, 2)]]:
		b = _board()
		var got := _rows(t, b, db, turn[0], turn[1])
		var inside: int = got.values().filter(func(u: int) -> bool: return b.get_item(u).def.id == &"copper_ore")[0]
		t.eq(_free(b), [inside], "借棋盘边：%s" % [turn[0]])
	b = _board()
	_rows(t, b, db, ["pop"], Vector2i(2, 0))
	t.eq(_free(b), [], "只有一排不成立")
	b = _board()
	_rows(t, b, db, ["op", "pp"], Vector2i(0, 0))
	t.eq(_free(b), [], "靠角：要借两条边，不成立")

	b = _board(Vector2i(8, 8), false)
	_put(t, b, db, &"bag_leather", Vector2i(2, 3))
	var bag := b.bags()[0] as ItemInstance
	var wide := bag.def.shape.size_rotated(0)
	t.check(wide.x >= 3 and wide.y >= 2, "皮包够摆")
	var in_bag := _rows(t, b, db, ["pop", "ppp"], Vector2i(2, 3))
	t.eq(_free(b), [in_bag[Vector2i(1, 0)]], "借背包上边")

	b = _board()
	var two := _rows(t, b, db, ["ppppppp", "poopo.p", "ppppppp"], Vector2i(0, 3))
	var want: Array = [two[Vector2i(1, 1)], two[Vector2i(2, 1)], two[Vector2i(3, 1)], two[Vector2i(4, 1)]]
	want.sort()
	t.eq(_free(b), want, "大圈里再隔开：里面的都免重，隔断那株也在圈里")
	b = _board()
	var apart := _rows(t, b, db, ["ppp.ppp", "pop.pop", "ppp.ppp"], Vector2i(0, 3))
	t.eq(_free(b), [apart[Vector2i(1, 1)], apart[Vector2i(5, 1)]], "两圈各自独立")
	b = _board()
	for x in range(1, 5):
		for y in range(1, 6):
			if x in [1, 4] or y in [1, 5]:
				_put(t, b, db, &"black_bean", Vector2i(x, y))
	var sword := _put(t, b, db, &"shortsword", Vector2i(2, 2))
	t.eq(_free(b), [sword], "多格道具整件在里面")
	b = _board()
	var solid := _rows(t, b, db, ["ppp", "ppp", "ppp"], Vector2i(3, 3))
	t.eq(_free(b), [solid[Vector2i(1, 1)]], "围在正中的作物自己也免重")


static func run_weave(t: TestCase) -> void:
	t.begin("GARDENER-03 · 连根：两件以上才算一丛，跨包能连，隔空格不连；不经道具接下一丛；嫁接读整丛、按最上最左排、同种一次")
	var db := TestSupport.load_content("free_mode", []).items
	var b := _board(Vector2i(8, 8), false)
	_put(t, b, db, &"bag_leather", Vector2i(0, 0))
	var step := (b.bags()[0] as ItemInstance).def.shape.size_rotated(0).x
	_put(t, b, db, &"bag_leather", Vector2i(step, 0))
	var bean := _put(t, b, db, &"black_bean", Vector2i(step - 1, 0))
	var mint := _put(t, b, db, &"mint_bundle", Vector2i(step, 0))
	var knife := _put(t, b, db, &"knife", Vector2i(step - 2, 0))
	var stone := _put(t, b, db, &"copper_ore", Vector2i(step + 1, 0))
	var got := GardenerCards.layout(b, true, true, false)
	t.eq(got["clusters"], [[bean, mint]], "跨包也是一丛")
	t.eq(got["peers"], {knife: [stone], stone: [knife]}, "贴着同一丛的互相算相邻")
	t.eq((got["graft"][knife] as Array).map(func(e: Dictionary) -> String: return e["id"]), ["black_bean", "mint_bundle"], "武器嫁接整丛")
	t.eq((GardenerCards.layout(b, true, false, false)["graft"][knife] as Array).size(), 1, "没有连根：只认挨着的那件")
	b.garden = func(at: GridInventory) -> Dictionary: return GardenerCards.layout(at, true, true, false)
	t.eq(RuleBreakers.peers(b, knife), [stone] as Array[int], "相邻判定用同一份")
	t.eq(RuleBreakers.peers(b.layout_copy(), knife), [stone] as Array[int], "试摆的副本照样连")
	b.get_item(mint).def = db.get_def(&"copper_ore")
	b.changed.emit()
	b.remove(mint)
	t.eq(GardenerCards.layout(b, true, true, false)["clusters"], [], "中间空出一格：断开")

	b = _board()
	_put(t, b, db, &"black_bean", Vector2i(0, 1))
	_put(t, b, db, &"mint_bundle", Vector2i(0, 2))
	var near := _put(t, b, db, &"knife", Vector2i(1, 1))
	_put(t, b, db, &"black_bean", Vector2i(2, 1))
	_put(t, b, db, &"dried_herbs", Vector2i(3, 1))
	_put(t, b, db, &"mountain_pear", Vector2i(1, 3))
	var row: Array = GardenerCards.layout(b, true, true, false)["graft"][near]
	t.eq(row.map(func(e: Dictionary) -> String: return e["group"]), ["staple", "herb", "veg", "fruit"], "两丛一起读：先上后下、先左后右，黑豆只算一次")
	t.eq((GardenerCards.layout(b, false, true, false)["peers"] as Dictionary).size(), 0, "只有一件贴着：没有新相邻")

	b = _board()
	var whet := _put(t, b, db, &"whetstone", Vector2i(0, 0))
	_put(t, b, db, &"black_bean", Vector2i(1, 0))
	_put(t, b, db, &"black_bean", Vector2i(2, 0))
	var far := _put(t, b, db, &"knife", Vector2i(3, 0))
	var plain := BattleCompiler.compile_board(b).item_of(far).stats.total_of(&"damage", 0)
	b.garden = func(at: GridInventory) -> Dictionary: return GardenerCards.layout(at, false, true, false)
	t.check(BattleCompiler.compile_board(b).item_of(far).stats.total_of(&"damage", 0) > plain, "磨刀石隔着一丛黑豆照样磨到刀")
	t.eq(RuleBreakers.bridge_links(b), [[whet, far, "grant"]], "高亮连到谁")
#endregion


#region 战斗
## 每秒打一下 [param dmg]、每下耗 [param cost] 耐力的武器
static func _weapon(uid: int, dmg: float, cost: float = 0.0, at: float = 1.0) -> CompiledItem:
	var cd := CooldownCadence.new()
	cd.seconds = at
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = dmg
	var costs: Array = []
	if cost > 0.0:
		var c := ResourceCost.new()
		c.amount = cost
		costs.append(c)
	var it := H._compiled(uid, "sword", {}, [H._rule(OnSchedule.new(), cd, [e], costs)])
	it.tags = [&"weapon"] as Array[StringName]
	return it


static func _fight(garden: Dictionary, items: Array, foe_armor: int = 0, foe_items: Array = [], armor: int = 0, first: int = 0) -> BattleContext:
	var me := CatTest._player({}, items)
	me.baseline.set_base(BattleStats.MAX_ARMOR, armor * ONE)
	GardenerBattle.of(me).read({"garden": garden})
	me.first_cost_pct = first
	return CatTest._ctx(me, CatTest._foe(1000.0, foe_armor, foe_items))


static func _row(groups: Array) -> Array:
	return groups.map(func(g: String) -> Dictionary: return {"id": g, "group": g})


static func _grafts(ctx: BattleContext) -> Array:
	return ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == Garden.EFFECT) \
		.map(func(e: BattleEvent) -> Array: return [String(e.payload["group"]), snappedf(StatMath.to_float(e.get_int(&"fp")), 0.01)])


static func run_graft(t: TestCase) -> void:
	t.begin("GARDENER-03 · 嫁接：四类各一场，再混搭一场；护甲也算实际伤害；落空照轮、出不了手不轮")
	var ctx := _fight({"graft": {7: _row(["staple"])}}, [_weapon(7, 20, 10)])
	H._advance_to(ctx, 1.0)
	t.eq(CatTest._res(ctx, 0, BattleStats.RES_STAMINA), 93 * ONE, "主食：耗 10 返 3")
	ctx = _fight({"graft": {7: _row(["veg"])}}, [_weapon(7, 20)], 5)
	H._advance_to(ctx, 1.0)
	t.eq(CatTest._res(ctx, 0, BattleStats.RES_ARMOR), 4 * ONE, "蔬菜：打掉 5 甲 15 血，得 4 护甲")
	ctx = _fight({"graft": {7: _row(["fruit"])}}, [_weapon(7, 20)])
	ctx.sides[0].resources.change(BattleStats.RES_HP, -50 * ONE, BattleEvent.REASON_DAMAGE)
	H._advance_to(ctx, 1.0)
	t.eq(CatTest._hp(ctx, 0), 53 * ONE, "水果：回 3")
	ctx = _fight({"graft": {7: _row(["herb"])}}, [_weapon(7, 20, 0, 5.0)])
	H._advance_to(ctx, 5.0)
	t.eq(CatTest._hp(ctx, 1), 980 * ONE, "药材：当场只有武器那一下")
	H._advance_to(ctx, 6.0)
	t.eq(CatTest._hp(ctx, 1), 978 * ONE, "一秒后发作 2")
	H._advance_to(ctx, 8.5)
	t.eq(CatTest._hp(ctx, 1), 974 * ONE, "三秒一共 6")
	var poison := ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and String(e.payload.get("origin", "")) == Garden.ORIGIN_GRAFT)
	t.eq(poison.size(), 3, "三份")

	ctx = _fight({"graft": {7: _row(["staple", "veg", "herb"])}}, [_weapon(7, 20, 10)])
	H._advance_to(ctx, 4.0)
	t.eq(_grafts(ctx), [["staple", 3.0], ["veg", 4.0], ["herb", 6.0], ["staple", 3.0]], "混搭：按顺序轮，再从头来")
	ctx = _fight({"graft": {7: _row(["staple", "veg"]), 8: _row(["veg"])}}, [_weapon(7, 20, 10), _weapon(8, 10)])
	H._advance_to(ctx, 1.0)
	t.eq(_grafts(ctx).map(func(r: Array) -> String: return r[0]), ["staple", "veg"], "两把武器各自计数")
	ctx = _fight({"graft": {7: _row(["veg", "staple"])}}, [_weapon(7, 20, 60)])
	H._advance_to(ctx, 2.0)
	t.eq(int(GardenerBattle.of(ctx.sides[0]).step[7]), 1, "第二下耐力不够：没出手就不轮")
	ctx = _fight({"graft": {7: _row(["veg", "staple"])}}, [_weapon(7, 0, 10)])
	H._advance_to(ctx, 2.0)
	t.eq(_grafts(ctx), [["staple", 3.0]], "没打出伤害：这一项空过，照样轮到下一项")


static func run_battle_perks(t: TestCase) -> void:
	t.begin("GARDENER-03 · 荆棘、配菜、疏枝每级各一次；连乘；入参存读")
	for lv in [1, 2, 3]:
		var ctx := _fight({"thorn": GardenerCards.THORN_PCT[lv]}, [], 0, [_weapon(9, 8)], 100)
		H._advance_to(ctx, 3.0)
		t.eq(CatTest._hp(ctx, 1), 1000 * ONE - roundi(8 * ONE * GardenerCards.THORN_PCT[lv] / 100.0), "荆棘%d：第一次掉 8 甲，只反击一次" % lv)
		ctx = _fight({"prune": {7: GardenerCards.PRUNE_PCT[lv]}}, [_weapon(7, 10, 0, 2.0), _weapon(8, 10, 0, 2.0)])
		var first := {}
		H._advance_to(ctx, 4.5)
		for e: BattleEvent in ctx.log:
			if e.name == BattleEvent.ITEM_FIRED:
				(first.get_or_add(e.get_int(&"uid"), []) as Array).append(StatMath.to_float(e.time))
		_near(t, first[7][0], 2.0 * (100 - GardenerCards.PRUNE_PCT[lv]) / 100.0, 0.01, "疏枝%d：第一次提前" % lv)
		_near(t, first[7][1] - first[7][0], 2.0, 0.01, "之后照旧")
		_near(t, first[8][0], 2.0, 0.01, "别的武器不变")
		ctx = _fight({}, [_weapon(7, 10, 20)], 0, [], 0, GardenerCards.SIDES_PCT[lv] * 2)
		H._advance_to(ctx, 1.0)
		t.eq(CatTest._res(ctx, 0, BattleStats.RES_STAMINA), 100 * ONE - roundi(ONE * 20 * (100 - 2 * GardenerCards.SIDES_PCT[lv]) / 100.0), "配菜%d 两种水果：第一下少耗" % lv)
		H._advance_to(ctx, 2.0)
		t.eq(CatTest._res(ctx, 0, BattleStats.RES_STAMINA), 80 * ONE - roundi(ONE * 20 * (100 - 2 * GardenerCards.SIDES_PCT[lv]) / 100.0), "第二下照付")
	var spec := CombatantSpec.new()
	GardenerBattle.of(spec).read({"garden": {"graft": {7: _row(["veg"])}, "prune": {8: 15}, "thorn": 25}})
	spec.first_cost_pct = 10
	var back := Codec.decode(JSON.parse_string(JSON.stringify(Codec.encode(spec, [] as Array[AbilityRule], {}))), [] as Array[AbilityRule])
	t.eq([GardenerBattle.of(back).cards(), back.first_cost_pct], [GardenerBattle.of(spec).cards(), 10], "战斗入参走一圈 JSON 不变")
#endregion


#region 一局
static func _begin(t: TestCase) -> Array:
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var flow := Support.flow(content, PREFIX)
	Support.pass_tutorials(flow)
	flow.meta.commissions.grants["nursery"] = true
	flow.sow_crop(0, &"rope_hemp")
	var rs := flow.begin(content.chapter, null, 5, [] as Array[int], load("res://data/characters/gardener.tres") as CharacterDef, [{"id": "bag_leather", "x": 0, "y": 0, "rot": 0}])
	t.not_null(rs, "开局")
	if rs != null and rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	return [flow, content, rs]


static func _take(rs: RunState, key: String, n: int = 1) -> void:
	LevelModule.of(rs).taken["card_gardener_" + key] = n


static func _add(t: TestCase, rs: RunState, id: StringName, at: Vector2i) -> ItemInstance:
	return rs.board.get_item(_put(t, rs.board, rs.items, id, at))


static func _done(rs: RunState) -> void:
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_cards(t: TestCase) -> void:
	t.begin("GARDENER-03 · 出牌：基础九张什么信仰都出、满级退池；三张质变只给无信者，奉神后停用")
	var rs := _begin(t)[2] as RunState
	if rs == null:
		return
	var lv := LevelModule.of(rs)
	var base := {"light": 4, "pluck": 3, "herbs": 3, "chew": 3, "stroll": 3, "sides": 3, "thorn": 3, "prune": 3, "botany": 3}
	for key: String in base:
		var cid := StringName("card_gardener_" + key)
		t.check(lv.eligible(cid) and lv.card_text(cid) != "", "%s 能出" % key)
		_take(rs, key, base[key])
		t.check(not lv.eligible(cid), "%s 满级退池" % key)
	for key in ["graft", "weave", "fence"]:
		var cid := StringName("card_gardener_" + key)
		t.check(lv.eligible(cid) and lv.rules().is_qual(cid), "%s 是质变" % key)
		_take(rs, key)
	_add(t, rs, &"knife", Vector2i(0, 0))
	_add(t, rs, &"black_bean", Vector2i(1, 0))
	t.eq((rs.board.garden_view()["graft"] as Dictionary).size(), 1, "嫁接生效")
	rs.select_faith(&"nature")
	t.eq([GardenerCards.rank(rs, "graft"), GardenerCards.rank(rs, "fence"), GardenerCards.rank(rs, "thorn")], [0, 0, 3], "奉神后质变停用、基础照旧")
	t.eq((rs.board.garden_view()["graft"] as Dictionary).size(), 0, "武器不再嫁接")
	_done(rs)


static func run_marks(t: TestCase) -> void:
	t.begin("GARDENER-03 · 背包高亮：一丛描一圈、免重的单独描；拖着作物时按试摆的样子画，不动真棋盘")
	var rs := _begin(t)[2] as RunState
	if rs == null:
		return
	for x in 2:
		_add(t, rs, &"black_bean", Vector2i(x, 1))
	var corner := _add(t, rs, &"black_bean", Vector2i(2, 1))
	_add(t, rs, &"black_bean", Vector2i(0, 0))
	_add(t, rs, &"copper_ore", Vector2i(1, 0))
	var view := InventoryView.new()
	view.set_inventory(rs.board)
	t.eq([view.garden_marks().get("clusters", []), view.garden_marks().get("exempt", [])], [[], []], "没有牌：不画")
	_take(rs, "weave")
	_take(rs, "fence")
	rs.board.remove(corner.uid)
	var before := view.garden_marks()
	t.eq((before["clusters"] as Array).map(func(c: Dictionary) -> int: return c.size()), [3], "三株一丛")
	t.eq(before["exempt"], [], "缺一角：没有免重")
	var count := rs.board.items().size()
	view.set_held(rs.items.get_def(&"black_bean"), 0)
	view.set_preview([Vector2i.ZERO] as Array[Vector2i], Vector2i(2, 0), true)
	t.eq((view.garden_marks()["clusters"] as Array).map(func(c: Dictionary) -> int: return c.size()), [3], "拖着的那株没接上：不并进来，单株不描圈")
	view.set_preview([Vector2i.ZERO] as Array[Vector2i], Vector2i(2, 1), true)
	t.eq((view.garden_marks()["clusters"] as Array).map(func(c: Dictionary) -> int: return c.size()), [4], "拖到接上的地方：四株一丛")
	t.eq(rs.board.items().size(), count, "只是试摆")
	view.free()
	_done(rs)


static func run_weight(t: TestCase) -> void:
	t.begin("GARDENER-03 · 负重：轻装采收四级、篱笆免重、同一件不减两遍、悬浮窗同一个数")
	var rs := _begin(t)[2] as RunState
	if rs == null:
		return
	var b := rs.board
	t.eq(b.bag_at(Vector2i(2, 1)) != 0, true, "包盖着 3×2")
	var free := rs.carry_weight()
	for x in 3:
		_add(t, rs, &"black_bean", Vector2i(x, 1))
	_add(t, rs, &"black_bean", Vector2i(0, 0))
	_add(t, rs, &"black_bean", Vector2i(2, 0))
	var ore := _add(t, rs, &"copper_ore", Vector2i(1, 0))
	var ore_w := ItemWeight.of_in(ore, b)
	var crop_w := ItemWeight.of_in(b.get_item(b.cell_uid(Vector2i(0, 0))), b)
	var full := free + ore_w + 5 * crop_w
	t.eq(rs.carry_weight(), full, "没拿牌：照旧")
	for lv in [1, 2, 3, 4]:
		_take(rs, "light", lv)
		t.eq(rs.carry_weight(), full - roundi(5 * crop_w * 0.1 * lv), "轻装采收%d" % lv)
	LevelModule.of(rs).taken.erase("card_gardener_light")
	_take(rs, "fence")
	t.eq(rs.carry_weight(), full - ore_w, "借包边围住：矿石不计重")
	t.eq([GardenerCards.shown_weight(ore, b, []), GardenerCards.shown_weight(b.get_item(b.cell_uid(Vector2i(0, 0))), b, [])], [0, crop_w], "悬浮窗：矿石 0、作物照旧")
	_take(rs, "light", 4)
	t.eq(rs.carry_weight(), full - ore_w - roundi(5 * crop_w * 0.4), "两张各减各的")
	var post := b.get_item(b.cell_uid(Vector2i(0, 0)))
	b.remove(post.uid)
	t.eq(rs.carry_weight(), full - crop_w - roundi(4 * crop_w * 0.4), "拿走一株围墙：矿石立刻恢复重量")
	_done(rs)


static func run_eat(t: TestCase) -> void:
	t.begin("GARDENER-03 · 细嚼慢咽只留最高一份、开战用掉；饭后赶路每级门槛、余数保留、不超过初始倒计时；存读")
	var got := _begin(t)
	var rs := got[2] as RunState
	if rs == null:
		return
	var cd := CountdownModule.of(rs)
	var bare := StatMath.to_float(rs.compile_player(true).baseline.total_of(BattleStats.MAX_ARMOR))
	var hp := rs.compile_player(true).max_hp
	for lv in [1, 2, 3]:
		_take(rs, "chew", lv)
		GardenerCards.on_eat(rs)
		GardenerCards.on_eat(rs)
		_near(t, StatMath.to_float(rs.compile_player(true).baseline.total_of(BattleStats.MAX_ARMOR)) - bare, StatMath.to_float(hp) * GardenerCards.CHEW_PCT[lv] / 100.0, 0.01, "细嚼慢咽%d" % lv)
	_take(rs, "chew", 1)
	GardenerCards.on_eat(rs)
	t.eq(int(rs.gardener["chew"]), 9, "留最高的一份")
	GardenerCards.consume(rs)
	_near(t, StatMath.to_float(rs.compile_player(true).baseline.total_of(BattleStats.MAX_ARMOR)), bare, 0.01, "开战用掉")

	t.check(cd != null and cd.has_countdown(), "这一章有倒计时")
	_take(rs, "stroll", 1)
	var start := cd.left()
	if cd.spent() == 0:
		for i in 5:
			t.eq(GardenerCards.on_eat(rs), 0, "还没花过倒计时：先攒着")
		t.eq(cd.left(), start, "不超过初始")
	rs.travel.clock.total += 20
	rs.gardener.erase("ate")
	start = cd.left()
	for lv in [1, 2, 3]:
		_take(rs, "stroll", lv)
		var need: int = GardenerCards.STROLL_NEED[lv]
		for i in need - 1:
			t.eq(GardenerCards.on_eat(rs), 0, "第 %d 件还不返" % (i + 1))
		t.eq(GardenerCards.on_eat(rs), 1, "饭后赶路%d：吃满 %d 件返 1" % [lv, need])
	t.eq(cd.left(), start + 3, "倒计时多 3 点")
	rs.gardener["ate"] = 3
	t.eq([GardenerCards.on_eat(rs), int(rs.gardener["ate"])], [1, 2], "攒多了也只返一次，余数留着")

	var berry := _add(t, rs, &"mountain_pear", Vector2i(0, 0))
	var before := int(rs.gardener["ate"])
	t.check(not FoodModule.of(rs).eat(berry).is_empty(), "生吃山梨")
	t.check(int(rs.gardener["ate"]) != before, "真吃下去才计数")
	var kept := rs.gardener.duplicate(true)
	var back := GardenerCards.read(JSON.parse_string(JSON.stringify(rs.to_dict()))["gardener"])
	t.eq(back, kept, "存读不变")
	_done(rs)


static func run_compile(t: TestCase) -> void:
	t.begin("GARDENER-03 · 开战锁定：配菜按种类最多三种、疏枝只给挨着的、荆棘要带作物；没带作物逐种子不变")
	var got := _begin(t)
	var rs := got[2] as RunState
	if rs == null:
		return
	var knife := _add(t, rs, &"knife", Vector2i(0, 0))
	var foe := EnemyKit.spec_of({"enemy": "raider", "strength": 0, "board": [4, 3], "items": [{"id": "knife", "at": [0, 0], "rot": 0}]},
		(got[1] as TestSupport.Content).enemies, (got[1] as TestSupport.Content).pool, rs.items)
	var fight := func(seed_: int) -> Array:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_
		return BattleSim.run(rs.compile_player(true), foe, rng).log.map(func(e: BattleEvent) -> Array: return [e.name, e.side, e.time, str(e.payload)])
	var plain: Array = [1, 2, 3].map(fight)
	for key in ["graft", "weave", "fence", "light", "pluck", "herbs", "chew", "stroll", "sides", "thorn", "prune", "botany"]:
		_take(rs, key)
	t.eq([GardenerBattle.of(rs.compile_player(true)).cards(), rs.compile_player(true).first_cost_pct], [{}, 0], "没带作物：什么都不加")
	t.check([1, 2, 3].map(fight) == plain, "没带作物：三个种子逐条一样")
	_add(t, rs, &"mountain_pear", Vector2i(1, 0))
	var spec := rs.compile_player(true)
	t.eq(GardenerBattle.of(spec).cards(), {"graft": {knife.uid: [{"id": "mountain_pear", "group": "fruit"}]}, "thorn": 25, "prune": {knife.uid: 15}}, "带一只山梨")
	t.eq(spec.first_cost_pct, 6, "配菜一种")
	for lv in [2, 3]:
		_take(rs, "sides", lv)
		spec = rs.compile_player(true)
		t.eq([spec.first_cost_pct, spec.amps[-1].bonus], [GardenerCards.SIDES_PCT[lv], StatMath.from_float(GardenerCards.SIDES_HIT[lv] / 100.0)], "配菜%d：少耗，第一次出手更疼" % lv)
	t.eq(GardenerCards.tip_lines(knife, rs.board), ["[color=@grant]嫁接：%s治疗[/color]" % Names.of(rs.items.get_def(&"mountain_pear"))], "武器提示写着第一击")
	rs.board.remove(rs.board.cell_uid(Vector2i(1, 0)))
	_add(t, rs, &"black_bean", Vector2i(2, 1))
	t.eq(GardenerCards.tip_lines(knife, rs.board), [], "挪开立刻没了")
	_done(rs)


static func run_search(t: TestCase) -> void:
	t.begin("GARDENER-03 · 辨草只在作物里挪权重；顺手采摘三级概率、每点一次；百草识每种一次")
	var rs := _begin(t)[2] as RunState
	if rs == null:
		return
	var ids: Array[StringName] = [&"black_bean", &"mint_bundle", &"copper_ore", &"knife"]
	_add(t, rs, &"black_bean", Vector2i(0, 0))
	for lv in [1, 2, 3]:
		_take(rs, "herbs", lv)
		var w: Array[float] = [2.0, 2.0, 3.0, 4.0]
		RoleRun.of(rs).tilt_search(rs, ids, w, true)
		_near(t, w[1] / w[0], 1.0 + GardenerCards.HERBS_PCT[lv] / 100.0, 0.001, "辨草%d：没带的更容易" % lv)
		t.eq([snappedf(w[0] + w[1], 0.001), w[2], w[3]], [4.0, 3.0, 4.0], "作物合计和别的都不变")
	var plain: Array[float] = [2.0, 2.0, 3.0, 4.0]
	RoleRun.of(rs).tilt_search(rs, ids, plain, false)
	t.eq(plain, [2.0, 2.0, 3.0, 4.0] as Array[float], "定向搜不变")

	LevelModule.of(rs).taken.clear()
	var node: MapNode = rs.map.nodes.values()[0]
	var tries := func() -> int:
		var hit := 0
		for i in 400:
			node.content_seed = i
			var session := _session(rs, node)
			var result := {"found": [], "encounter": {}}
			GardenerCards.after_search(session, rs, result, {"status": GardenerForage.NATURAL})
			hit += (result["found"] as Array).size()
			if i == 0:
				t.check((result["found"] as Array).all(func(id: StringName) -> bool: return FoodModule.is_fruit(rs.items.get_def(id))), "多的都是水果")
		return hit
	t.eq(tries.call(), 0, "没拿牌不给")
	for lv in [1, 2, 3]:
		_take(rs, "pluck", lv)
		var n: int = tries.call()
		t.check(absi(n - 4 * GardenerCards.PLUCK_PCT[lv]) <= 32, "顺手采摘%d：400 次给了 %d 次" % [lv, n])
	var again := {"found": [], "encounter": {}}
	for i in 40:
		node.content_seed = i
		GardenerCards.after_search(_session(rs, node), rs, again, {"status": GardenerForage.ALREADY})
	t.eq(again["found"], [], "这个点搜过了：不再给")

	var lv_mod := LevelModule.of(rs)
	lv_mod.taken.clear()
	for lv in [1, 2, 3]:
		rs.gardener.erase("seen")
		_take(rs, "botany", lv)
		var xp := lv_mod.xp
		var session := _session(rs, node)
		for id: StringName in [&"black_bean", &"black_bean", &"mint_bundle", &"copper_ore"]:
			GardenerForage.put(session, id, {"found": []})
		GardenerCards.after_search(session, rs, {"found": [], "encounter": {}}, {"status": GardenerForage.ALREADY})
		_near(t, lv_mod.xp - xp, 2.0 * lv * lv_mod.mult(), 0.001, "百草识%d：两个新品种" % lv)
		xp = lv_mod.xp
		GardenerCards.after_search(session, rs, {"found": [], "encounter": {}}, {"status": GardenerForage.ALREADY})
		t.eq(lv_mod.xp, xp, "见过的不再给")
	_done(rs)


static func _session(rs: RunState, node: MapNode) -> SearchSession:
	return SearchSession.new(node, rs.events.rules.search, rs.items, RandomNumberGenerator.new())
#endregion
