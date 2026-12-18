## MOD-123：普通与精英宝箱的开箱交接 —— 同图双箱、单关普通或精英箱、缺表、已有搜索会话、开箱后存读、重复回调
extends RefCounted

const SEED := 7


static func _content() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var ch := load(ContentPaths.asset_file("chapters", "free_mode")) as ChapterDef
	return {"items": items, "enemies": enemies, "sets": sets, "defs": EventPlacer.load_all(),
		"who": load(ContentPaths.asset_file("characters", "marcus")) as CharacterDef, "ch": ch, "table": Mod123Run.table_of_chapter(ch)}


static func _start(c: Dictionary, raw: Dictionary = {}, with_table: bool = true) -> Mod123Run:
	var cfg := Mod06Config.from(raw)
	var res := Mod06Run.start(c["ch"], SEED, c["items"], c["enemies"], c["sets"], cfg, {"character": c["who"]})
	var run: RunState = res["run"]
	if run == null:
		return null
	run.event_defs = c["defs"]
	run.events.pause_before_battle = true
	run.pick_spawn(run.map.entry_ids[0])
	return Mod123Run.attach(run, cfg, c["table"] if with_table else null)


## 第 [param nth] 个普通搜索点改成宝箱点（同一颗种子每次改的是同一个点；测试里改图，原 _arrive_chest 也认）
static func _chest(m: Mod123Run, nth: int) -> MapNode:
	var k := 0
	for id in m.run.map.node_ids():
		var n := m.run.map.get_node(id)
		if (n.type == &"search" or n.type == &"chest") and not n.content.has("search_finds") and not n.content.has("search_kind"):
			if k == nth:
				n.type = &"chest"
				return n
			k += 1
	return null


## 精英遗留箱：按原 place_elite 放（档 3、必出 knife、多给 bonus），点记用过（打赢后的样子）
static func _elite(m: Mod123Run, nth: int, prize: StringName = &"knife", bonus: StringName = &"") -> MapNode:
	var k := 0
	for id in m.run.map.node_ids():
		var n := m.run.map.get_node(id)
		if n.type == &"battle" and ChestPlacer.chest_of(n).is_empty():
			if k == nth:
				n.type = &"elite"
				n.state = MapNode.State.VISITED
				ChestPlacer.place_elite(n, 3, &"ruins", prize, bonus)
				return n
			k += 1
	return null


static func _open(m: Mod123Run, rid: String, node: MapNode) -> Dictionary:
	return m.open(rid, node, m.look(node)["ticket"])


static func _reload(m: Mod123Run, c: Dictionary, raw: Dictionary = {}) -> Mod123Run:
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.save()))
	var cfg := Mod06Config.from(raw)
	var back := Mod123Run.load_from(d, c["ch"], c["items"], c["enemies"], c["sets"], c["defs"], cfg, cfg.to_dict(), c["table"])
	if back != null:
		back.run.events.pause_before_battle = true
	return back


static func run_look_read_only(t: TestCase) -> void:
	t.begin("MOD-123 预查只读：不写点、不掷随机数；预报的档与开箱后的档一致，件数落在预报范围")
	var c := _content()
	t.not_null(c["table"], "本章有宝箱表")
	var m := _start(c)
	var a := _chest(m, 0)
	t.not_null(a, "有点可改宝箱")
	if a == null:
		return
	var before := JSON.stringify(a.content)
	var lk := m.look(a)
	t.eq(JSON.stringify(a.content), before, "预查后点内容不变（没定档也不写）")
	t.eq(String(lk["kind"]), Mod123Chest.NORMAL, "普通箱")
	t.eq(String(lk["why"]), "", "能开")
	t.check(not bool(lk["rarity_fixed"]) and int(lk["rarity"]) >= 0, "档是预报的 %d" % int(lk["rarity"]))
	var r := _open(m, "o1", a)
	t.check(bool(r["ok"]), "开箱：%s" % str(r.get("why", "")))
	t.eq(int(r["rarity"]), int(lk["rarity"]), "开箱后的档 = 预报")
	var span: Array = lk["range"]
	t.check(int(r["n"]) >= int(span[0]) and int(r["n"]) <= int(span[1]), "件数 %d 在 %s" % [int(r["n"]), str(span)])
	t.check(ChestPlacer.is_opened(a), "箱标记 opened")


static func run_two_chests(t: TestCase) -> void:
	t.begin("MOD-123 同图双箱：两箱各按自己的种子出，先开哪个都不改另一个的收获；UID 不重")
	var c := _content()
	var m1 := _start(c)
	var a1 := _chest(m1, 0)
	var b1 := _chest(m1, 1)
	var ra := _open(m1, "a", a1)
	m1.close("ca")
	var rb := _open(m1, "b", b1)
	var m2 := _start(c)
	var a2 := _chest(m2, 0)
	var b2 := _chest(m2, 1)
	var rb2 := _open(m2, "b", b2)
	m2.close("cb")
	var ra2 := _open(m2, "a", a2)
	t.check(bool(ra["ok"]) and bool(rb["ok"]) and bool(ra2["ok"]) and bool(rb2["ok"]), "四次开箱都成")
	t.eq(ra["found"], ra2["found"], "A 箱：先开后开收获一样")
	t.eq(rb["found"], rb2["found"], "B 箱：先开后开收获一样")
	var all: Array = (ra["uids"] as Array) + (rb["uids"] as Array)
	var seen := {}
	for u in all:
		seen[u] = true
	t.eq(seen.size(), all.size(), "两箱 UID 不重")
	t.eq(_open(m1, "a-again", a1)["why"], Mod123Chest.WHY_OPENED, "开过的再开：opened")


static func run_elite(t: TestCase) -> void:
	t.begin("MOD-123 精英遗留箱：必出件与多给件都在、随机件数按精英小表、点用过也能开；必出件认不出 = 明确拒绝")
	var c := _content()
	var m := _start(c)
	var e := _elite(m, 0, &"knife", &"cleaver")
	t.not_null(e, "放下精英箱")
	if e == null:
		return
	var lk := m.look(e)
	t.eq(String(lk["kind"]), Mod123Chest.ELITE, "精英箱")
	t.check(bool(lk["rarity_fixed"]) and int(lk["rarity"]) == 3, "档 3（放下时定的）")
	var r := _open(m, "e1", e)
	t.check(bool(r["ok"]), "开箱：%s" % str(r.get("why", "")))
	t.eq(r["fixed"], ["knife", "cleaver"], "必出件 + 多给件")
	var span: Array = lk["range"]
	var rnd: int = int(r["n"]) - 2
	t.check(rnd >= int(span[0]) and rnd <= int(span[1]), "随机 %d 件在精英小表 %s" % [rnd, str(span)])
	var m2 := _start(c)
	var e2 := _elite(m2, 0, &"zz_nobody")
	t.eq(String(m2.look(e2)["why"]), Mod123Chest.WHY_NO_PRIZE, "必出件认不出：no_prize")
	t.eq(String(_open(m2, "e2", e2).get("why", "")), Mod123Chest.WHY_NO_PRIZE, "开也拒")
	t.check(not ChestPlacer.is_opened(e2), "箱没动")


static func run_single_off(t: TestCase) -> void:
	t.begin("MOD-123 单关：关普通箱不禁精英箱（垫本章原表，收获同全开）；关精英箱不禁普通箱；关普通搜索不误禁独立箱；坏值只停本项")
	var c := _content()
	var on := _start(c)
	var e_on := _elite(on, 0)
	var r_on := _open(on, "e", e_on)
	var off := _start(c, {"map.chest": false})
	t.is_null(off.run.events.rules.chest, "关普通箱：规则副本上没有宝箱表")
	var e_off := _elite(off, 0)
	var r_off := _open(off, "e", e_off)
	t.check(bool(r_off["ok"]), "关普通箱：精英箱照开（%s）" % str(r_off.get("why", "")))
	t.eq(r_off["found"], r_on["found"], "关普通箱：精英箱收获与全开相同（用本章原表，不落默认表）")
	t.is_null(off.run.events.rules.chest, "开完副本上的表照旧为空")
	var nc := _chest(off, 0)
	t.eq(String(off.look(nc)["why"]), Mod123Chest.WHY_OFF_NORMAL, "关普通箱：普通箱拒")
	var off_e := _start(c, {"map.elite_chest": false})
	var e3 := _elite(off_e, 0)
	t.eq(String(off_e.look(e3)["why"]), Mod123Chest.WHY_OFF_ELITE, "关精英箱：精英箱拒")
	t.check(bool(_open(off_e, "n", _chest(off_e, 0))["ok"]), "关精英箱：普通箱照开")
	var off_s := _start(c, {"map.search": false})
	var n_s := _chest(off_s, 0)
	var r_s := _open(off_s, "n", n_s)
	t.check(bool(r_s["ok"]), "关普通搜索：普通箱照开（%s）" % str(r_s.get("why", "")))
	var inv := _start(c, {"map.chest": "yes"})
	t.eq(String(inv.look(_chest(inv, 0))["why"]), Mod123Chest.WHY_INVALID, "map.chest 坏值：普通箱停")
	t.check(bool(_open(inv, "e", _elite(inv, 0))["ok"]), "map.chest 坏值：精英箱照开")


static func run_missing(t: TestCase) -> void:
	t.begin("MOD-123 缺表：关普通箱又没给本章原表、缺搜索规则，都明确拒绝，箱不动")
	var c := _content()
	var off := _start(c, {"map.chest": false}, false)
	var e := _elite(off, 0)
	t.eq(String(off.look(e)["why"]), Mod123Chest.WHY_NO_TABLE, "没表：no_table（不落默认表）")
	t.check(not ChestPlacer.is_opened(e), "箱没动")
	var m := _start(c)
	var a := _chest(m, 0)
	var rules := m.run.events.rules.duplicate(false) as NodeRules
	rules.search = null
	m.run.events.rules = rules
	t.eq(String(m.look(a)["why"]), Mod123Chest.WHY_NO_SEARCH, "缺搜索规则：no_search_rules")
	t.eq(String(m.look(null)["why"]), Mod123Chest.WHY_NODE, "没点：no_node")
	var plain := _start(c)
	var pn: MapNode = null
	for id in plain.run.map.node_ids():
		if plain.run.map.get_node(id).type == &"rest":
			pn = plain.run.map.get_node(id)
			break
	if pn != null:
		t.eq(String(plain.look(pn)["why"]), Mod123Chest.WHY_NOT_CHEST, "不是箱：not_chest")
	else:
		t.eq(String(plain.look(plain.run.map.get_node(plain.run.map.entry_ids[0]))["why"]), Mod123Chest.WHY_NOT_CHEST, "不是箱：not_chest")


static func run_busy(t: TestCase) -> void:
	t.begin("MOD-123 已有搜索会话：开箱拒 busy，箱不动、会话不动；会话收掉后能开")
	var c := _content()
	var m := _start(c)
	var a := _chest(m, 0)
	var s_node := _chest(m, 1)
	s_node.type = &"search"
	m.run.events.handle(s_node)
	m.run.events.choose(0)
	var s := m.run.events.current_search
	t.check(s != null and s.kind == SearchSession.KIND_SEARCH, "开着普通搜索")
	var lk := m.look(a)
	t.eq(String(lk["why"]), Mod123Chest.WHY_BUSY, "busy")
	t.eq(String(m.open("x", a, lk["ticket"]).get("why", "")), Mod123Chest.WHY_BUSY, "开也拒")
	t.check(not ChestPlacer.is_opened(a) and m.run.events.current_search == s, "箱、会话都没动")
	m.run.events.pause_search()
	m.run.events.choose(1)
	t.is_null(m.run.events.current_search, "会话收掉")
	t.check(bool(_open(m, "y", a)["ok"]), "然后能开")


static func run_twice(t: TestCase) -> void:
	t.begin("MOD-123 重复回调：开箱同号两次只开一次；关屏同号两次只关一次；旧凭据拒")
	var c := _content()
	var m := _start(c)
	var a := _chest(m, 0)
	var tk: Dictionary = m.look(a)["ticket"]
	var r1 := m.open("o", a, tk)
	var rng1 := str(m.run.events.current_search.rng.state)
	var r2 := m.open("o", a, tk)
	t.check(bool(r1["ok"]) and bool(r2.get("replay", false)), "第二次回放")
	t.eq(r2["uids"], r1["uids"], "回放同一份收获")
	t.eq(str(m.run.events.current_search.rng.state), rng1, "随机位置没动")
	t.eq(String(m.open("o2", a, tk).get("why", "")), Mod123Chest.WHY_OPENED, "换号再开：opened（不补抽）")
	var b := _chest(m, 1)
	var stale_tk: Dictionary = m.look(b)["ticket"]
	var c1 := m.close("c")
	var c2 := m.close("c")
	t.check(bool(c1["ok"]) and bool(c2.get("replay", false)), "关屏同号回放")
	t.check(a.is_visited(), "点用过")
	stale_tk["rarity"] = int(stale_tk["rarity"]) + 1
	t.eq(String(m.open("s", b, stale_tk).get("why", "")), Mod123Chest.WHY_STALE, "凭据对不上：stale")


static func run_save_load(t: TestCase) -> void:
	t.begin("MOD-123 开箱后存读：第一次生成的收获接回原会话（UID、物品、随机位置原样），不重开、不补抽；关屏后与连续一致；两轮存读")
	var c := _content()
	for which in ["normal", "elite"]:
		var a := _start(c)
		var na := _chest(a, 0) if which == "normal" else _elite(a, 0, &"knife", &"cleaver")
		var ra := _open(a, "o", na)
		var sa := a.run.events.current_search
		var rng_a := str(sa.rng.state)
		var back := _reload(_reload(a, c), c)
		t.check(bool(back.restored.get("ok", false)), "%s：两轮存读后接回（%s）" % [which, str(back.restored.get("why", ""))])
		var sb := back.run.events.current_search
		if sb == null:
			continue
		t.eq(Mod123Chest.uids_of(sb.haul()), ra["uids"], "%s：UID 原样" % which)
		var found: Array = []
		for id in sb.found:
			found.append(String(id))
		t.eq(found, ra["found"], "%s：物品原样" % which)
		t.eq(str(sb.rng.state), rng_a, "%s：随机位置原样" % which)
		t.check(sb.kind == SearchSession.KIND_CHEST and not sb.can_search(), "%s：宝箱会话、不能再搜" % which)
		t.check(back.run.pending_loot == null or back.run.pending_loot.item_count() == 0, "%s：收获没重复进待拾取" % which)
		var nb := back.run.map.get_node(na.id)
		t.eq(String(back.look(nb)["why"]), Mod123Chest.WHY_OPENED, "%s：读回来不能重开" % which)
		t.check(not back.run.events.open_chest(nb), "%s：原入口也不开" % which)
		var replay := back.open("o", nb, {})
		t.check(bool(replay.get("replay", false)) and replay["uids"] == ra["uids"], "%s：存读后同号回放" % which)
		a.close("c")
		back.close("c")
		t.eq([nb.is_visited(), back.run.events.searches_closed], [na.is_visited(), a.run.events.searches_closed], "%s：关屏后点与总账与连续一致" % which)
		var loot_a := a.run.pending_loot.item_count() if a.run.pending_loot != null else 0
		var loot_b := back.run.pending_loot.item_count() if back.run.pending_loot != null else 0
		t.eq(loot_b, loot_a, "%s：关屏后收获去向与连续一致（待拾取 %d 件）" % [which, loot_a])


static func run_original_contrast(t: TestCase) -> void:
	t.begin("MOD-123 对照原流程：开箱后原样存读，收获进待拾取、会话没了；改过的快照拒收并照原流程交出")
	var c := _content()
	var a := _start(c)
	var na := _chest(a, 0)
	var ra := _open(a, "o", na)
	var plain := RunState.from_dict(JSON.parse_string(JSON.stringify(a.run.to_dict())), c["ch"], c["items"], c["enemies"], c["sets"])
	t.is_null(plain.events.current_search, "原流程：会话没了")
	t.check(plain.pending_loot != null and plain.pending_loot.item_count() == (ra["uids"] as Array).size(), "原流程：收获进待拾取")
	t.check(not plain.events.open_chest(plain.map.get_node(na.id)), "原流程：也不重开")
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.save()))
	d["mod123"]["snap"]["rarity"] = 5
	var cfg := Mod06Config.from({})
	var bad := Mod123Run.load_from(d, c["ch"], c["items"], c["enemies"], c["sets"], c["defs"], cfg, cfg.to_dict(), c["table"])
	t.eq(String(bad.restored.get("why", "")), Mod123Chest.WHY_BAD, "改过的快照：bad_snapshot")
	t.eq(String(bad.restored.get("fallback", "")), "pending_loot", "照原流程进待拾取")
	t.check(bad.run.pending_loot != null and bad.run.pending_loot.item_count() == (ra["uids"] as Array).size(), "一件不丢")


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-123 没有本层那一份的旧档：照原流程读（收获进待拾取），不报错")
	var c := _content()
	var a := _start(c)
	var na := _chest(a, 0)
	var ra := _open(a, "o", na)
	var d: Dictionary = JSON.parse_string(JSON.stringify({"run": a.run.to_dict()}))
	var cfg := Mod06Config.from({})
	var back := Mod123Run.load_from(d, c["ch"], c["items"], c["enemies"], c["sets"], c["defs"], cfg, cfg.to_dict(), c["table"])
	t.not_null(back, "读得回来")
	t.eq(String(back.restored.get("why", "")), Mod123Chest.WHY_NONE, "没有快照：none")
	t.eq(back.book, {}, "没有回执")
	t.check(back.run.pending_loot != null and back.run.pending_loot.item_count() == (ra["uids"] as Array).size(), "收获照原流程进待拾取")
