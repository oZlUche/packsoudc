## 414（作者 2026-11-28 19:08）：符文堆改成不保底的「稀有资源点」—— 按难度给名额，每个名额各掷一次；
## 位置不变（生成器放的位置就是候选，一环最多一个），没掷中的变回普通搜索点；矿脉 / 林地 / 遗骸照旧保底
extends RefCounted

const SEEDS := 40
## 整套开局（RunState.start）只抽这么几个种子；频率统计用上面的 SEEDS 直接掷
const FULL_SEEDS := 4
const TABLE_LEVELS := [0, 4, 8]
## 难度 → 名额、每个名额的概率（第二节的表）
const TABLE := {0: [1, 0.4], 3: [1, 0.4], 4: [2, 0.5], 7: [2, 0.5], 8: [3, 0.6], 12: [3, 0.6]}


static func _rules() -> NodeRules:
	return load(ContentPaths.asset_file("node_rules", "standard"))


static func _diff(level: int) -> DifficultyDef:
	return ContentPaths.load_asset("difficulties", "normal" if level == 0 else "ascension_%d" % level) as DifficultyDef


static func _count(g: MapGraph, kind: String) -> int:
	var n := 0
	for id in g.node_ids():
		if String(g.get_node(id).content.get("search_kind", "")) == kind:
			n += 1
	return n


static func run_table(t: TestCase) -> void:
	t.begin("414 · 数据：只有符文堆是稀有类；三档名额与概率照表")
	var rules := _rules()
	t.eq(RareNodes.rare_kinds(rules), ["runes"] as Array[String], "稀有类只有符文堆")
	for lv in TABLE:
		var tier := RareNodes.tier_of(rules.search_kinds["runes"], int(lv))
		t.eq(int(tier.get("slots", -1)), int(TABLE[lv][0]), "A%d 名额" % lv)
		t.eq(float(tier.get("chance", -1.0)), float(TABLE[lv][1]), "A%d 概率" % lv)
	t.eq(RareNodes.tier_of(rules.search_kinds["mine"], 0), {}, "矿脉不是稀有类")
	var ring: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var hour: ChapterDef = load(ContentPaths.asset_file("chapters", "clockwork_hourglass"))
	var skip: Array = RareNodes.rare_kinds(rules)
	t.check((ring.map_source.generator_config as RingMapConfig).material_node_count(skip) >= ContentImporter.MIN_MATERIAL_NODES, "魔法废墟不算符文堆也够数")
	t.eq((hour.map_source.generator_config as HourglassMapConfig).material_node_count(skip), 4, "发条沙漏不算符文堆是 4 个")


static func run_generate(t: TestCase) -> void:
	t.begin("414 · 开局：符文堆个数不超名额、落在原来的位置、一环最多一个；保底的三种不变；频率对得上表；同种子可复现")
	var c := TestSupport.load_content("free_mode")
	var rules := (ContentPaths.load_asset("node_rules", String(c.chapter.node_rules)) as NodeRules).with_chapter_events(c.chapter.chapter_events)
	# 统计部分只掷名额（RareNodes.roll 就是开局那一步），不跑整套开局 —— 每张图生成一次原图，三档各生成一次再掷
	var stats := {}
	for lv in TABLE_LEVELS:
		stats[lv] = {"total": 0, "over": 0, "moved": 0, "same_ring": 0, "others_changed": 0, "maps": 0}
	for seed_ in range(1, SEEDS + 1):
		var raw := c.chapter.map_source.resolve(seed_, &"medium")
		if raw == null:
			continue
		for lv in TABLE_LEVELS:
			var m := c.chapter.map_source.resolve(seed_, &"medium")
			RareNodes.roll(m, rules, lv, seed_)
			var st: Dictionary = stats[lv]
			st["maps"] += 1
			var n := _count(m, "runes")
			st["total"] += n
			if n > int(TABLE[lv][0]):
				st["over"] += 1
			var rings := {}
			for id in m.node_ids():
				var k := String(m.get_node(id).content.get("search_kind", ""))
				var k0 := String(raw.get_node(id).content.get("search_kind", ""))
				if k == "runes":
					if k0 != "runes":
						st["moved"] += 1
					var r := int(m.get_node(id).layout.get("ring", -1))
					if rings.has(r):
						st["same_ring"] += 1
					rings[r] = true
				elif k0 != "runes" and k != k0:
					st["others_changed"] += 1
	for lv in TABLE_LEVELS:
		var st: Dictionary = stats[lv]
		var slots := int(TABLE[lv][0])
		t.check(int(st["maps"]) > 0, "A%d 生成得出来" % lv)
		t.eq(int(st["over"]), 0, "A%d 不超过 %d 个" % [lv, slots])
		t.eq(int(st["moved"]), 0, "A%d 只落在原来符文堆的位置" % lv)
		t.eq(int(st["same_ring"]), 0, "A%d 一环最多一个" % lv)
		t.eq(int(st["others_changed"]), 0, "A%d 矿脉 / 林地 / 遗骸不动" % lv)
		var mean := float(st["total"]) / maxf(1.0, float(st["maps"]))
		var want := slots * float(TABLE[lv][1])
		t.check(absf(mean - want) < 0.35, "A%d 平均 %.2f 个（表上 %.1f）" % [lv, mean, want])
	# 整套开局：少量种子，确认开局走的是这一步、后面的步骤也不把没掷中的点改掉
	for lv in TABLE_LEVELS:
		var diff := _diff(lv)
		var bad := 0
		var mismatch := 0
		for seed_ in range(1, FULL_SEEDS + 1):
			var raw := c.chapter.map_source.resolve(seed_, &"medium")
			var rolled := c.chapter.map_source.resolve(seed_, &"medium")
			RareNodes.roll(rolled, rules, lv, seed_)
			var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], diff, {}, &"medium")
			if s == null or raw == null:
				continue
			if _count(s.map, "runes") != _count(rolled, "runes"):
				mismatch += 1
			for id in s.map.node_ids():
				var k := String(s.map.get_node(id).content.get("search_kind", ""))
				var k0 := String(raw.get_node(id).content.get("search_kind", ""))
				if k0 == "runes" and k != "runes" and s.map.get_node(id).type != &"search":
					bad += 1
			s.dispose()
		t.eq(mismatch, 0, "A%d 开局的符文堆数和单独掷的一样" % lv)
		t.eq(bad, 0, "A%d 没掷中的仍是搜索点" % lv)
	var d4 := _diff(4)
	var a := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d4, {}, &"medium")
	var b := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d4, {}, &"medium")
	t.eq(_count(a.map, "runes"), _count(b.map, "runes"), "同种子同难度一样")
	a.dispose()
	b.dispose()


static func run_hourglass(t: TestCase) -> void:
	t.begin("414 · 发条沙漏：颈部最多一个符文堆（名额再多也只有一个位置）")
	var c := TestSupport.load_content("clockwork_hourglass")
	var seen := 0
	for seed_ in range(1, 21):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], _diff(8))
		if s == null:
			continue
		var n := _count(s.map, "runes")
		t.check(n <= 1, "种子 %d：%d 个" % [seed_, n])
		seen += n
		s.dispose()
	t.check(seen > 0, "A8 下有的图有符文堆")
