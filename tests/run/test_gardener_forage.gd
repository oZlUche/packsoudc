## ROLE-06-FORAGE 园丁【就地取材】：规则（[GardenerForage.settle]）与接线（[GardenerForage.apply]）。
## 局用 [Preview._run] 起真局，角色 id 直接置为 gardener（角色注册归集成方，这里【直接置位】）；遇敌用 search_curve 1.0 + 假遭遇【构造】
extends RefCounted

const F := preload("res://core/run/roles/gardener_forage.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")
const Ledger := preload("res://tests/run/test_p02_ledger.gd")


static func _run(character: StringName = &"gardener") -> RunState:
	var r := Preview._run(Base._content(), 5)
	r.character_id = character
	return r


static func _search_node(r: RunState, skip: Array = []) -> MapNode:
	var ids := r.map.nodes.keys()
	ids.sort()
	for id in ids:
		var n: MapNode = r.map.nodes[id]
		if NodeEvents.effective_type(n) == &"search" and not skip.has(n.id):
			return n
	return null


static func _session(r: RunState, n: MapNode, p_seed: int = 7) -> SearchSession:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var s := SearchSession.new(n, r.node_rules.search, r.items, rng)
	s.sample_owner = weakref(r)
	return s


static func _crops_in(s: SearchSession) -> int:
	var n := 0
	for inst in s.haul_box.items():
		if F.is_crop(s.items, (inst as ItemInstance).def.id):
			n += 1
	return n


static func run_legal(t: TestCase) -> void:
	t.begin("ROLE-06 · 合法作物 = 苗圃有种苗映射的 17 种，四组齐（药材 2、主食 5、蔬菜 6、水果 4）；麻绳、酸麦等默认作物的产物不算")
	var items := Base._content().items
	var all := F.legal(items)
	t.eq(all.size(), 17, "17 种")
	var by := {}
	for id in all:
		var g := F._group(id)
		by[g] = int(by.get(g, 0)) + 1
	t.eq(by, {&"herb": 2, &"staple": 5, &"veg": 6, &"fruit": 4}, "四组")
	t.check(not all.has(&"rope_coil"), "麻绳（默认作物产物、不当种苗）不算")
	t.check(not all.has(&"sour_wheat"), "酸麦（默认作物）不算")
	t.check(all.has(&"dried_herbs") and all.has(&"honey_pomelo"), "干草药束、蜜柚在列")


static func run_pick_weights(t: TestCase) -> void:
	t.begin("ROLE-06 · 抽取按组权重 20/25/25/30、组内等权；只有一组时全落该组；空池返回空")
	var items := Base._content().items
	var pool := F.legal(items)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var count := {}
	var n := 20000
	for i in n:
		var g := F._group(F.pick(pool, rng))
		count[g] = int(count.get(g, 0)) + 1
	for g in F.GROUP_WEIGHT:
		var want: float = float(F.GROUP_WEIGHT[g]) / 100.0
		var got: float = float(count.get(g, 0)) / n
		t.check(absf(got - want) < 0.02, "%s 组占比 %.3f ≈ %.2f" % [g, got, want])
	var fruit: Array[StringName] = [&"mountain_pear", &"honeydew"]
	t.eq(F._group(F.pick(fruit, rng)), &"fruit", "只有水果组：落水果")
	t.eq(F.pick([] as Array[StringName], rng), &"", "空池：空")


static func run_settle_rules(t: TestCase) -> void:
	t.begin("ROLE-06 · settle：非园丁 / 非普通搜索不管；遇敌不发不记；已有作物完成保底不补；否则补一件；之后同点不再发")
	var c := Base._content()
	var rules: SearchRules = (load(ContentPaths.asset_file("node_rules", "standard")) as NodeRules).search
	var ctx := {"character": "gardener", "kind": SearchSession.KIND_SEARCH, "items": c.items, "rules": rules, "seed": 3}
	var ledger := {}
	var other := ctx.duplicate()
	other["character"] = "marcus"
	t.eq(F.settle(ledger, 1, [], other)["status"], F.NOT_GARDENER, "非园丁")
	var chest := ctx.duplicate()
	chest["kind"] = SearchSession.KIND_CHEST
	t.eq(F.settle(ledger, 1, [], chest)["status"], F.NOT_SEARCH, "宝箱不算")
	var hit := ctx.duplicate()
	hit["encounter"] = {"enemy": "x"}
	t.eq(F.settle(ledger, 1, [], hit)["status"], F.INTERRUPTED, "遇敌：中断")
	t.check(ledger.is_empty(), "中断不记账，不消耗保底")
	var nat := F.settle(ledger, 1, [&"knife", &"black_bean"], ctx)
	t.eq(nat["status"], F.NATURAL, "已有黑豆：完成保底")
	t.eq(nat["grant"], &"", "不补")
	t.eq(ledger["1"]["batch"], ["knife", "black_bean"], "记下该批实物")
	t.eq(F.settle(ledger, 1, [], ctx)["status"], F.ALREADY, "同点再搜：不再发")
	var g := F.settle(ledger, 2, [&"knife"], ctx)
	t.eq(g["status"], F.GRANTED, "没有作物：补")
	t.check(F.is_crop(c.items, g["grant"]), "补的是合法作物（%s）" % g["grant"])
	t.eq(ledger["2"]["granted"], String(g["grant"]), "账上记补件")
	t.eq(ledger["2"]["batch"], ["knife", String(g["grant"])], "补件并入同一批")
	t.eq(F.settle(ledger, 2, [], ctx)["status"], F.ALREADY, "补过的点不再发")
	var ledger2 := {}
	t.eq(F.settle(ledger2, 2, [&"knife"], ctx)["grant"], g["grant"], "同种子同点：补件可复现")


static func run_pool_fallback(t: TestCase) -> void:
	t.begin("ROLE-06 · 当地普通池有作物用当地池；排除了全部作物的规则改用园丁池")
	var c := Base._content()
	var rules: SearchRules = (load(ContentPaths.asset_file("node_rules", "standard")) as NodeRules).search
	var local := F.local_pool(rules, c.items)
	t.check(not local.is_empty(), "标准搜索池里有作物（%d 种）" % local.size())
	var r1 := F.settle({}, 5, [], {"character": "gardener", "items": c.items, "rules": rules, "seed": 9})
	t.eq(r1["pool"], "local", "用当地池")
	t.check(local.has(r1["grant"]), "补件来自当地池")
	var narrow := rules.duplicate() as SearchRules
	var ex: Array = narrow.exclude_tags.duplicate()
	for id in F.legal(c.items):
		for tag in c.items.get_def(id).tags:
			if not ex.has(tag):
				ex.append(tag)
	var fresh: Array[StringName] = []     # 换新数组：浅拷贝和缓存里的标准规则共用同一个数组，原地改会污染之后的套件
	fresh.assign(ex)
	narrow.exclude_tags = fresh
	t.eq(F.local_pool(narrow, c.items).size(), 0, "【构造】排除全部作物标签：当地池空")
	var r2 := F.settle({}, 5, [], {"character": "gardener", "items": c.items, "rules": narrow, "seed": 9})
	t.eq(r2["pool"], "gardener", "改用园丁池")
	t.eq(r2["status"], F.GRANTED, "照样补一件")


static func run_apply_real_search(t: TestCase) -> void:
	t.begin("ROLE-06 · 真搜索接线：首次成功搜索后这一批至少一件作物；补件进同一个收获盒、不加搜索次数；深搜与读档不重发")
	var r := _run()
	var n := _search_node(r)
	t.not_null(n, "有搜索点")
	if n == null:
		return
	var s := _session(r, n)
	var res := s.search()
	var done_before := s.searches_done
	var out := F.apply(s, r, res)
	t.check(out["status"] == F.NATURAL or out["status"] == F.GRANTED, "首次成功搜索有结果（%s）" % out["status"])
	t.check(_crops_in(s) >= 1, "收获盒里至少一件作物")
	t.eq(s.searches_done, done_before, "不加搜索次数")
	if out["status"] == F.GRANTED:
		t.check(res["found"].has(out["grant"]) and s.found.has(out["grant"]), "补件并入本批 found")
		t.check(s.last_new.any(func(i: ItemInstance) -> bool: return i.def.id == out["grant"]), "补件在本次新出的实物里")
	var crops_after := _crops_in(s)
	if s.can_search():
		var res2 := s.search()
		t.eq(F.apply(s, r, res2)["status"], F.ALREADY, "同点深搜：不再发")
	t.check(_crops_in(s) >= crops_after, "深搜不减作物")
	var loaded := Ledger._reload(r)
	t.check(loaded.map.layout_meta.has(F.KEY), "账本随地图存读")
	var s2 := _session(loaded, loaded.map.nodes[n.id], 99)
	t.eq(F.apply(s2, loaded, s2.search())["status"], F.ALREADY, "读档后同点：不再发")
	loaded.dispose()
	var m := _search_node(r, [n.id])
	if m != null:
		var s3 := _session(r, m, 11)
		var o3 := F.apply(s3, r, s3.search())
		t.check(o3["status"] == F.NATURAL or o3["status"] == F.GRANTED, "另一个点各算一次（%s）" % o3["status"])
	r.dispose()


static func run_apply_interrupt(t: TestCase) -> void:
	t.begin("ROLE-06 · 首搜遇敌中断：不发、不消耗保底；同点还能搜时首次成功再发")
	var r := _run()
	var n := _search_node(r)
	if n == null:
		t.check(false, "有搜索点")
		return
	n.content["search_curve"] = [1.0, 0.0]
	var s := _session(r, n)
	s.encounter_builder = func() -> Dictionary: return {"enemy": "construct"}
	var res := s.search()
	t.check(not res["encounter"].is_empty(), "【构造】第一次遇敌")
	t.eq(F.apply(s, r, res)["status"], F.INTERRUPTED, "中断：不发")
	t.check(not (r.map.layout_meta.get(F.KEY, {}) as Dictionary).has(str(n.id)), "不记账")
	t.eq(_crops_in(s), 0, "收获盒里没有补件")
	var s2 := _session(r, n, 21)
	s2.searches_done = 1     # 同点回来接着搜（第二次曲线为 0）
	var res2 := s2.search()
	var o2 := F.apply(s2, r, res2)
	t.check(o2["status"] == F.NATURAL or o2["status"] == F.GRANTED, "之后首次成功搜索才发（%s）" % o2["status"])
	t.check(_crops_in(s2) >= 1, "这一批有作物")
	r.dispose()


static func run_apply_not_gardener(t: TestCase) -> void:
	t.begin("ROLE-06 · 非园丁真搜索：不补、不记账；园丁已有作物的那一批不补")
	var r := _run(&"marcus")
	var n := _search_node(r)
	var s := _session(r, n)
	var before := s.haul_box.items().size()
	var res := s.search()
	var got_n: int = s.haul_box.items().size()
	t.eq(F.apply(s, r, res)["status"], F.NOT_GARDENER, "非园丁")
	t.eq(s.haul_box.items().size(), got_n, "收获盒不变")
	t.check(not (r.map.layout_meta.get(F.KEY, {}) as Dictionary).has(str(n.id)), "不记账")
	t.check(got_n >= before, "正常掉落照旧")
	r.dispose()
	var g := _run()
	var hits := 0
	var tried := 0
	var ids := g.map.nodes.keys()
	ids.sort()
	for nid in ids:
		var gn: MapNode = g.map.nodes[nid]
		if hits > 0 or NodeEvents.effective_type(gn) != &"search":
			continue
		for sd in range(1, 120):
			gn.content.erase("searches")     # 每个种子当作第一次来这个点
			var gs := _session(g, gn, sd)
			var gres := gs.search()
			tried += 1
			if gres.is_empty() or not (gres["encounter"] as Dictionary).is_empty():
				continue
			if gres["found"].any(func(id) -> bool: return F.is_crop(g.items, StringName(String(id)))):
				g.map.layout_meta.erase(F.KEY)
				var size_before: int = gs.haul_box.items().size()
				t.eq(F.apply(gs, g, gres)["status"], F.NATURAL, "节点 %d 种子 %d：本批已有作物 → 不补" % [nid, sd])
				t.eq(gs.haul_box.items().size(), size_before, "收获盒不加")
				hits += 1
				break
	t.check(hits == 1, "找到一批自然带作物的样本（试了 %d 批）" % tried)
	g.dispose()


static func run_walk_every_node(t: TestCase) -> void:
	t.begin("ROLE-06 · 六个种子的局，每个搜索点首次成功搜索：每批 ≥1 件作物；统计自然 / 补发与补件分组")
	var natural := 0
	var granted := 0
	var interrupted := 0
	var groups := {}
	var bad := 0
	for seed_ in range(1, 7):
		var r := Preview._run(Base._content(), seed_)
		if r == null:
			continue
		r.character_id = &"gardener"
		var ids := r.map.nodes.keys()
		ids.sort()
		for nid in ids:
			var n: MapNode = r.map.nodes[nid]
			if NodeEvents.effective_type(n) != &"search":
				continue
			var s := _session(r, n, seed_ * 1000 + int(nid))
			s.encounter_builder = func() -> Dictionary: return {"enemy": "x"}
			while s.can_search():
				var res := s.search()
				var o := F.apply(s, r, res)
				if o["status"] == F.INTERRUPTED:
					interrupted += 1
					s = _session(r, n, seed_ * 7919 + int(nid) + interrupted)     # 遇敌后回来重搜（新会话接着 searches）
					s.searches_done = int(n.content.get("searches", 0))
					continue
				if o["status"] == F.NATURAL:
					natural += 1
				elif o["status"] == F.GRANTED:
					granted += 1
					var g := F._group(o["grant"])
					groups[g] = int(groups.get(g, 0)) + 1
				if _crops_in(s) < 1:
					bad += 1
				break
		r.dispose()
	t.eq(bad, 0, "每个首次成功批次都有作物")
	t.check(natural + granted > 20, "首次成功搜索 %d 批：自然 %d、补发 %d；遇敌中断 %d 次；补件分组 %s" % [natural + granted, natural, granted, interrupted, str(groups)])
