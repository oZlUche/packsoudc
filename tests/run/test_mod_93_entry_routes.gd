## MOD-93 出发前逐入口核验可达路线（[Mod93Routes] [Mod93Run]）：手搭图核双入口一路被堵、各自绕路、两项同关才断、内容缺失、
## 生成图合法过路、原图就断；真实 slice_ruins 与生成图 free_mode 同种子对照，逐边复核路线；重复预检不耗随机数、不改原图与开局状态。
extends RefCounted

const SLICE := "slice_ruins"
const FREE := "free_mode"
const SEED := 7


static func _chapter(id: String) -> ChapterDef:
	return load(ContentPaths.asset_file("chapters", id)) as ChapterDef


static func _cfg(raw: Dictionary) -> Mod06Config:
	return Mod06Config.from(raw)


## types 按点号；edges [[a, b]]；entries
static func _g(types: Array, edges: Array, entries: Array, goals: Array = []) -> MapGraph:
	var g := MapGraph.new()
	for i in types.size():
		var n := MapNode.new()
		n.id = i
		n.type = StringName(types[i])
		g.add_node(n)
	for e in edges:
		g.connect_nodes(int(e[0]), int(e[1]))
	g.entry_ids.assign(entries)
	g.goal_ids.assign(goals)
	return g


static func _ids(marks: Array) -> Array:
	return marks.map(func(m: Dictionary) -> int: return int(m["id"]))


static func run_two_entries(t: TestCase) -> void:
	t.begin("MOD-93 · 双入口仅一路被堵：被堵的入口给点号、键、原因（关项引起）；另一入口给合法路线")
	# 0 出生 → 1 宝箱 → 2 撤离；3 出生 → 4 战斗 → 2
	var g := _g(["spawn", "chest", "extract", "spawn", "battle"], [[0, 1], [1, 2], [3, 4], [4, 2]], [0, 3])
	var r := Mod93Routes.check(g, true, _cfg({"map.chest": false}))
	var e0: Dictionary = r["entries"][0]
	var e3: Dictionary = r["entries"][1]
	t.eq([e0["entry"], e0["ok"], e0["cause"], _ids(e0["blocked"]), e0["blocked"][0]["key"], e0["blocked"][0]["reason"]], [0, false, Mod93Routes.C_OFF, [1], "map.chest", Mod93Routes.R_OFF], "入口 0：被 1 号宝箱（关）堵")
	t.eq([e3["ok"], e3["routes"][Mod93Routes.K_EXTRACT], e3["kind"], e3["end"]], [true, [3, 4, 2], Mod93Routes.K_EXTRACT, 2], "入口 3：3→4→2")
	t.eq([r["ok"], Mod93Routes.verify(g, r, [3, 4, 2]), Mod93Routes.verify(g, r, [0, 1, 2])], [false, "", "blocked:1"], "逐边复核：好路线合法，被堵的不合法")
	t.eq(Mod06Check.refuse(null, null, SEED), [], "MOD-06 合并搜索只看「所有出生点都到不了」：这张图它不拒绝")
	t.check(not Mod06Check.must_pass(g, 1), "合并搜索认为 1 号不是必经（另一入口能到）")
	var gen := Mod93Routes.check(g, false, _cfg({"map.chest": false}))
	t.eq([gen["ok"], gen["entries"][0]["routes"][Mod93Routes.K_EXTRACT], gen["marks"][0]["reason"]], [true, [0, 1, 2], Mod93Routes.R_PASS], "生成图：关箱点是合法过路")


static func run_detour_and_two_keys(t: TestCase) -> void:
	t.begin("MOD-93 · 各自有绕路：单关一项仍可达；两项同关才断，列出两处")
	# 0 出生 → 1 宝箱 → 3 撤离；0 → 2 商店 → 3
	var g := _g(["spawn", "chest", "shop", "extract"], [[0, 1], [1, 3], [0, 2], [2, 3]], [0])
	var a := Mod93Routes.check(g, true, _cfg({"map.chest": false}))
	var b := Mod93Routes.check(g, true, _cfg({"map.shop": false}))
	t.eq([a["ok"], a["entries"][0]["routes"]["extract"], b["ok"], b["entries"][0]["routes"]["extract"]], [true, [0, 2, 3], true, [0, 1, 3]], "单关一项：走另一条")
	var both := Mod93Routes.check(g, true, _cfg({"map.chest": false, "map.shop": false}))
	var e: Dictionary = both["entries"][0]
	t.eq([e["ok"], e["cause"], _ids(e["blocked"]), e["blocked"].map(func(m: Dictionary) -> String: return String(m["key"]))], [false, "off", [1, 2], ["map.chest", "map.shop"]], "两项同关：断，两处都列")
	var bad_cfg := _cfg({"map.chest": "x", "map.shop": false})
	var bad := Mod93Routes.check(g, true, bad_cfg)
	t.eq([bad_cfg.on(&"map.chest"), bad["ok"], bad["entries"][0]["routes"]["extract"]], [true, true, [0, 1, 3]], "坏值：照 MOD-06 回到默认（开），走宝箱那条")
	t.eq(Mod93Routes.check(g, false, _cfg({"map.chest": false, "map.shop": false}))["ok"], true, "生成图两项同关：过路点合法，仍可达")


static func run_missing_and_existing(t: TestCase) -> void:
	t.begin("MOD-93 · 内容缺失 = 合法过路；原图就断 = existing；核心与撤离分开给")
	var g := _g(["spawn", "search", "extract"], [[0, 1], [1, 2]], [0])
	var r := Mod93Routes.check(g, true, _cfg({}), ["search"])
	t.eq([r["ok"], r["marks"][0]["reason"], r["entries"][0]["routes"]["extract"]], [true, Mod93Routes.R_DEAD, [0, 1, 2]], "缺搜索规则：过路，仍可达")
	var cut := _g(["spawn", "battle", "extract", "spawn"], [[0, 1], [1, 2]], [0, 3])
	var c := Mod93Routes.check(cut, true, _cfg({"map.chest": false}))
	t.eq([c["entries"][1]["entry"], c["entries"][1]["ok"], c["entries"][1]["cause"], c["entries"][1]["blocked"]], [3, false, Mod93Routes.C_EXISTING, []], "孤立出生点：原图就断")
	var core := _g(["spawn", "battle", "core", "chest", "extract"], [[0, 1], [1, 2], [0, 3], [3, 4]], [0], [2])
	var k := Mod93Routes.check(core, true, _cfg({}))
	t.eq([k["entries"][0]["routes"]["core"], k["entries"][0]["routes"]["extract"]], [[0, 1, 2], [0, 3, 4]], "核心与撤离各一条")
	var k2 := Mod93Routes.check(core, true, _cfg({"map.chest": false}))
	t.eq([k2["entries"][0]["ok"], k2["entries"][0]["routes"].has("extract"), k2["entries"][0]["kind"]], [true, false, "core"], "撤离被堵仍能到核心：按原章终点算合法，不另设条件")


static func run_real_maps(t: TestCase) -> void:
	t.begin("MOD-93 · slice_ruins 与 free_mode 同种子：全开全可达；关搜索时预设图逐入口断、与 MOD-06 拒绝点号一致，生成图仍可达；路线逐边核")
	var slice := _chapter(SLICE)
	var free := _chapter(FREE)
	for cid in [SLICE, FREE]:
		var ch := slice if cid == SLICE else free
		var r := Mod93Run.precheck(ch, _cfg({}), SEED)
		var g: MapGraph = Mod93Routes.graph_of(ch, SEED)["graph"]
		t.eq([r["report"]["ok"], r["refuse"]], [true, []], "%s 全开：每个入口都可达" % cid)
		var bad := 0
		for e in r["report"]["entries"]:
			for k in e["routes"]:
				if Mod93Routes.verify(g, r["report"], e["routes"][k]) != "":
					bad += 1
		t.eq([bad, (r["report"]["entries"] as Array).size() > 0], [0, true], "%s：每条路线逐边合法" % cid)
	var off := _cfg({"map.search": false})
	var s := Mod93Run.precheck(slice, off, SEED)
	var refused := _ids(s["refuse"])
	t.check(not refused.is_empty(), "slice_ruins 关搜索：MOD-06 拒绝（2 号负例）")
	var all_blocked := {}
	for e in s["report"]["entries"]:
		t.eq([e["ok"], e["cause"]], [false, "off"], "入口 %d：关项引起的断" % int(e["entry"]))
		for id in _ids(e["blocked"]):
			all_blocked[id] = true
	for id in refused:
		t.check(all_blocked.has(id), "拒绝点 %d 出现在受阻点里" % int(id))
	var f := Mod93Run.precheck(free, off, SEED)
	t.eq([f["report"]["ok"], f["refuse"]], [true, []], "free_mode 关搜索：过路合法，全可达")


static func run_read_only(t: TestCase) -> void:
	t.begin("MOD-93 · 重复预检：不耗全局随机数、不改原图；开局后复查不改实图与开局状态")
	var slice := _chapter(SLICE)
	seed(4242)
	var want := randi()
	seed(4242)
	var a := Mod93Run.precheck(slice, _cfg({"map.chest": false}), SEED)
	var b := Mod93Run.precheck(slice, _cfg({"map.chest": false}), SEED)
	t.eq([randi(), JSON.stringify(a), JSON.stringify(b)], [want, JSON.stringify(b), JSON.stringify(a)], "两次预检结果一样，全局随机数没动")
	var g := _g(["spawn", "chest", "extract"], [[0, 1], [1, 2]], [0])
	var keep := JSON.stringify(g.to_dict())
	Mod93Routes.check(g, true, _cfg({"map.chest": false}))
	t.eq(JSON.stringify(g.to_dict()), keep, "原图不变")
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var cfg := _cfg({"map.chest": false, "map.shop": false})
	var res := Mod06Run.start(_chapter(FREE), SEED, items, enemies, sets, cfg)
	var run: RunState = res["run"]
	var before := JSON.stringify(run.to_dict())
	var live := Mod93Routes.check_run(run, false, cfg)
	var again := Mod93Routes.check_run(run, false, cfg)
	t.eq([JSON.stringify(run.to_dict()) == before, live["ok"], JSON.stringify(live) == JSON.stringify(again)], [true, true, true], "开局后复查：实图、开局状态不变，结果稳定")
	var passes := (live["marks"] as Array).filter(func(m: Dictionary) -> bool: return String(m["reason"]) == Mod93Routes.R_PASS)
	t.eq(passes.size() > 0 and passes.all(func(m: Dictionary) -> bool: return String(m["key"]) in ["map.chest", "map.shop"]), true, "实图上 MOD-06 过路点按原类型认出（关箱、关店）")
