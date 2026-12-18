## MOD-274 可绕行守卫与首领增援关联（[Mod274Config] [Mod274Guard] [Mod274Run]）：真实进阶十二难度表、真实敌人库与物品库，原 DifficultyMap.place_guard；
## 固定种子对照多出生点、多核心、必经路、可绕支路、缺核心、无装备定义、无匹配增援；唯一守卫、各核心指向一致、原边不变；回读已定图不再选人；撤标记不留半组。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


static func _twelve() -> DifficultyDef:
	for d in GameFlow.load_difficulties():
		if (d as DifficultyDef).id == &"ascension_12":
			return d
	return null


static func _pool(id: StringName) -> EnemyPool:
	var p := EnemyPool.new()
	p.id = id
	return p


## types[i] 是点 i 的类型；edges 成对；entries 出生点；elite 给精英和首领放敌人
static func _graph(types: Array, edges: Array, entries: Array, elite_enemy: String = "brute") -> MapGraph:
	var g := MapGraph.new()
	for i in types.size():
		var n := MapNode.new()
		n.id = i
		n.type = types[i]
		n.content_seed = 100 + i
		if n.type == &"elite":
			n.content = {"enemy": elite_enemy, "items": []}
		elif n.type == &"core":
			n.content = {"enemy": "core_guardian", "items": []}
		g.add_node(n)
	var e: Array[int] = []
	for x in entries:
		e.append(int(x))
	g.entry_ids = e
	for pair in edges:
		g.connect_nodes(pair[0], pair[1])
	return g


## 原测试那张：0 出生 → 1 精英（必经）→ 2 首领；1 → 3 精英（支路）→ 4 战斗
static func _fork(elite_enemy: String = "brute") -> MapGraph:
	return _graph([&"junction", &"elite", &"core", &"elite", &"battle"], [[0, 1], [1, 2], [1, 3], [3, 4]], [0], elite_enemy)


static func _row(look: Dictionary, id: int) -> Dictionary:
	for r in look["rows"]:
		if int(r["id"]) == id:
			return r
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-274 · 开关：缺省开，关 / 非布尔只停核对，未知键留着，存读")
	t.eq(Mod274Config.from({}).why(), "", "缺省开")
	t.eq(Mod274Config.from({"guard.place_check": false}).why(), "off", "关")
	t.eq(Mod274Config.from({"guard.place_check": "yes"}).why(), "invalid", "非布尔")
	t.eq(Mod274Config.from({"guard.place_check": true, "z": 3}).unknown, {"z": 3}, "未知键留着")
	t.eq(Mod274Run.restore(Mod274Run.save(Mod274Guard.new(Mod274Config.from({"guard.place_check": false})))).cfg.why(), "off", "存读")
	t.eq(Mod274Run.restore({}).cfg.why(), "", "旧档：开")


static func run_fork(t: TestCase) -> void:
	t.begin("MOD-274 · 必经路与可绕支路：必经那名 not_bypassable（去掉后出生点到不了首领），支路那名是候选；布下 = 副本算的 = 原测试的 3；联动号角、首领增援指向它；边不动")
	var c = NodeScreens._content()
	var d := _twelve()
	var g := _fork()
	var p := Mod274Guard.new()
	var lk := p.look(g, d, _pool(&"standard_ruins"), c.enemies, c.items, 1)
	t.eq([String(_row(lk, 1)["why"]), String(_row(lk, 3)["why"]), lk["picks"], int(lk["pick"])], ["not_bypassable", "", [3], 3], "候选与挑选")
	t.eq([_row(lk, 1)["reach"], _row(lk, 3)["reach"]], [{0: []}, {0: [2]}], "去掉后的可达：必经那名一个首领都到不了，支路那名到得了")
	var edges := JSON.stringify(g.to_dict()["edges"])
	var res := p.place(g, d, _pool(&"standard_ruins"), c.enemies, c.items, 1)
	t.eq([bool(res["ok"]), int(res["guard"]), res["diff"]], [true, 3, []], "布下守卫 3，无差")
	t.eq([String(g.get_node(3).content[DifficultyMap.LINK_KEY]), String(g.get_node(2).content[EnemyKit.REINFORCE_KEY]["buff"]), int(g.get_node(2).content[EnemyKit.REINFORCE_KEY]["guard"])],
		["rally_horn", "guard_horn", 3], "联动号角、增援号角、指向 3")
	t.eq(JSON.stringify(g.to_dict()["edges"]), edges, "边不动")
	t.eq(p.check(g, d, _pool(&"standard_ruins"), c.enemies, c.items), [] as Array[String], "对账无差")
	t.eq(p.book.size(), 1, "登记一张图")


static func run_many(t: TestCase) -> void:
	t.begin("MOD-274 · 多出生点 + 多核心：每个出生点都要到每个首领；一个出生点只能经它走的那名不能当；两个首领都指向同一守卫")
	var c = NodeScreens._content()
	var d := _twelve()
	# 0、5 出生；0 → 1 → 2 首领；5 → 6 精英 → 2；1 → 3 精英 → 7 首领；1 → 7；3 → 8 战斗
	var g := _graph([&"junction", &"junction", &"core", &"elite", &"battle", &"junction", &"elite", &"core", &"battle"],
		[[0, 1], [1, 2], [5, 6], [6, 2], [1, 3], [3, 7], [1, 7], [3, 8], [2, 7]], [0, 5])
	var p := Mod274Guard.new()
	var lk := p.look(g, d, _pool(&"clockwork"), c.enemies, c.items, 7)
	t.eq([String(_row(lk, 6)["why"]), String(_row(lk, 3)["why"])], ["not_bypassable", ""], "出生点 5 只能经 6：不能当；3 可以")
	t.eq(_row(lk, 6)["reach"], {0: [2, 7], 5: []}, "去掉 6：出生点 0 两个都到，出生点 5 一个都到不了")
	var res := p.place(g, d, _pool(&"clockwork"), c.enemies, c.items, 7)
	t.eq([int(res["guard"]), int(g.get_node(2).content[EnemyKit.REINFORCE_KEY]["guard"]), int(g.get_node(7).content[EnemyKit.REINFORCE_KEY]["guard"])], [3, 3, 3], "两个首领都指向 3")
	t.eq(String(g.get_node(3).content[DifficultyMap.LINK_KEY]), "spare_mainspring", "机关池：备用发条")
	var two := _graph([&"junction", &"elite", &"core", &"elite", &"junction", &"battle"], [[0, 2], [0, 1], [1, 5], [0, 3], [3, 4], [4, 5]], [0])
	var picks := {}
	for s in range(1, 13):
		var gg := MapGraph.from_dict(two.to_dict())
		picks[Mod274Guard.new().place(gg, d, _pool(&"standard_ruins"), c.enemies, c.items, s)["guard"]] = true
	t.eq(picks.keys().size(), 2, "两名都绕得开：种子不同挑的不同（%s）" % str(picks.keys()))


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-274 · 不设的原因：没难度表 / 缺核心 / 没出生点 / 没敌人 / 出生点上的精英 / 无匹配联动 / 无匹配增援 / 联动没有道具定义 —— 都不留标记")
	var c = NodeScreens._content()
	var d := _twelve()
	var ruins := _pool(&"standard_ruins")
	var p := Mod274Guard.new()
	t.eq(p.look(_fork(), null, ruins, c.enemies, c.items, 1)["why"], "no_def", "没难度表")
	var nocore := _fork()
	nocore.get_node(2).type = &"battle"
	t.eq(p.look(nocore, d, ruins, c.enemies, c.items, 1)["why"], "no_cores", "缺核心")
	var noentry := _fork()
	noentry.entry_ids = [] as Array[int]
	t.eq(p.look(noentry, d, ruins, c.enemies, c.items, 1)["why"], "no_entries", "没出生点")
	var empty := _fork()
	empty.get_node(3).content = {}
	t.eq(String(_row(p.look(empty, d, ruins, c.enemies, c.items, 1), 3)["why"]), "no_enemy", "支路精英没敌人")
	var onentry := _fork()
	onentry.entry_ids = [0, 3] as Array[int]
	t.eq(String(_row(p.look(onentry, d, ruins, c.enemies, c.items, 1), 3)["why"]), "entry", "出生点上的精英")
	t.eq(String(_row(p.look(_fork(), d, _pool(&"no_such_pool"), c.enemies, c.items, 1), 3)["why"]), "no_link", "池子不在表里：没联动")
	var cut := d.duplicate(true) as DifficultyDef
	var gc: Dictionary = cut.guard_core.duplicate(true)
	(gc["reinforce"] as Dictionary).erase("rally_horn")
	cut.guard_core = gc
	t.eq(String(_row(p.look(_fork(), cut, ruins, c.enemies, c.items, 1), 3)["why"]), "no_reinforce", "增援表没这件：无匹配增援")
	t.eq(String(_row(p.look(_fork(), d, ruins, c.enemies, ItemDatabase.new(), 1), 3)["why"]), "no_item_def", "物品库没这件：无装备定义")
	var wolf := _fork("flame_wolf")
	var cut2 := d.duplicate(true) as DifficultyDef
	var gc2: Dictionary = cut2.guard_core.duplicate(true)
	((gc2["reinforce"] as Dictionary)["beast_king_pact"] as Dictionary).erase("fire")
	cut2.guard_core = gc2
	t.eq(String(_row(p.look(wolf, cut2, ruins, c.enemies, c.items, 1), 3)["why"]), "no_reinforce", "焰狼：契约表没火 → 无匹配增援")
	var marks := 0
	for g in [nocore, noentry, empty, onentry]:
		var r := Mod274Guard.new().place(g, d, ruins, c.enemies, c.items, 1)
		marks += Mod274Guard.strip(g)
		t.eq([bool(r["ok"]), int(r["guard"])], [true, -1], "不设：%s" % String(r["why"]))
	t.eq(marks, 0, "都没留标记")


static func run_kept(t: TestCase) -> void:
	t.begin("MOD-274 · 回读已定图不再选人：再放一次 kept、守卫不换；打赢守卫撤了增援也不重选；换种子也不重选")
	var c = NodeScreens._content()
	var d := _twelve()
	var g := _fork()
	var p := Mod274Guard.new()
	p.place(g, d, _pool(&"standard_ruins"), c.enemies, c.items, 1)
	var before := JSON.stringify(g.to_dict())
	var again := p.place(g, d, _pool(&"standard_ruins"), c.enemies, c.items, 99)
	t.eq([String(again["why"]), int(again["guard"]), JSON.stringify(g.to_dict())], ["kept", 3, before], "kept，图一字不动")
	DifficultyMap.guard_down(g, 3)
	t.eq(p.place(g, d, _pool(&"standard_ruins"), c.enemies, c.items, 5)["why"], "kept", "守卫倒了：不重选")
	var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	t.eq([Mod274Guard.read(back)["guard"], Mod274Guard.new().place(back, d, _pool(&"standard_ruins"), c.enemies, c.items, 2)["why"]], [3, "kept"], "存读后：读回守卫 3、不重选")


static func run_half(t: TestCase) -> void:
	t.begin("MOD-274 · 半组标记：只剩增援 / 守卫重复 / 首领指向别处都报出来；strip 整组撤掉后图回到布点前（只差这三个键）")
	var c = NodeScreens._content()
	var d := _twelve()
	var g := _fork()
	var clean := JSON.stringify(g.to_dict())
	var p := Mod274Guard.new()
	p.place(g, d, _pool(&"standard_ruins"), c.enemies, c.items, 1)
	var half := MapGraph.from_dict(g.to_dict())
	half.get_node(3).content.erase(DifficultyMap.GUARD_KEY)
	t.eq(p.check(half, d, _pool(&"standard_ruins"), c.enemies, c.items), ["half:reinforce_without_guard"] as Array[String], "只剩增援：半组")
	var dup := MapGraph.from_dict(g.to_dict())
	dup.get_node(1).content[DifficultyMap.GUARD_KEY] = true
	t.check(p.check(dup, d, _pool(&"standard_ruins"), c.enemies, c.items).has("guards:2"), "两名守卫：报")
	var off := MapGraph.from_dict(g.to_dict())
	(off.get_node(2).content[EnemyKit.REINFORCE_KEY] as Dictionary)["guard"] = 1
	t.check(p.check(off, d, _pool(&"standard_ruins"), c.enemies, c.items).has("2:core_points_elsewhere"), "首领指向别处：报")
	t.eq(Mod274Guard.strip(g), 2, "撤了守卫和首领两个点")
	t.eq(JSON.stringify(g.to_dict()), clean, "图回到布点前")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-274 · 真实一局（自由模式 + 进阶十二）：开局原 place_guard 挑的 = 本服务在抹掉标记的副本上挑的；对账无差；边与别的点一字不动")
	var c = NodeScreens._content()
	var d := _twelve()
	var seen := 0
	for s in range(1, 30):
		var run := RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d)
		var have := Mod274Guard.read(run.map)
		if int(have["guard"]) < 0:
			continue
		seen += 1
		var p := Mod274Guard.new()
		t.eq(p.check(run.map, d, run.pool, c.enemies, c.items), [] as Array[String], "种子 %d：开局的对账无差" % s)
		var copy := MapGraph.from_dict(run.map.to_dict())
		Mod274Guard.strip(copy)
		var lk := p.look(copy, d, run.pool, c.enemies, c.items, s)
		var res := p.place(copy, d, run.pool, c.enemies, c.items, s)
		t.eq([int(lk["pick"]), int(res["guard"]), res["diff"]], [int(have["guard"]), int(have["guard"]), []], "种子 %d：副本挑的 = 开局的 %d（候选 %s）" % [s, int(have["guard"]), str(lk["picks"])])
		t.eq(JSON.stringify(copy.to_dict()), JSON.stringify(run.map.to_dict()), "种子 %d：重布后整张图与开局一样" % s)
		if seen >= 3:
			break
	t.check(seen > 0, "找到挑出守卫的局（%d）" % seen)


static func run_off(t: TestCase) -> void:
	t.begin("MOD-274 · 关 / 非布尔：照原 place_guard 直走（不登记、不查 kept）—— 空图结果与开着一样；已定图上再调会再写一遍（原样，不在本卡管）")
	var c = NodeScreens._content()
	var d := _twelve()
	for raw in [{"guard.place_check": false}, {"guard.place_check": 0}]:
		var g := _fork()
		var p := Mod274Guard.new(Mod274Config.from(raw))
		var res := p.place(g, d, _pool(&"standard_ruins"), c.enemies, c.items, 1)
		t.eq([int(res["guard"]), String(res["why"]).begins_with("plain:"), p.book.size()], [3, true, 0], "%s：守卫 3、直走、不登记" % str(raw))
