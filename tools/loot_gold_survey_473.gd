## 473：搜索掉落「先抽档、再档内抽」改法前后的每局出货。几张图 × 几档难度，每档 N 个种子照正式开局生成地图，
## 把生成时就是搜索点的点都按正式搜索会话搜满（[method MaterialSupplySurvey.haul_of] 的做法），数每局各档稀有度几件、金（传说）几件、
## 金里多少是魔晶石 / 出自符文堆。是地图机会层的上限（每个搜索点都去、都搜满、不遭遇）；宝箱、掉落、商店、事件、首领保底不在内。
## 另打一张「搜索候选池各档几件」的表。只打印，不改数。
##
##     godot --headless --path . --script res://tools/loot_gold_survey_473.gd -- [--n=60] [--out=路径.md]
extends CliTool

const LEVELS: Array[String] = ["normal", "ascension_4", "ascension_8", "ascension_12"]
const CASES: Array = [["free_mode", "small"], ["free_mode", "medium"], ["clockwork_hourglass", ""]]
## 变体：名字 → {tier_first, weights}（weights 空 = 用章节规则原值）
const VARIANTS: Array = [
	["现状（单步抽）", false, []],
	["先抽档 金 1（只改抽法）", true, []],
	["先抽档 金 0.7", true, [50.0, 30.0, 15.0, 4.0, 0.7]],
	["先抽档 金 0.5", true, [50.0, 30.0, 15.0, 4.0, 0.5]],
	["先抽档 金 0.3", true, [50.0, 30.0, 15.0, 4.0, 0.3]],
	["先抽档 金 0.2", true, [50.0, 30.0, 15.0, 4.0, 0.2]],
	["先抽档 金 0.15", true, [50.0, 30.0, 15.0, 4.0, 0.15]],
	["先抽档 金 0.1", true, [50.0, 30.0, 15.0, 4.0, 0.1]],
]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var n := int(opts.get("n", "60"))
	var only := String(opts.get("variants", ""))
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var started := Time.get_ticks_msec()
	var md := "# 473 搜索出货复测（每格 %d 个种子，搜满上限）\n\n" % n
	md += _pool_table(items)
	for v in VARIANTS:
		if only != "" and not String(v[0]).contains(only):
			continue
		md += "\n## %s\n\n" % v[0]
		md += "| 地图 | 难度 | 搜索点/局 | 符文堆/局 | 件数/局 | 白 | 绿 | 蓝 | 紫 | 金 | 红 | 金里魔晶石 | 金出自符文堆 | 一件金都没有的局 |\n|---|---|---|---|---|---|---|---|---|---|---|---|---|---|\n"
		for c in CASES:
			var ch := ContentPaths.load_asset("chapters", String(c[0])) as ChapterDef
			for lv in LEVELS:
				var diff := ContentPaths.load_asset("difficulties", lv) as DifficultyDef
				var t := {"maps": 0, "points": 0, "runes": 0, "found": 0, "tiers": [0, 0, 0, 0, 0, 0], "gold_mc": 0, "gold_rune": 0, "no_gold": 0}
				for seed_ in range(1, n + 1):
					var s := RunState.start(ch, seed_, items, enemies, null, [] as Array[StringName], {}, [] as Array[StringName], null, [], diff, {}, StringName(c[1]))
					if s == null:
						continue
					_apply_variant(s, v)
					_count(s, items, t)
					s.dispose()
				var m := maxf(1.0, float(t["maps"]))
				var tiers: Array = t["tiers"]
				md += "| %s %s | %s | %.1f | %.2f | %.1f | %.1f | %.1f | %.2f | %.2f | **%.2f** | %.2f | %.2f | %.2f | %.0f%% |\n" % [c[0], c[1], lv,
					t["points"] / m, t["runes"] / m, t["found"] / m, tiers[0] / m, tiers[1] / m, tiers[2] / m, tiers[3] / m, tiers[4] / m, tiers[5] / m,
					t["gold_mc"] / m, t["gold_rune"] / m, 100.0 * t["no_gold"] / m]
	md += "\n共用 %.0f 秒。\n" % ((Time.get_ticks_msec() - started) / 1000.0)
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
	print(md)
	finish(0)


func _apply_variant(s: RunState, v: Array) -> void:
	var ev := s.events
	if ev == null or ev.rules == null or ev.rules.search == null:
		return
	var nr := ev.rules.duplicate() as NodeRules
	var sr := ev.rules.search.duplicate() as SearchRules
	sr.tier_first = bool(v[1])
	var w: Array = v[2]
	if not w.is_empty():
		var arr: Array[float] = []
		for x in w:
			arr.append(float(x))
		sr.rarity_weights = arr
	nr.search = sr
	ev.rules = nr


func _count(s: RunState, items: ItemDatabase, t: Dictionary) -> void:
	t["maps"] = int(t["maps"]) + 1
	var gold := 0
	var ev := s.events
	var sr := ev.rules.search
	for id in s.map.node_ids():
		var node := s.map.get_node(id)
		if node.type != &"search":
			continue
		t["points"] = int(t["points"]) + 1
		var kind := ev.search_kind_of(node)
		var is_rune := String(node.content.get("search_kind", "")) == "runes"
		if is_rune:
			t["runes"] = int(t["runes"]) + 1
		var session := SearchSession.new(node, sr, s.items, ev._rng_for(node, "search"), ev._depth_of(node))
		session.search_floor = SearchSession.floor_for(node, sr, ev.difficulty_def)
		session.produce = node.produce
		session.only_tags = kind.get("tags", [])
		session.other_share = float(kind.get("other_share", 0.0))
		var guard := 0
		while session.can_search() and guard < 32:
			session.search()
			guard += 1
		for got in session.found:
			var d := items.get_def(got)
			if d == null:
				continue
			t["found"] = int(t["found"]) + 1
			var r := clampi(d.rarity, 0, 5)
			t["tiers"][r] = int(t["tiers"][r]) + 1
			if r == 4:
				gold += 1
				if d.has_tag(&"crystal") and d.has_tag(&"part"):
					t["gold_mc"] = int(t["gold_mc"]) + 1
				if is_rune:
					t["gold_rune"] = int(t["gold_rune"]) + 1
	if gold == 0:
		t["no_gold"] = int(t["no_gold"]) + 1


## 搜索候选池（标准规则、不过滤种类）各档几件，以及金档都有哪些
func _pool_table(items: ItemDatabase) -> String:
	var sr := (ContentPaths.load_asset("node_rules", "standard") as NodeRules).search
	var cands := SearchSession.candidates(sr, items)
	var counts := [0, 0, 0, 0, 0, 0]
	var golds: Array[String] = []
	var reds: Array[String] = []
	for id in cands:
		var d := items.get_def(id)
		counts[clampi(d.rarity, 0, 5)] += 1
		if d.rarity == 4:
			golds.append("%s（%s）" % [d.display_name, id])
		elif d.rarity >= 5:
			reds.append("%s（%s）" % [d.display_name, id])
	var md := "## 搜索候选池（standard 规则）\n\n| 白 | 绿 | 蓝 | 紫 | 金 | 红 |\n|---|---|---|---|---|---|\n"
	md += "| %d | %d | %d | %d | %d | %d |\n\n" % counts
	md += "金档：%s\n\n红档：%s\n" % ["、".join(golds), "、".join(reds) if not reds.is_empty() else "无"]
	return md
