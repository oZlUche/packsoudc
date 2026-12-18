## MOD-297 遭遇强度与实际候选敌人（[Mod297Config] [Mod297Pick] [Mod297Run]）：真实章节池（free_mode 开局种子 4 / 11 / 14 的 standard_ruins）与临时小池（真实敌人定义），
## 原 StrengthRule.wanted、EnemyPlacer.wanted_strength / candidates / pick；步数、搜索次数进档前后与封顶，同点预置与临时遭遇，规模偏移，同距离两档，
## 缺敌人、权重为零、不合类型、空池；核原顺序、实抽对象与下一随机值，查询不改节点。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _start(prefix: String, s: int = 4) -> RunState:
	var c = NodeScreens._content()
	var f := Support.flow(c, prefix)
	return f.begin(c.chapter, NodeScreens._kit(c), s)


static func _rng(s: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = s
	return g


static func _node(type: StringName = &"battle", danger: int = 0) -> MapNode:
	var n := MapNode.new()
	n.id = 1
	n.type = type
	n.danger = danger
	n.content_seed = 4242
	return n


## 真实池里的敌人按本色档位分组：档 → [id…]
static func _by_strength(run: RunState) -> Dictionary:
	var out := {}
	for e in run.events.pool.entries:
		var d := run.events.enemies.enemy(e.enemy)
		if d == null:
			continue
		if not out.has(d.strength):
			out[d.strength] = []
		if not (out[d.strength] as Array).has(e.enemy):
			(out[d.strength] as Array).append(e.enemy)
	return out


## 临时小池：rows = [[敌人 id, 权重, {node_types…}]]，档位表 0..4，tol 容差
static func _pool(rows: Array, tol: int = 1, scale: Dictionary = {}) -> EnemyPool:
	var p := EnemyPool.new()
	p.id = &"t297"
	for s in 5:
		var t := StrengthTier.new()
		t.strength = s
		p.tiers.append(t)
	var r := StrengthRule.new()
	r.by_depth = Vector2i(0, 2)
	r.tolerance = tol
	r.by_scale = scale
	p.strength_rule = r
	for row in rows:
		var e := EnemyPoolEntry.new()
		e.enemy = StringName(String(row[0]))
		e.weight = float(row[1])
		if row.size() > 2:
			e.node_types.assign(row[2])
		p.entries.append(e)
	return p


static func run_config(t: TestCase) -> void:
	t.begin("MOD-297 · 开关：缺省开，关 / 非布尔只停明细（给原想要档位与原实抽），存读；没池 / 没节点")
	t.eq(Mod297Config.from({}).why(), "", "缺省开")
	t.eq(Mod297Config.from({"enemy.pick_detail": false}).why(), "off", "关")
	t.eq(Mod297Config.from({"enemy.pick_detail": "x"}).why(), "invalid", "非布尔")
	t.eq(Mod297Run.restore(Mod297Run.save(Mod297Config.from({"enemy.pick_detail": false}))).why(), "off", "存读")
	var run := _start("297c")
	var ev := run.events
	var n := _node()
	var off := Mod297Pick.explain(ev.pool, ev.enemies, n, 0.5, 0, &"", _rng(3), {}, Mod297Config.from({"enemy.pick_detail": false}))
	var orig := EnemyPlacer.pick(ev.pool, ev.enemies, n, EnemyPlacer.wanted_strength(ev.pool, n, 0.5, 0, &""), _rng(3))
	t.eq([String(off["why"]), String(off["orig_pick"])], ["plain:off", String(orig.enemy)], "关：原实抽")
	t.eq(Mod297Pick.explain(null, ev.enemies, n, 0.0, 0, &"", _rng(1))["why"], "no_pool", "没池")
	t.eq(Mod297Pick.explain(ev.pool, ev.enemies, null, 0.0, 0, &"", _rng(1))["why"], "no_node", "没节点")


static func run_fixed(t: TestCase) -> void:
	t.begin("MOD-297 · 生成时固定的敌人：种子 4 / 11 / 14 全部战斗点按生成口径（content_seed、无探索度）复演 —— 档位、候选、实抽与原一致，下一随机值同；与节点里预置的敌人逐点对照；查询不改节点")
	var ok := 0
	var all := 0
	var same := 0
	var touched := 0
	for s in [4, 11, 14]:
		var run := _start("297f%d" % s, s)
		if run == null:
			continue
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			if not run.events.pool.combat_types.has(node.type) or not EnemyKit.has_enemy(node.content):
				continue
			all += 1
			var v := Mod297Pick.node_view(run.events, id)
			if bool(v["fixed"]["ok"]):
				ok += 1
			if bool(v["preset_same"]):
				same += 1
			if not bool(v["ok"]):
				touched += 1
	t.check(all > 20, "战斗点 %d 个" % all)
	t.eq([ok, touched], [all, 0], "全部与原一致、节点不动")
	t.eq(same, all, "预置敌人与按生成口径复演逐点相同（%d 个）" % all)


static func run_explore(t: TestCase) -> void:
	t.begin("MOD-297 · 探索途中才造的敌人（真实池：每 12 步 +1 封顶 2、每 4 次搜索 +1 封顶 1）：步数 11 / 12 / 24 / 36、搜索 3 / 4 / 8 进档前后与封顶；同点生成口径不受影响")
	var run := _start("297e")
	var ev := run.events
	var sid := -1
	for id in run.map.node_ids():
		if run.map.get_node(id).type == &"search":
			sid = id
			break
	t.check(sid >= 0, "有搜索点")
	var cases := [[0, 0, 0, 0, false, false], [11, 3, 0, 0, false, false], [12, 4, 1, 1, false, false], [24, 8, 2, 1, false, true], [36, 8, 2, 1, true, true]]
	for cs in cases:
		ev.travel.clock.total = cs[0]
		ev.searches_closed = cs[1]
		var v := Mod297Pick.node_view(ev, sid, &"search", "ambush:0")
		var st: Dictionary = v["live"]["strength"]
		t.eq([int(st["parts"]["steps"]), int(st["parts"]["searches"]), bool(st["steps_capped"]), bool(st["searches_capped"]), bool(v["live"]["ok"]), bool(v["ok"])],
			[cs[2], cs[3], cs[4], cs[5], true, true], "步 %d 搜 %d：+%d +%d" % [cs[0], cs[1], cs[2], cs[3]])
	var bid := -1
	for id in run.map.node_ids():
		if EnemyKit.has_enemy(run.map.get_node(id).content):
			bid = id
			break
	var v2 := Mod297Pick.node_view(ev, bid)
	t.eq([String(v2["fixed"]["mode"]), int(v2["fixed"]["strength"]["parts"]["steps"]), String(v2["live"]["mode"])], ["fixed", 0, "explore"], "同点：预置按生成口径不加探索档，临时遭遇加")
	t.check(int(v2["live"]["wanted"]) >= int(v2["fixed"]["wanted"]), "临时遭遇档位 %d ≥ 预置 %d" % [int(v2["live"]["wanted"]), int(v2["fixed"]["wanted"])])


static func run_scale_and_cap(t: TestCase) -> void:
	t.begin("MOD-297 · 规模偏移与封顶：临时池 large +1；深 1（2 档）+ 危险 2 + 规模 → 原始 5，夹到池顶 4（clamped）；与原一致")
	var run := _start("297s")
	var groups := _by_strength(run)
	var ids: Array = []
	for s in groups:
		ids.append(groups[s][0])
	var rows := []
	for id in ids:
		rows.append([id, 1.0])
	var p := _pool(rows, 1, {"large": 1})
	var n := _node(&"battle", 2)
	var ex := Mod297Pick.explain(p, run.events.enemies, n, 1.0, 0, &"large", _rng(8))
	t.check(bool(ex["ok"]), "对账无差：%s" % str(ex["diff"]))
	t.eq([int(ex["strength"]["parts"]["scale"]), int(ex["strength"]["raw"]), int(ex["wanted"]), bool(ex["strength"]["clamped"])], [1, 5, 4, true], "规模 +1，5 → 4")
	var ex2 := Mod297Pick.explain(p, run.events.enemies, n, 1.0, 0, &"small", _rng(8))
	t.eq([int(ex2["strength"]["parts"]["scale"]), int(ex2["strength"]["raw"])], [0, 4], "没列的规模不加")


static func run_tie_and_filters(t: TestCase) -> void:
	t.begin("MOD-297 · 同距离两档、容差不足取最近、缺敌人、权重为零、不合类型、空池：逐行写原因；候选与原 candidates 同序；空池不抽、下一随机值同")
	var run := _start("297t")
	var en := run.events.enemies
	var groups := _by_strength(run)
	var lo := -1
	var hi := -1
	var ks: Array = groups.keys()
	ks.sort()
	for i in ks.size():
		for j in range(i + 1, ks.size()):
			if int(ks[j]) - int(ks[i]) == 2 and lo < 0:
				lo = int(ks[i])
				hi = int(ks[j])
	t.check(lo >= 0, "真实敌人里有隔一档的两档（%d、%d）" % [lo, hi])
	if lo < 0:
		return
	var a: StringName = groups[lo][0]
	var b: StringName = groups[hi][0]
	var p := _pool([[a, 1.0], [b, 3.0], ["no_such_enemy", 5.0], [a, 0.0], [b, 2.0, [&"elite"]]], 0)
	var n := _node()
	var cs := Mod297Pick.candidates(p, en, n, lo + 1)
	var whys := []
	for r in cs["rows"]:
		whys.append(String(r["why"]))
	t.eq(whys, ["", "", "no_def", "zero_weight", "not_fit"], "五行原因")
	t.eq([cs["picked"], cs["orig"], bool(cs["nearest"]), int(cs["best"]), int(cs["tol"])], [[0, 1], [0, 1], true, 1, 0], "容差 0 无人 → 取最近：两档同距离都留，同原顺序")
	t.eq(cs["strengths_in"].size(), 2, "两档")
	p.strength_rule.by_depth = Vector2i(lo + 1, lo + 1)     # 想要的正好在两档中间
	for s in range(5, hi + 2):
		var tier := StrengthTier.new()
		tier.strength = s
		p.tiers.append(tier)
	var ex := Mod297Pick.explain(p, en, n, 0.0, 0, &"", _rng(21), {})
	t.eq(int(ex["wanted"]), lo + 1, "想要 %d 档" % (lo + 1))
	var want := EnemyPlacer.wanted_strength(p, n, 0.0, 0, &"")
	var orig := EnemyPlacer.pick(p, en, n, want, _rng(21))
	t.eq([bool(ex["ok"]), String(ex.get("pick", "")), bool(ex.get("next_same", false))], [true, String(orig.enemy) if orig != null else "", true], "实抽同原、下一随机值同")
	var empty := _pool([["no_such_enemy", 1.0], [a, 0.0]])
	var g := _rng(30)
	var st := g.state
	var ee := Mod297Pick.explain(empty, en, n, 0.0, 0, &"", g, {})
	t.eq([String(ee["why"]), bool(ee["ok"]), bool(ee["next_same"]), g.state], ["empty", true, true, st], "空池：没人、原 pick 也空、调用方随机数不动")
	var many := 0
	for s in 40:
		var r := Mod297Pick.explain(p, en, n, 0.0, 0, &"", _rng(100 + s), {})
		if bool(r["ok"]):
			many += 1
	t.eq(many, 40, "40 个随机数逐个同原")
	var pr: Dictionary = ex["p"]
	t.check(is_equal_approx(float(pr.get(0, -1.0)), 0.25) and is_equal_approx(float(pr.get(1, -1.0)), 0.75), "理论概率按权重 1 : 3：%s" % str(pr))
