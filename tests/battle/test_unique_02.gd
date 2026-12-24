## UNIQUE-02：空白铭牌、迟到扣、反面镜、借命灯 —— 每件只打破一条规则；同名第二件不起作用；只从指定地图的精英和首领身上掉
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const Balance := preload("res://tests/run/test_gear_01_balance.gd")
const Cat := preload("res://core/run/roles/collector_catalog.gd")
const Grid := preload("res://core/run/star_grid.gd")
const Match := preload("res://core/inventory/star_match.gd")
const Items := preload("res://core/inventory/star_items.gd")
const HOME := {&"clockwork_hourglass": &"blank_tag", &"thunder_ridge": &"late_clasp", &"sunken_mine": &"turned_mirror", &"frozen_ford": &"borrowed_flame"}
const S := StatMath.ONE


## [[id, 位置, 转几下], ...] → 体质给定的一方
static func _kit(db: ItemDatabase, rows: Array, hp: float = 200.0, stamina: float = 100.0, regen: float = 8.0) -> CombatantSpec:
	var board := U1._board()
	for r: Array in rows:
		if U1._put(board, db, r[0], r[1], r[2] if r.size() > 2 else 0) == null:
			push_error("摆不下 %s" % r[0])
	return U1._spec(board, hp, stamina, regen)


## side 这一方各件出手的时刻（秒）
static func _fires(r: BattleResult, side: int = 0) -> Array:
	var out := []
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == side:
			out.append(roundi(StatMath.to_float(e.time) * 100.0) / 100.0)
	return out


static func _stacks(r: BattleResult, side: int, buff: String) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and e.side == side and String(e.payload.get("buff", "")) == buff)


#region 数据
static func run_catalog(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 四件都在：紫装、形状、重量、说明留空；不进搜索、商店和敌人的随机配装；各归一张地图")
	var db := U1._db()
	var want := {&"blank_tag": [1, 1], &"late_clasp": [2, 1], &"turned_mirror": [4, 4], &"borrowed_flame": [2, 3]}
	var cands := SearchSession.candidates(SearchRules.new(), db)
	var used := ""
	for dir: String in ["res://data/enemies", "res://data/loadouts", "res://data/market_stalls", "res://data/enemy_pools", "res://data/reward_pools", "res://data/smith_recipes"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tres"):
				used += FileAccess.get_file_as_string(dir.path_join(f))
	for id: StringName in want:
		var d := db.get_def(id)
		t.check(d != null, "%s 在" % id)
		if d == null:
			continue
		t.eq([d.cell_count(), d.weight, d.rarity, d.description], want[id] + [3, ""], "%s 格数、重量、紫、说明空" % id)
		t.check(d.is_no_random_source() and not cands.has(id), "%s 搜不出来" % id)
		t.check(not used.contains(String(id)), "%s 没写进敌人、套装、摊位、奖励池、铁匠配方" % id)
	for chapter: StringName in HOME:
		var c := load("res://data/chapters/%s.tres" % chapter) as ChapterDef
		t.eq(c.map_drops.get(String(HOME[chapter])), {"elite": 0.08, "core": 0.3}, "%s 掉 %s：精英 8%%、首领 30%%" % [chapter, HOME[chapter]])


static func run_codec(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 战斗输入写出再读回，三件的效果还在；同名第二件不多给")
	var db := U1._db()
	var rows := [[&"greatsword", Vector2i(0, 0)], [&"late_clasp", Vector2i(0, 0)], [&"turned_mirror", Vector2i(5, 0)], [&"borrowed_flame", Vector2i(7, 0)]]
	var spec := _kit(db, rows)
	t.eq(spec.breakers.keys(), ["clasped", "turn_at", "borrow"], "三件都读进去了")
	var rules: Array[AbilityRule] = []
	t.eq(BattleInputCodec.decode(BattleInputCodec.encode(spec, rules, {}), rules).breakers, spec.breakers, "写出再读回一样")
	var two := _kit(db, rows + [[&"greatsword", Vector2i(3, 0)], [&"late_clasp", Vector2i(3, 0)], [&"turned_mirror", Vector2i(5, 2)], [&"borrowed_flame", Vector2i(7, 3)]])
	t.eq((two.breakers["clasped"] as Dictionary).size(), 1, "两枚扣：只有一枚起作用")
#endregion


#region 空白铭牌
static func run_blank_adjacency(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 空白铭牌：雷木杖数金属时算一件；第二枚按自己的材质算；数标签的条件不认；界面和战斗说同一句")
	var db := U1._db()
	var dmg := func(rows: Array) -> float:
		var board := U1._board()
		var staff := U1._put(board, db, &"struck_staff", Vector2i(2, 0))
		for r: Array in rows:
			U1._put(board, db, r[0], r[1])
		return U1._dmg(U1._spec(board), staff)
	var bare: float = dmg.call([])
	t.eq(dmg.call([[&"blank_tag", Vector2i(1, 0)]]), bare + 2.0, "贴着铭牌：+2")
	t.eq(dmg.call([[&"blank_tag", Vector2i(1, 0)], [&"blank_tag", Vector2i(1, 1)]]), bare + 2.0, "两枚也只算一件")
	t.eq(dmg.call([[&"blank_tag", Vector2i(1, 0)], [&"copper_ore", Vector2i(3, 0)]]), bare + 4.0, "真金属照样另算")
	t.eq(dmg.call([[&"blank_tag", Vector2i(0, 0)]]), bare, "没贴着：没有")
	var grid := U1._board()
	var tag := U1._put(grid, db, &"blank_tag", Vector2i(1, 0))
	t.check(RuleBreakers.stands_in(grid, tag, [&"metal"] as Array[StringName]), "数金属：认")
	for f: StringName in [&"weapon", &"shield", &"food", &"material"]:
		t.check(not RuleBreakers.stands_in(grid, tag, [f] as Array[StringName]) and not tag.def.has_tag(f), "数「%s」：不认" % f)


static func run_blank_catalog(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 空白铭牌：展柜组合里每条顶一件；差两件的照样不亮；凑够了就拿它强化一次，不超过两次")
	var one := {&"any": 1}
	var with := func(have: Dictionary) -> Dictionary: return have.merged(one)
	t.eq(Cat.lit(with.call({&"metal": 2, &"wood": 1}), 1).keys(), ["crossbow", "wall"], "金金木：连弩台、铁壁各差一件，都拿它补上")
	t.eq(Cat.lit(with.call({&"metal": 1, &"wood": 1}), 1).keys(), [], "连弩台差两件：不亮")
	t.eq(Cat.lit(with.call({&"metal": 2, &"wood": 1}), 0)["crossbow"], {&"metal": 0, &"wood": 0}, "拿去凑数了，就不强化")
	t.eq(Cat.lit(with.call({&"metal": 2, &"wood": 2}), 0)["crossbow"], {&"metal": 1, &"wood": 0}, "本来就够：强化一次")
	t.eq(Cat.lit(with.call({&"metal": 4, &"wood": 2}), 0)["crossbow"], {&"metal": 2, &"wood": 1}, "金属强化满了，算到木上")
	t.eq(Cat.lit(with.call({&"metal": 4, &"wood": 4}), 0)["crossbow"], {&"metal": 2, &"wood": 2}, "都满了就不再加")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var board := GridInventory.new(Vector2i(8, 6), 1, true)
	var case_def: ItemDef = null
	for id: StringName in c.items.all_ids():
		if c.items.get_def(id).bag_exhibit:
			case_def = c.items.get_def(id)
	t.check(board.place(ItemInstance.create(case_def), Vector2i.ZERO), "铺展柜")
	for x in 2:
		t.check(board.place(ItemInstance.create(c.items.get_def(&"blank_tag")), Vector2i(x, 0)), "放铭牌")
	t.eq(Cat.counts(board), {&"any": 1, &"clay": 1}, "柜里两枚：第一枚算任何一种，第二枚按陶算")


static func run_blank_star(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 空白铭牌：星轨上顶哪个字母都行；一块板只认一枚；没有它时结果和原来一样")
	var recipes := []
	for p: String in ["AA", "ABA", "BB"]:
		recipes.append({"id": p, "pattern": p, "boost": p, "learned": true, "enabled": true, "available": true})
	var hit := func(text: String) -> Dictionary: return Match.resolve([{"text": text, "uids": range(1, text.length() + 1)}], recipes)[0]
	t.eq(hit.call("A?").get("id"), "AA", "A？：石座")
	t.eq(hit.call("A?A").get("id"), "ABA", "A？A：取更长的负重前行")
	t.eq(hit.call("AA?"), {"id": "AA", "start": 0, "uids": [1, 2], "extra": {"A": 1}}, "已经够了：多出来的算强化")
	t.eq(hit.call("AAA"), {"id": "AA", "start": 0, "uids": [1, 2], "extra": {"A": 1}}, "没有它：照旧")
	var db := U1._db()
	var grid := GridInventory.new(Vector2i(8, 6), 1, true)
	var d := ItemDef.new()
	d.id = &"test_star_pack"
	d.is_bag = true
	d.shape = ItemShape.new()
	var cells: Array[Vector2i] = []
	for i in 8:
		cells.append(Vector2i(i % 4, floori(i / 4.0)))
	d.shape.cells = cells
	var bag := ItemInstance.create(d)
	t.check(grid.place(bag, Vector2i.ONE), "经尺")
	U1._put(grid, db, &"whetstone", Vector2i(1, 1))
	U1._put(grid, db, &"blank_tag", Vector2i(2, 1))
	U1._put(grid, db, &"blank_tag", Vector2i(3, 1))
	t.eq(Grid.read(grid, bag.uid, "ruler", Items.ELEMENTS, {})[0]["text"], "A?", "棋盘上读出来：磨刀石、铭牌，第二枚不算")
#endregion


#region 迟到扣
static func run_clasp(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 迟到扣：攒的次数和原间隔对得上，隔 0.2 秒一下，打完接回原来的节拍；没贴着的不管")
	var db := U1._db()
	for row: Array in [
		[&"greatsword", [4.0, 4.2, 6.0, 8.0], [2.0, 4.0, 6.0, 8.0], Vector2i(0, 0), 0],     # 2 秒：攒 2 下，第 4 秒那一下也算
		[&"warhammer", [4.0, 5.0, 7.5], [2.5, 5.0, 7.5], Vector2i(1, 0), 0],     # 2.5 秒：攒 1 下，下一次还是第 5 秒
		[&"bengshan_lesser", [6.0], [6.0], Vector2i(1, 0), 1],     # 6 秒：没有攒下的，照原样
	]:
		var free := _kit(db, [[row[0], row[3], row[4]], [&"late_clasp", Vector2i(7, 4)]])
		var held := _kit(db, [[row[0], row[3], row[4]], [&"late_clasp", Vector2i(0, 0)]])
		t.eq(_fires(U1._fight(free, U1._dummy(), 8.1)), row[2], "%s 没贴着" % row[0])
		t.eq(_fires(U1._fight(held, U1._dummy(), 8.1)), row[1], "%s 贴着" % row[0])
	var knife := U1._fight(_kit(db, [[&"knife", Vector2i(1, 0)], [&"late_clasp", Vector2i(0, 0)]]), U1._dummy(), 6.1)
	t.eq(_fires(knife), [4.0, 4.2, 4.4, 4.6, 4.8, 5.0, 5.2, 5.8], "匕首 0.6 秒：攒 6 下，打完马上接回节拍")
	t.eq(U1._effect(knife, "late_clasp").filter(func(e: BattleEvent) -> bool: return e.payload["phase"] == "burst").map(func(e: BattleEvent) -> int: return e.payload["count"]), [6], "报的次数也是 6")


static func run_clasp_power(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 迟到扣：攒了几下，那几下每下就加几个 20%；之后恢复；耐力不够就停，剩下的作废")
	var db := U1._db()
	var rows := [[&"greatsword", Vector2i(0, 0)], [&"late_clasp", Vector2i(0, 0)]]
	var hits := U1._fight(_kit(db, rows), U1._dummy(), 8.1).log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and not e.get_bool(&"crit"))
	var dealt: Array = hits.map(func(e: BattleEvent) -> int: return roundi(StatMath.to_float(e.get_int(&"amount")) * 10.0))
	t.eq([dealt[0], dealt[1], dealt[-1]], [406, 406, 290], "29 → 40.6，打完恢复 29（暴击的不看）")
	var poor := U1._fight(_kit(db, [[&"knife", Vector2i(1, 0)], [&"late_clasp", Vector2i(0, 0)]], 200.0, 10.0, 0.0), U1._dummy(), 20.0)
	t.eq(_fires(poor), [4.0, 4.2], "10 点耐力、每下 4 点：打两下就停")
	var lost := U1._effect(poor, "late_clasp").filter(func(e: BattleEvent) -> bool: return e.payload["phase"] == "lost")
	t.eq(lost.map(func(e: BattleEvent) -> int: return e.payload["count"]), [4], "剩 4 下作废")
	var texts := BattleNarrator.lines(poor, ["我", "敌"], [{int(lost[0].payload["uid"]): "匕首"}, {}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	t.check(texts.any(func(s: String) -> bool: return s.contains("迟到扣") and s.contains("匕首") and s.contains("6 下")), "战记写明攒了几下")
	t.check(texts.any(func(s: String) -> bool: return s.contains("剩下 4 下作废")), "战记写明作废几下")
	# 两件武器各攒各的
	var both := _kit(db, [[&"greatsword", Vector2i(0, 0)], [&"late_clasp", Vector2i(2, 0)], [&"knife", Vector2i(3, 0)]])
	var counts := {}
	for e in U1._effect(U1._fight(both, U1._dummy(), 5.0), "late_clasp"):
		if e.payload["phase"] == "burst":
			counts[e.payload["count"]] = true
	t.eq(counts.keys().size(), 2, "双手剑 2 下、匕首 6 下，各记各的：%s" % str(counts.keys()))
#endregion


#region 反面镜
static func run_turn(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 反面镜：开战就绪，每 4 秒一次，整份给对手；自己给自己的不转；两面镜子不来回弹；免疫也算用掉")
	var db := U1._db()
	var foe := _kit(db, [[&"bonefang_dagger", Vector2i(0, 0)]], 100000.0, 10000.0)
	var r := U1._fight(_kit(db, [[&"turned_mirror", Vector2i(0, 0)]], 100000.0), foe, 8.9)
	t.eq(U1._effect(r, "turned_mirror").map(func(e: BattleEvent) -> float: return roundi(StatMath.to_float(e.time) * 100.0) / 100.0), [0.6, 4.8], "第一次出手就转，4 秒后的下一次再转（骨牙匕首 0.6 秒一下）")
	t.eq(_stacks(r, 1, "bleed").size(), 2, "转走的两次都落在对手身上")
	t.eq(_stacks(r, 0, "bleed").size() + 2, _fires(r, 1).size(), "其余的照常挨")
	var duel := _kit(db, [[&"bonefang_dagger", Vector2i(0, 0)], [&"turned_mirror", Vector2i(2, 0)]], 100000.0, 10000.0)
	var bounce := U1._fight(_kit(db, [[&"turned_mirror", Vector2i(0, 0)]], 100000.0), duel, 3.0)
	t.eq(U1._effect(bounce, "turned_mirror").map(func(e: BattleEvent) -> int: return e.side), [0], "对面也有镜子：只转一次，不弹回来")
	t.eq(_stacks(bounce, 1, "bleed").size(), 1, "落在对手身上")
	var immune := _kit(db, [[&"bonefang_dagger", Vector2i(0, 0)]], 100000.0, 10000.0)
	immune.immune_buffs = [&"bleed"] as Array[StringName]
	var none := U1._fight(_kit(db, [[&"turned_mirror", Vector2i(0, 0)]], 100000.0), immune, 1.1)
	t.eq([U1._effect(none, "turned_mirror").size(), _stacks(none, 0, "bleed").size(), _stacks(none, 1, "bleed").size()], [1, 0, 0], "对手免疫：用掉了，谁都没得到")
	# 轴层数的减益也管：大棒的【减速】
	var slow := U1._fight(_kit(db, [[&"turned_mirror", Vector2i(0, 0)]], 100000.0), _kit(db, [[&"great_club", Vector2i(0, 0)]], 100000.0, 10000.0), 3.0)
	var axes := slow.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.AXIS_SHIFTED and e.payload["axis"] == "attack_speed")
	t.check(not axes.is_empty() and (axes[0] as BattleEvent).side == 1, "减速落在对手身上")
	t.check(RuleBreakers.harms(&"damage_taken", 1) and not RuleBreakers.harms(&"damage_taken", -1) and RuleBreakers.harms(&"damage_dealt", -1) and not RuleBreakers.harms(&"regen_hp", 1), "哪个方向算坏")


static func run_turn_self(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 反面镜：自己给自己的减益不转")
	var db := U1._db()
	var spec := _kit(db, [[&"turned_mirror", Vector2i(0, 0)]])
	var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(U1._dummy(), 1), RandomNumberGenerator.new())
	var bleed := load("res://data/buffs/bleed.tres") as BuffDef
	var me := ctx.sides[0] as CombatantRuntime
	ApplyStatus.give(RuleContext.create(ctx, me, RuleRuntime.create(null, 0, null, 0)), me, bleed, 2)
	t.eq([me.stacks_of(&"bleed"), (ctx.sides[1] as CombatantRuntime).stacks_of(&"bleed")], [2, 0], "留在自己身上，镜子没用掉")
	ApplyStatus.give(RuleContext.create(ctx, ctx.sides[1], RuleRuntime.create(null, 0, null, 1)), me, bleed, 3)
	t.eq([me.stacks_of(&"bleed"), (ctx.sides[1] as CombatantRuntime).stacks_of(&"bleed")], [2, 3], "对手给的三层整份过去")
#endregion


#region 借命灯
static func run_flame(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 借命灯：归零后再打 5 秒，生命停在零；赢了留 1 点；到时间照输；每场一次；没归零就没用掉")
	var db := U1._db()
	var killer := func(hp: float) -> CombatantSpec: return _kit(db, [[&"greatsword", Vector2i(0, 0)]], hp, 10000.0)
	var kit := [[&"greatsword", Vector2i(0, 0)], [&"borrowed_flame", Vector2i(7, 0)], [&"bandage", Vector2i(3, 0)]]
	var won := U1._fight(_kit(db, kit, 20.0), killer.call(80.0), 60.0)
	t.eq([won.winner, won.borrowed, won.final["sides"][0]["resources"]["hp"][0]], [0, true, 1], "第 2 秒归零，第 6 秒打赢：算赢，留 1 点")
	var phases := U1._effect(won, "borrowed_flame").map(func(e: BattleEvent) -> String: return e.payload["phase"])
	t.eq(phases, ["lit", "won"], "点着、打赢各记一条")
	var between := won.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and e.payload["key"] == "hp" and e.time > 2 * S and e.time < won.duration)
	t.eq(between.size(), 0, "那几秒生命没有动过（绷带也回不了）")
	var texts := BattleNarrator.lines(won, ["我", "敌"], [{}, {}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	t.check(texts.any(func(s: String) -> bool: return s.contains("5 秒")) and texts.any(func(s: String) -> bool: return s.contains("体力 −1")), "战记写明还有几秒、扣一点体力")
	var late := U1._fight(_kit(db, kit, 20.0), killer.call(100000.0), 60.0)
	t.eq([late.winner, late.borrowed, late.duration], [1, false, 7 * S], "第 2 秒归零，第 7 秒还没赢：输，不算靠它赢的")
	t.eq(U1._effect(late, "borrowed_flame").size(), 1, "每场一次")
	var easy := U1._fight(_kit(db, kit, 500.0), killer.call(80.0), 60.0)
	t.eq([easy.winner, easy.borrowed, U1._effect(easy, "borrowed_flame").size()], [0, false, 0], "没归零：没用掉")
	var rage := _kit(db, kit, 20.0)
	rage.undying_sec = 3.0
	t.eq(U1._fight(rage, killer.call(100000.0), 60.0).duration, 10 * S, "有【不死】时先用【不死】：2 + 3 + 5 秒")


static func run_flame_cost(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 借命灯：一局里靠它打赢扣 1 点体力；剩 1 点时用完就归零战败；没用到、打输了都不多扣")
	var db := U1._db()
	var kit := [[&"greatsword", Vector2i(0, 0)], [&"greatsword", Vector2i(2, 0)], [&"greatsword", Vector2i(4, 0)], [&"borrowed_flame", Vector2i(7, 0)]]
	var c := TestSupport.load_content()
	for row: Array in [[1.0, true, 5, 4, false], [1.0, true, 1, 0, true], [5000.0, false, 5, 5, false]]:
		var run := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, [] as Array[StringName])
		var node: MapNode = null
		for id in run.map.node_ids():
			if node == null and run.map.get_node(id).type == &"battle" and not run.map.get_node(id).content.is_empty():
				node = run.map.get_node(id)
		run.events.hooks.register(&"battle_player_spec", func() -> CombatantSpec: return _kit(db, kit, row[0], 1000.0))
		run.vitality.change(int(row[2]) - run.vitality.current)
		var got: Array[BattleResult] = []
		run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _w: bool) -> void: got.append(r))
		var foe := {"enemy": "raider", "strength": 0, "board": [4, 3], "items": [{"id": "knife", "at": [0, 0], "rot": 0}]}
		var won := run.events._fight(node, &"battle", foe)
		t.eq([won, got[0].borrowed, run.vitality.current, run.events.over], [true, row[1], row[3], row[4]], "生命 %d、体力 %d：赢、靠灯、剩几点体力、是否战败" % [int(row[0]), row[2]])
		run.dispose()
#endregion


#region 说明与强弱
static func run_tips(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 悬浮窗：四件各一行规则，中英都有；迟到扣写明管着谁；第二件写明不起作用；战斗里的字都有")
	var db := U1._db()
	var board := GridInventory.new(Vector2i(8, 6), 1, true)
	for at: Vector2i in [Vector2i(0, 0), Vector2i(3, 0)]:
		t.check(board.place(ItemInstance.create(db.get_def(&"cargo_rack")), at, 0), "铺包")
	var clasp := U1._put(board, db, &"late_clasp", Vector2i(0, 0), 1)
	var knife := U1._put(board, db, &"knife", Vector2i(0, 1), 1)
	var spare := U1._put(board, db, &"late_clasp", Vector2i(3, 0), 1)
	t.check(RuleBreakers.tip_lines(clasp, board)[1].contains(Names.of_item(knife)), "写明管着匕首")
	t.check(RuleBreakers.tip_lines(spare, board)[1].contains("已有一件"), "第二件写明不起作用")
	var was := UiText.lang
	for lang: String in ["zh", "en"]:
		UiText.lang = lang
		for id: StringName in HOME.values():
			var lines := RuleBreakers.tip_lines(ItemInstance.create(db.get_def(id)), null)
			t.check(lines.size() == 1 and not lines[0].contains("tip.") and not lines[0].contains("%%"), "%s %s：%s" % [lang, id, lines])
		for p: Dictionary in [{"effect": "late_clasp", "phase": "burst", "count": 3}, {"effect": "late_clasp", "phase": "lost", "count": 3}, {"effect": "turned_mirror"}, {"effect": "borrowed_flame", "phase": "lit"}]:
			var word := RuleBreakers.popup(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, 0, 0, p))
			t.check(word != "" and not word.contains("pop."), "%s 飘字：%s" % [lang, word])
	UiText.lang = was


static func run_compare(t: TestCase) -> void:
	t.begin("UNIQUE-02 · 短剑配圆盾打十种普通敌人各 6 场：贴上迟到扣、带反面镜、带借命灯都比不带多赢；没贴着的迟到扣一场不多")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var base := [["shortsword", Vector2i(1, 0)], ["round_shield", Vector2i(4, 0)]]
	var bare := Balance.wins(c, base, 6)
	var got := {}
	for row: Array in [["late_clasp", Vector2i(0, 0)], ["turned_mirror", Vector2i(6, 3)], ["borrowed_flame", Vector2i(7, 3)]]:
		got[row[0]] = Balance.wins(c, base + [row], 6)
		t.check(got[row[0]] > bare, "%s：%d 胜，不带 %d 胜" % [row[0], got[row[0]], bare])
	t.eq(Balance.wins(c, base + [["late_clasp", Vector2i(7, 3)]], 6), bare, "没贴着的迟到扣：和不带一样")
#endregion
