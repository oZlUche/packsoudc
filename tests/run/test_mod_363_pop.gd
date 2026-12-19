extends RefCounted
## MOD-363：扫表敌人清单与地图实遇频次。固定章节两张图逐点还原；另造重复条目、零权重、无定义、空图样本；
## 四栏合计与漏点，池中未遇与图上新增分别解释。只读原实现，不重算胜率。

const K := preload("res://core/run/mod_363/mod363_keys.gd")
const P := preload("res://core/run/mod_363/mod363_pop.gd")


static func _ctx() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	return {"pool": ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool, "enemies": enemies, "items": items,
		"seed": 1, "chapter": load(ContentPaths.asset_file("chapters", "free_mode")), "maps": 2, "sets": sets}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-363 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(P.read({}, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-363 · 固定章节两张图：逐点按地图种子与点号还原，四栏合计、种类与重复遇敌分开")
	var ctx := _ctx()
	var r := P.read(ctx)
	var maps: Array = r["maps"]
	t.eq(maps.map(func(m: Dictionary) -> Array: return [m["map_seed"], m["started"]]), [[1000, true], [1001, true]], "两张图都开成，种子 1000、1001")
	t.check(r["points_diff"]["same"], "逐点与原 real_nodes 一致：%s" % str(r["points_diff"]))
	t.eq(r["summary_same"], {"nodes": true, "enemy": true, "strength": true, "kind": true, "danger": true}, "四栏计数与原 population_summary 一致")
	var tl: Dictionary = r["tally"]
	var n: int = tl["nodes"]
	t.check(n > 0, "图上有带敌人的点（%d）" % n)
	t.eq([tl["enemy"]["total"], tl["strength"]["total"], tl["kind"]["total"], tl["danger"]["total"]], [n, n, n, n], "四栏各自合计都等于点数")
	var with_enemy := 0
	for m in maps:
		with_enemy += int(m["with_enemy"])
	t.eq(with_enemy, n, "每张图带敌人的点加起来 = 点数")
	t.eq(int(tl["enemy_kinds"]) + int(tl["repeat_encounters"]) + (tl["enemy"]["missing"] as Array).size(), n, "敌人种类 %d + 重复遇敌 %d + 无敌人名 = 点数" % [tl["enemy_kinds"], tl["repeat_encounters"]])
	t.check(int(tl["repeat_encounters"]) > 0, "两张图上有同一种敌人遇到不止一次")
	t.check(r["targets"]["same"], "覆盖清单与原 coverage_targets 一致（%d 种）" % (r["targets"]["targets"] as Array).size())
	var c: Dictionary = r["contrast"]
	t.check((c["pool_unseen"] as Array).size() + int(tl["enemy_kinds"]) == (r["targets"]["targets"] as Array).size() + (c["map_added"] as Array).size(), "池中未遇 %d 种：%s；图上新增：%s" % [(c["pool_unseen"] as Array).size(), str(c["pool_unseen"]), str(c["map_added"])])
	for a in c["map_added"]:
		t.check(String(a["why"]) != "", "图上新增 %s 有原因：%s" % [a["enemy"], a["why"]])
	var no_enemy := 0
	for m in maps:
		no_enemy += (m["combat_no_enemy"] as Array).size()
	t.eq(no_enemy, 0, "战斗类点里没带敌人的另列：这两张图 0 个")
	t.eq([n, tl["enemy_kinds"], tl["repeat_encounters"], (c["pool_unseen"] as Array).size(), (c["map_added"] as Array).size()], [31, 18, 13, 23, 0],
		"两张图 31 个点、18 种敌人、重复遇敌 13 次；清单 41 种里池中未遇 23 种，图上没有清单外的敌人")
	var again := P.read(ctx)
	t.eq([again["tally"]["enemy"]["buckets"], again["points"].size()], [tl["enemy"]["buckets"], r["points"].size()], "同种子复跑相同")


static func run_pool(t: TestCase) -> void:
	t.begin("MOD-363 · 覆盖清单：重复条目、零权重、无定义、空项逐条说明，与原清单一致")
	var ctx := _ctx()
	var orig: EnemyPool = ctx["pool"]
	var n_before := orig.entries.size()
	var pool := orig.duplicate() as EnemyPool
	pool.entries = orig.entries.duplicate()
	var first: EnemyPoolEntry = pool.entries[0]
	var dup := EnemyPoolEntry.new()
	dup.enemy = first.enemy
	dup.weight = 2.0
	var zero := EnemyPoolEntry.new()
	zero.enemy = &"zz_zero_only"
	zero.weight = 0.0
	var undef := EnemyPoolEntry.new()
	undef.enemy = &"zz_no_such_enemy"
	undef.weight = 1.0
	pool.entries.append(dup)
	pool.entries.append(zero)
	pool.entries.append(undef)
	pool.entries.append(null)
	var tv := P.targets_view(pool, ctx["enemies"])
	t.check(tv["same"], "清单与原 coverage_targets 一致")
	var tail: Array = (tv["rows"] as Array).slice(n_before)
	t.eq(tail.map(func(x: Dictionary) -> String: return x["why"]), ["duplicate", "zero_weight", "undefined", "null_entry"], "加的四条：重复、零权重、无定义、空项")
	t.check(not (tv["targets"] as Array).has("zz_zero_only") and not (tv["targets"] as Array).has("zz_no_such_enemy"), "零权重与无定义不进清单")
	t.eq((tv["targets"] as Array).count(String(first.enemy)), 1, "重复条目只算一种")
	t.eq(orig.entries.size(), n_before, "原池没改")
	var pts: Array = [{"map_seed": 1, "node_id": 3, "enemy": "zz_zero_only", "strength": 1, "kind": "k", "danger": 0.0},
		{"map_seed": 1, "node_id": 4, "enemy": "zz_no_such_enemy", "strength": 1, "kind": "k", "danger": 0.0},
		{"map_seed": 1, "node_id": 5, "enemy": "zz_stranger", "strength": 1, "kind": "k", "danger": 0.0}]
	var c := P.contrast(tv, pts)
	t.eq(c["map_added"].map(func(x: Dictionary) -> Array: return [x["enemy"], x["why"]]),
		[["zz_no_such_enemy", "pool_undefined"], ["zz_stranger", "not_in_pool"], ["zz_zero_only", "pool_zero_weight"]], "图上新增分别解释：池里无定义 / 池里没有 / 池里零权重")
	t.eq((c["pool_unseen"] as Array).size(), (tv["targets"] as Array).size(), "这三个点都不在清单里：清单里每种都是池中未遇")


static func run_empty(t: TestCase) -> void:
	t.begin("MOD-363 · 空图与缺栏：合计为 0、漏点按地图种子与点号定位、原汇总把缺栏记成空桶")
	var tl := P.tally([])
	t.eq([tl["nodes"], tl["enemy"]["total"], tl["enemy_kinds"], tl["repeat_encounters"]], [0, 0, 0, 0], "空图样本：点数、合计、种类、重复都是 0")
	t.eq(P.same_summary(tl, BalanceExperiment.population_summary([])), {"nodes": true, "enemy": true, "strength": true, "kind": true, "danger": true}, "空样本与原汇总一致")
	var ctx := _ctx()
	ctx["chapter"] = null
	var mv := P.maps_view(ctx)
	t.eq([mv["why"], mv["points"], BalanceExperiment.real_nodes(ctx)], ["no_chapter", [], []], "没有章节：原实现返回空，本表单列 no_chapter")
	var pts: Array = [{"map_seed": 7, "node_id": 1, "enemy": "a", "strength": 1, "kind": "", "danger": 0.5},
		{"map_seed": 7, "node_id": 2, "enemy": "a", "strength": 2, "danger": 0.5},
		{"map_seed": 7, "node_id": 2, "enemy": "a", "strength": 2, "kind": "ruin", "danger": 0.5},
		{"map_seed": 8, "node_id": 1, "enemy": "", "strength": 1, "kind": "ruin", "danger": 0.0}]
	var t2 := P.tally(pts)
	t.eq(t2["kind"]["missing"], ["7#1", "7#2"], "类别漏点：空串与缺栏都按「地图种子#点号」列出")
	t.eq(t2["enemy"]["missing"], ["8#1"], "敌人漏点")
	t.eq([t2["enemy_kinds"], t2["repeat_encounters"], t2["nodes"]], [1, 2, 4], "去重 1 种、重复遇敌 2 次（同一点重复的条目也算一次）")
	var o := BalanceExperiment.population_summary(pts)
	t.eq([o["kind"].get(""), o["enemy"].get(""), P.same_summary(t2, o)["kind"]], [2, 1, true], "原汇总把缺栏和空串都记进空桶：类别空 2、敌人空 1")
	var d := P.diff_points(pts, pts.slice(0, 2))
	t.eq([d["only_mine"], d["only_orig"]], [["8#1"], []], "按定位比：重复的点合成一个键，只在一边的点单列")
	t.eq(str(BalanceExperiment.population_summary([{"danger": 0.5}])["danger"].keys()), "[\"0.5\"]", "危险度按文字记桶")
