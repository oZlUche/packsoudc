## 414：符文堆改稀有资源点前后的晶石供给。三档难度（A0 / A4 / A8 代表）× 两章（魔法废墟小型、中型，发条沙漏），
## 每档 N 个种子照正式开局生成地图，把生成时就是搜索点的点都按正式搜索会话搜满（[method MaterialSupplySurvey.haul_of] 的做法），
## 数每局的符文堆个数、晶石素材（碎晶 / 雾晶 / 烟晶 / 棱晶 / 紫晶柱）件数、魔晶石（带 crystal + part 标签）件数，以及其中出自符文堆的。
## 是地图机会层的供给上限（每个搜索点都去、都搜满），宝箱、掉落、商店、事件不在内。
##
##     godot --headless --path . --script res://tools/rune_supply_survey.gd -- [--n=100] [--out=路径.md]
extends CliTool

const RAW: Array[StringName] = [&"crystal_shards", &"mist_crystal", &"smoky_crystal", &"prism_crystal", &"amethyst_pillar"]
const LEVELS: Array[String] = ["normal", "ascension_4", "ascension_8"]
const CASES: Array = [["free_mode", "small"], ["free_mode", "medium"], ["clockwork_hourglass", ""]]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var n := int(opts.get("n", "100"))
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var md := "# 符文堆与晶石供给（每档 %d 个种子，搜满上限）\n\n" % n
	md += "| 地图 | 难度 | 符文堆/局 | 一个都没有 | 晶石素材/局 | 其中符文堆 | 魔晶石/局 | 其中符文堆 |\n|---|---|---|---|---|---|---|---|\n"
	for c in CASES:
		var ch := ContentPaths.load_asset("chapters", String(c[0])) as ChapterDef
		for lv in LEVELS:
			var diff := ContentPaths.load_asset("difficulties", lv) as DifficultyDef
			var t := {"maps": 0, "runes": 0, "none": 0, "raw": 0, "raw_r": 0, "mc": 0, "mc_r": 0}
			for seed_ in range(1, n + 1):
				var s := RunState.start(ch, seed_, items, enemies, null, [] as Array[StringName], {}, [] as Array[StringName], null, [], diff, {}, StringName(c[1]))
				if s == null:
					continue
				_count(s, t)
				s.dispose()
			var m := maxf(1.0, float(t["maps"]))
			md += "| %s %s | %s | %.2f | %.0f%% | %.2f | %.2f | %.2f | %.2f |\n" % [c[0], c[1], lv, t["runes"] / m, 100.0 * t["none"] / m,
				t["raw"] / m, t["raw_r"] / m, t["mc"] / m, t["mc_r"] / m]
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 " + out)
	print(md)
	finish(0)


func _count(s: RunState, t: Dictionary) -> void:
	t["maps"] += 1
	var ev := s.events
	var sr := ev.rules.search if ev != null and ev.rules != null else null
	if sr == null:
		return
	var runes := 0
	for id in s.map.node_ids():
		var node := s.map.get_node(id)
		if node.type != &"search":
			continue
		var is_rune := String(node.content.get("search_kind", "")) == "runes"
		if is_rune:
			runes += 1
		var session := SearchSession.new(node, sr, s.items, ev._rng_for(node, "search"), ev._depth_of(node))
		session.search_floor = SearchSession.floor_for(node, sr, ev.difficulty_def)
		session.produce = node.produce
		var kind := ev.search_kind_of(node)
		session.only_tags = kind.get("tags", [])
		session.other_share = float(kind.get("other_share", 0.0))
		var guard := 0
		while session.can_search() and guard < 32:
			session.search()
			guard += 1
		for item_id in session.found:
			var d := s.items.get_def(item_id)
			if d == null:
				continue
			if RAW.has(d.id):
				t["raw"] += 1
				if is_rune:
					t["raw_r"] += 1
			elif d.tags.has(&"crystal") and d.tags.has(&"part"):
				t["mc"] += 1
				if is_rune:
					t["mc_r"] += 1
	t["runes"] += runes
	if runes == 0:
		t["none"] += 1
