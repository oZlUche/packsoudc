## QA-Bag-Access（docs/collaboration/qa/未解决区/QA-Bag-Access.md）：P06-2A 放行的信使背囊、牺牲匣只进最低品质为 0（任意）的主抽位。
## 原始下限为正的保底位即使降档也不出这两只；旧两包（P04）、其他候选的比例和件数都和没放行时一样。
## 在真实普通点（正式废墟新局 + 难度 ascension_2 的下限表）按洗牌前逐位的来源核对，两只包分开数。
extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Bag := preload("res://tests/run/test_p06_bag_access.gd")
const MESSENGER := &"messenger_pack"
const BOX := &"sacrifice_box"
## 普通点的任意位每位只有千分之一二的机会出某一只新包：固定种子 4000 次两只各出几次；进阶点、对照只要证明 0 次，少抽些
const DRAWS := 4000
const DRAWS_SHORT := 1000
const SEEDS := 150


static func _pick_nodes(run: RunState) -> Dictionary:
	var out := {}
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"search" or ResourceNodes.is_resource(n):
			continue
		var key := "advanced" if SearchSession.is_advanced(n) else "normal"
		if not out.has(key):
			out[key] = n
	return out


## 和 SearchSession.search() 同一次调用（同参数），只是不进背包；返回 {floor 档: {id: 次数}}，普通位记在 -1
static func _tally(s: SearchSession, seed_: int, draws: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := {}
	for _i in draws:
		var slots: Array[Dictionary] = []
		SearchSession.draw_items(s.rules, s.items, s.depth, s.node.danger, rng, -1, s.search_floor, s.produce,
			s.only_tags, s.other_share, s.extra_ids, s.extra_tier, slots)
		for slot in slots:
			var f := int(slot["floor"])
			if not out.has(f):
				out[f] = {}
			var hits: Dictionary = out[f]
			hits[slot["id"]] = int(hits.get(slot["id"], 0)) + 1
	return out


static func _count(tally: Dictionary, ids: Array, positive: bool) -> int:
	var n := 0
	for f in tally:
		if (int(f) > 0) != positive:
			continue
		for id in ids:
			n += int((tally[f] as Dictionary).get(StringName(id), 0))
	return n


static func run_real_floor(t: TestCase) -> void:
	t.begin("QA-Bag-Access · 真实普通点：正数保底位不出两只新包，下限 0 和普通位两只都能出；旧两包照旧进保底位")
	var c := Base._content()
	var on := Bag._flow_run(c, true, true)
	var run: RunState = on["run"]
	if run == null:
		t.check(false, "开局")
		Bag._reset()
		return
	run.events.difficulty_def = load("res://data/difficulties/ascension_2.tres") as DifficultyDef
	var nodes := _pick_nodes(run)
	t.check(nodes.has("normal") and nodes.has("advanced"), "图上有普通、进阶两种普通搜索点")
	var expect := {"normal": [1, 1, 0], "advanced": [2, 1, 1]}
	for key in ["normal", "advanced"]:
		if not nodes.has(key):
			continue
		var node: MapNode = nodes[key]
		run.events._open_search(node)
		var s := run.events.current_search
		t.eq(s.search_floor, expect[key] as Array[int], "%s 点：会话下限表按难度 = %s" % [key, str(expect[key])])
		t.eq(s.extra_tier, {MESSENGER: 2, BOX: 2}, "%s 点：会话带两只新包" % key)
		t.eq(s.extra_ids, Bag.P04_BAGS, "%s 点：P04 两包照旧" % key)
		var draws := DRAWS if key == "normal" else DRAWS_SHORT
		var tally := _tally(s, 17 if key == "normal" else 23, draws)
		var pos := _count(tally, [MESSENGER, BOX], true)
		var m_any := _count(tally, [MESSENGER], false)
		var b_any := _count(tally, [BOX], false)
		t.eq(pos, 0, "%s 点 %d 次：正数保底位一次也没出两只新包" % [key, draws])
		if key == "normal":
			t.check(m_any > 0, "普通点：信使背囊在下限 0 / 普通位能出（%d 次）" % m_any)
			t.check(b_any > 0, "普通点：牺牲匣在下限 0 / 普通位能出（%d 次）" % b_any)
		else:
			# 每次 1～2 件、下限表 3 位全是正数：没有任意位，两只新包整点都不出（设计如此）
			var open_slots := 0
			for f in tally:
				open_slots += 0 if int(f) > 0 else (tally[f] as Dictionary).values().reduce(func(a: int, b: int) -> int: return a + b, 0)
			t.eq([open_slots, m_any, b_any], [0, 0, 0], "进阶点 [2, 1, 1]：没有任意位，两只新包都不出")
			t.check(_count(tally, Bag.P04_BAGS, true) > 0, "进阶点：旧两包照旧能进正数保底位（%d 次）" % _count(tally, Bag.P04_BAGS, true))
		# 真实的一次搜索：洗牌前逐位来源记在会话上，前几位就是下限表
		var real := s.search()
		if (real.get("encounter", {}) as Dictionary).is_empty():
			var floors: Array = s.last_slots.map(func(x: Dictionary) -> int: return int(x["floor"]))
			t.eq(floors.slice(0, s.search_floor.size()), expect[key], "%s 点真实搜索：洗牌前前几位 = 下限表" % key)
			t.check(floors.size() >= s.search_floor.size() and floors.slice(s.search_floor.size()).all(func(f: int) -> bool: return f == -1), "%s 点真实搜索：其余是普通位" % key)
			for slot in s.last_slots:
				if int(slot["floor"]) > 0:
					t.check(not [MESSENGER, BOX].has(slot["id"]), "%s 点真实搜索：保底位 %s 不是新包" % [key, slot["id"]])
		if run.events.current_search != null and run.events.current_search.active:
			run.events.current_search.leave()
	Support.cleanup(Bag.PREFIX)
	Bag._reset()


## 同一颗种子：有没有放行两只新包，件数一样，正数保底位逐位抽到同一件（原档位概率、其他候选相对权重都没动）
static func run_same_draws(t: TestCase) -> void:
	t.begin("QA-Bag-Access · 同种子对照：件数不变；正数保底位逐位同一件（原档位概率、其他候选相对权重没动）")
	var c := Base._content()
	var s := RunState.start(c.chapter, 52, c.items, c.enemies, c.sets)
	if s == null:
		t.check(false, "开局")
		return
	var rules := s.node_rules.search
	var tier := P06BagAccess.search_tiers(c.items, P06BagAccess.parse(Bag.ON))
	var produce := {"leather": 3.0, "plant": 2.0}
	for row in [[1, 1, 0], [2, 1, 1], [3, 2], []]:
		var p_floor: Array[int] = []
		p_floor.assign(row)
		var same_n := true
		var same_floor := true
		for seed_ in SEEDS:
			var a := RandomNumberGenerator.new()
			var b := RandomNumberGenerator.new()
			a.seed = seed_
			b.seed = seed_
			var with: Array[Dictionary] = []
			var plain: Array[Dictionary] = []
			var got_with := SearchSession.draw_items(rules, c.items, 0.5, 1, a, -1, p_floor, produce, [], 0.0, Bag.P04_BAGS, tier, with)
			var got_plain := SearchSession.draw_items(rules, c.items, 0.5, 1, b, -1, p_floor, produce, [], 0.0, Bag.P04_BAGS, {}, plain)
			same_n = same_n and got_with.size() == got_plain.size() and with.size() == got_with.size()
			for i in p_floor.size():
				if p_floor[i] > 0:
					same_floor = same_floor and with[i]["id"] == plain[i]["id"] and with[i]["floor"] == p_floor[i]
		t.check(same_n, "下限 %s：%d 颗种子件数都一样" % [str(row), SEEDS])
		t.check(same_floor, "下限 %s：正数保底位逐位同一件" % str(row))
	s.dispose()


## 防回退：下限表全是正数、件数不超过表长时，放行名单怎么开都不出新包
static func run_positive_only(t: TestCase) -> void:
	t.begin("QA-Bag-Access · 全是正数保底位且没有普通位：两只新包 0 次；降档也不出")
	var c := Base._content()
	var s := RunState.start(c.chapter, 52, c.items, c.enemies, c.sets)
	if s == null:
		t.check(false, "开局")
		return
	var rules := s.node_rules.search.duplicate() as SearchRules
	rules.items_per_search = Vector2i(1, 1)
	var tier := P06BagAccess.search_tiers(c.items, P06BagAccess.parse(Bag.ON))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var hits := 0
	for _i in DRAWS_SHORT:
		for id in SearchSession.draw_items(rules, c.items, 0.5, 1, rng, -1, [2, 1] as Array[int], {}, [], 0.0, Bag.P04_BAGS, tier):
			hits += 1 if tier.has(id) else 0
	t.eq(hits, 0, "%d 次 [2, 1]、每次 1 件：新包 0 次" % DRAWS_SHORT)
	# 降档：上限压到绿（rarity_cap 1），下限 2 夹成 1 —— 原始下限仍是正数，照样不出
	var capped := 0
	for _i in DRAWS_SHORT:
		for id in SearchSession.draw_items(rules, c.items, 0.5, 1, rng, 1, [2] as Array[int], {}, [], 0.0, Bag.P04_BAGS, {MESSENGER: 1, BOX: 1}):
			capped += 1 if [MESSENGER, BOX].has(id) else 0
	t.eq(capped, 0, "降档到绿、新包按绿档放行：保底位仍 0 次")
	s.dispose()
