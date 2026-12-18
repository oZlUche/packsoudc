extends RefCounted
## MOD-172：危险敌人替换与基础战斗布点分开。真实开局对照原版（同种子同难度）：候选「基础布点 → 只读计划 → 核对后提交一次」
## 与原版一步完成的地图、回报、随机数、难度快照逐项相同；关闭只停替换；名额不足、有档案的章、没合适敌人、
## 过期计划、重入和两轮存读各自单列。

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const A320 := preload("res://tests/run/test_ten_ascensions_320.gd")
const K := preload("res://core/run/mod_172/mod172_keys.gd")
const P := preload("res://core/run/mod_172/mod172_pool.gd")
const R := preload("res://core/run/mod_172/mod172_run.gd")

const SEEDS := [3, 11, 29, 47, 58, 101]


static func _four() -> DifficultyDef:
	return A320._by_id(&"ascension_4")


static func _host(c, s: int, d: DifficultyDef) -> RunState:
	return RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d)


static func _map_json(run: RunState) -> String:
	return JSON.stringify(run.map.to_dict())


static func _rng_json(run: RunState) -> String:
	return JSON.stringify(run.rng.to_dict())


static func run_same_as_host(t: TestCase) -> void:
	t.begin("MOD-172 · 开着：基础布点 + 计划 + 提交 = 原版一步完成（地图、回报、随机数、难度快照逐项相同）")
	var c = NodeScreens._content()
	var four := _four()
	if four == null:
		t.check(false, "进阶四在")
		return
	var swapped := 0
	for s in SEEDS:
		var host := _host(c, s, four)
		var ledger := {}
		var got := R.start(c.chapter, s, c.items, c.enemies, c.sets, four, {}, ledger)
		var run: RunState = got["run"]
		if host == null or run == null:
			t.check(false, "开局 %d" % s)
			continue
		t.check(bool(got["commit"]["ok"]), "种子 %d：提交成功（%s）" % [s, got["commit"]["why"]])
		t.eq(_map_json(run), _map_json(host), "种子 %d：整张地图相同" % s)
		t.eq(JSON.stringify(run.advanced_report), JSON.stringify(host.advanced_report), "种子 %d：替换回报相同" % s)
		t.eq(_rng_json(run), _rng_json(host), "种子 %d：本局随机数状态相同" % s)
		t.eq(run.difficulty_rules, host.difficulty_rules, "种子 %d：难度快照仍是原定义" % s)
		t.eq((ledger.get(run.run_id, {}) as Dictionary).get("replaced", []), host.advanced_report.get("replaced", []), "种子 %d：账上记的就是换掉的点" % s)
		swapped += (host.advanced_report.get("replaced", []) as Array).size()
		host.dispose()
		run.dispose()
	t.check(swapped > 0, "这些种子里确实换过（%d 场）" % swapped)


static func run_preview_read_only(t: TestCase) -> void:
	t.begin("MOD-172 · 只读预览：地图、随机数、回报不动；同一局连看两次结果相同")
	var c = NodeScreens._content()
	var four := _four()
	for s in [3, 29]:
		var base := _host(c, s, P.base_of(four))
		var map0 := _map_json(base)
		var rng0 := _rng_json(base)
		var p1 := P.plan(base, four)
		var p2 := P.plan(base, four)
		t.check(bool(p1["ok"]), "种子 %d：能出计划" % s)
		t.eq(_map_json(base), map0, "种子 %d：预览后地图没变" % s)
		t.eq(_rng_json(base), rng0, "种子 %d：预览后本局随机数没变" % s)
		t.check(base.advanced_report.is_empty(), "种子 %d：预览不写回报" % s)
		t.eq(JSON.stringify(p1), JSON.stringify(p2), "种子 %d：两次预览一样" % s)
		for row in p1["rows"]:
			t.check(c.enemies.enemy(StringName(String(row["to"]))).strength > int(row["strength"]), "种子 %d 点 %d：换上的本色更高" % [s, row["id"]])
			t.check(String(row["from"]) != "", "种子 %d 点 %d：列出原敌人" % [s, row["id"]])
		base.dispose()


static func run_off(t: TestCase) -> void:
	t.begin("MOD-172 · 关替换：原敌人与节点类型留着，档位、路线、其余点与原版相同；坏值只停这一项")
	var c = NodeScreens._content()
	var four := _four()
	t.eq(K.resolve({})["on"], true, "缺键 = 原样开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "显式关")
	t.eq(K.resolve({K.KEY: "no"}), {"on": false, "why": "bad_value"}, "坏值只停这一项并说明")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "数字也算坏值")
	t.eq(K.resolve(null)["on"], true, "整段缺 = 原样")
	for s in [3, 11, 47]:
		var host := _host(c, s, four)
		var plain := _host(c, s, P.base_of(four))
		var got := R.start(c.chapter, s, c.items, c.enemies, c.sets, four, {K.KEY: false}, {})
		var run: RunState = got["run"]
		t.eq(String(got["commit"]["why"]), "off", "种子 %d：没提交" % s)
		t.check(run.advanced_report.is_empty(), "种子 %d：无替换回报" % s)
		t.eq(_map_json(run), _map_json(plain), "种子 %d：地图 = 基础布点" % s)
		t.eq(_rng_json(run), _rng_json(host), "种子 %d：随机数与原版相同" % s)
		t.eq(run.difficulty_rules, host.difficulty_rules, "种子 %d：难度快照不变" % s)
		var replaced: Array = host.advanced_report.get("replaced", [])
		var other_same := true
		for id in run.map.node_ids():
			var a := run.map.get_node(id)
			var b := host.map.get_node(id)
			if a.type != b.type or int(a.content.get("strength", 0)) != int(b.content.get("strength", 0)) or run.map.neighbors(id) != host.map.neighbors(id):
				other_same = false
			if not replaced.has(id) and JSON.stringify(a.content) != JSON.stringify(b.content):
				other_same = false
		t.check(other_same, "种子 %d：类型、档位、路线全同，没换的点内容全同" % s)
		for id in replaced:
			t.eq(String(run.map.get_node(int(id)).content.get("enemy", "")), String(plain.map.get_node(int(id)).content.get("enemy", "")), "种子 %d 点 %d：留原敌人" % [s, id])
			t.check(not run.map.get_node(int(id)).content.has(AdvancedPool.KEY), "种子 %d 点 %d：无替换记号" % [s, id])
		var battles := 0
		for id in run.map.node_ids():
			if run.map.get_node(id).type == &"battle" and EnemyKit.has_enemy(run.map.get_node(id).content):
				battles += 1
		t.eq(battles, int(host.advanced_report.get("battles", -1)), "种子 %d：普通遭遇一个不少" % s)
		host.dispose()
		plain.dispose()
		run.dispose()


static func run_quota_short(t: TestCase) -> void:
	t.begin("MOD-172 · 名额不足：份额拉满时相邻排除让实换少于目标，候选与原版同样少")
	var c = NodeScreens._content()
	var full := _four().duplicate() as DifficultyDef
	full.advanced_percent = 100
	var short := 0
	for s in [3, 29]:
		var host := _host(c, s, full)
		var got := R.start(c.chapter, s, c.items, c.enemies, c.sets, full, {}, {})
		var run: RunState = got["run"]
		var rep: Dictionary = run.advanced_report
		t.check((rep.get("replaced", []) as Array).size() < int(rep.get("target", 0)), "种子 %d：实换 %d < 目标 %d" % [s, (rep["replaced"] as Array).size(), int(rep["target"])])
		t.eq(JSON.stringify(rep), JSON.stringify(host.advanced_report), "种子 %d：回报同原版" % s)
		t.eq(_map_json(run), _map_json(host), "种子 %d：地图同原版" % s)
		short += int(rep["target"]) - (rep["replaced"] as Array).size()
		host.dispose()
		run.dispose()
	t.check(short > 0, "名额不足确实发生（%d）" % short)


static func run_profile_and_zero(t: TestCase) -> void:
	t.begin("MOD-172 · 章节例外与份额为零：不出计划，地图同原版")
	var c = NodeScreens._content()
	var four := _four()
	var ch := c.chapter.duplicate() as ChapterDef
	ch.profile = &"mod172_probe"
	var host := RunState.start(ch, 3, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], four)
	var got := R.start(ch, 3, c.items, c.enemies, c.sets, four, {}, {})
	var run: RunState = got["run"]
	if host == null or run == null:
		t.check(false, "有档案的章开局")
	else:
		t.eq(String(got["commit"]["why"]), "profile", "有档案的章：原因 profile")
		t.eq(_map_json(run), _map_json(host), "有档案的章：地图同原版")
		t.check(host.advanced_report.is_empty() and run.advanced_report.is_empty(), "两边都没换")
		host.dispose()
		run.dispose()
	var one := A320._by_id(&"ascension_1")
	var got1 := R.start(c.chapter, 3, c.items, c.enemies, c.sets, one, {}, {})
	t.eq(String(got1["commit"]["why"]), "share_zero", "份额为零：原因 share_zero")
	var host1 := _host(c, 3, one)
	t.eq(_map_json(got1["run"]), _map_json(host1), "份额为零：地图同原版")
	t.eq(String(P.plan(null, four)["why"]), "no_run", "没有局：no_run")
	t.eq(String(P.plan(host1, null)["why"]), "no_difficulty", "没有难度：no_difficulty")
	host1.dispose()
	(got1["run"] as RunState).dispose()


static func run_no_fit(t: TestCase) -> void:
	t.begin("MOD-172 · 没合适敌人：池里只剩最弱的，计划全记 missed、不换，提交后地图不变")
	var c = NodeScreens._content()
	var four := _four()
	var base := _host(c, 11, P.base_of(four))
	var weak := base.pool.duplicate() as EnemyPool
	var lowest := 1 << 20
	for e in weak.entries:
		if e != null and c.enemies.enemy(e.enemy) != null:
			lowest = mini(lowest, c.enemies.enemy(e.enemy).strength)
	var keep: Array[EnemyPoolEntry] = []
	for e in weak.entries:
		if e != null and c.enemies.enemy(e.enemy) != null and c.enemies.enemy(e.enemy).strength == lowest:
			keep.append(e)
	weak.entries = keep
	var real_pool := base.pool
	base.pool = weak
	var map0 := _map_json(base)
	var p := P.plan(base, four)
	t.check(bool(p["ok"]), "能出计划")
	t.eq((p["rows"] as Array).size(), 0, "一场也没换")
	t.check((p["report"]["missed"] as Array).size() > 0, "想换没合适的记进 missed（%d）" % (p["report"]["missed"] as Array).size())
	var ledger := {}
	t.check(bool(P.commit(base, four, p, ledger)["ok"]), "提交一次")
	t.eq(_map_json(base), map0, "原敌人全留着")
	t.check(ledger.has(base.run_id), "账上记了这一局（不再重复提交）")
	base.pool = real_pool
	base.dispose()


static func run_stale_and_reentry(t: TestCase) -> void:
	t.begin("MOD-172 · 过期计划与重入：地图或种子变了拒交；同一局只提交一次（换账本也拒）")
	var c = NodeScreens._content()
	var four := _four()
	var base := _host(c, 29, P.base_of(four))
	var p := P.plan(base, four)
	var moved := p.duplicate(true)
	moved["seed"] = int(p["seed"]) + 1
	t.eq(String(P.commit(base, four, moved, {})["why"]), "stale", "种子不对：stale")
	var other := four.duplicate() as DifficultyDef
	other.advanced_skip_first += 1
	t.eq(String(P.commit(base, other, p, {})["why"]), "stale", "规则变了：stale")
	var victim := -1
	for id in base.map.node_ids():
		if base.map.get_node(id).type == &"battle" and EnemyKit.has_enemy(base.map.get_node(id).content):
			victim = id
			break
	var keep := String(base.map.get_node(victim).content["enemy"])
	base.map.get_node(victim).content["enemy"] = "mod172_other"
	var map_bad := _map_json(base)
	t.eq(String(P.commit(base, four, p, {})["why"]), "stale", "地图变了：stale")
	t.eq(_map_json(base), map_bad, "拒交时一点不写")
	base.map.get_node(victim).content["enemy"] = keep
	var ledger := {}
	t.check(bool(P.commit(base, four, p, ledger)["ok"]), "复原后提交成功")
	var after := _map_json(base)
	t.eq(String(P.commit(base, four, p, ledger)["why"]), "already", "同账本再交：already")
	t.eq(String(P.commit(base, four, p, {})["why"]), "already", "换空账本再交：已有回报 → already")
	base.advanced_report = {}
	t.eq(String(P.commit(base, four, p, {})["why"]), "already", "回报也清了：节点上的替换记号 → already")
	t.eq(_map_json(base), after, "重入不再改地图")
	t.eq(String(P.commit(base, four, {}, {})["why"]), "no_plan", "空计划：no_plan")
	base.dispose()


static func run_save_load(t: TestCase) -> void:
	t.begin("MOD-172 · 两轮存读：地图与替换记号随原档；回报和账本随候选段；读回后不能再提交")
	var c = NodeScreens._content()
	var four := _four()
	var ledger := {}
	var got := R.start(c.chapter, 47, c.items, c.enemies, c.sets, four, {}, ledger)
	var run: RunState = got["run"]
	var map0 := _map_json(run)
	var rep0 := JSON.stringify(run.advanced_report)
	var p: Dictionary = got["plan"]
	var cur := run
	for turn in [1, 2]:
		var d := JSON.parse_string(JSON.stringify(cur.to_dict())) as Dictionary
		var side := JSON.parse_string(JSON.stringify(R.save_of(cur, ledger))) as Dictionary
		var back := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
		if back == null:
			t.check(false, "第 %d 轮读回" % turn)
			return
		t.check(back.advanced_report.is_empty(), "第 %d 轮：原档不带回报（宿主点，记录在案）" % turn)
		var led := {}
		R.load_into(back, side, led)
		t.eq(_map_json(back), map0, "第 %d 轮：地图与替换记号相同" % turn)
		t.eq(JSON.stringify(back.advanced_report), rep0, "第 %d 轮：回报随候选段回来" % turn)
		t.check(led.has(back.run_id), "第 %d 轮：账本回来" % turn)
		t.eq(String(P.commit(back, four, p, led)["why"]), "already", "第 %d 轮：读回后再交 → already" % turn)
		t.eq(String(P.commit(back, four, p, {})["why"]), "already", "第 %d 轮：丢了账本也不重换" % turn)
		ledger = led
		if cur != run:
			cur.dispose()
		cur = back
	cur.dispose()
	run.dispose()
