## MOD-06 A1：键表、冻结配置、规则副本、开局前拒绝、四段策略与原版逐项对照（真实章节 + 手搭小图）。
extends RefCounted

const FREE := "free_mode"
const SLICE := "slice_ruins"
const SEED := 7


static func _content() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	return {"items": items, "enemies": enemies, "sets": sets}


static func _chapter(id: String) -> ChapterDef:
	return load(ContentPaths.asset_file("chapters", id)) as ChapterDef


static func _cfg(raw: Dictionary) -> Mod06Config:
	return Mod06Config.from(raw)


static func _base(c: Dictionary, chapter: ChapterDef, args: Dictionary = {}) -> RunState:
	var inputs: Dictionary = args.get("module_inputs", {})
	return RunState.start(chapter, SEED, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName],
		null, [], args.get("difficulty", null), {}, &"", inputs)


static func _cand(c: Dictionary, chapter: ChapterDef, raw: Dictionary, args: Dictionary = {}) -> Dictionary:
	return Mod06Run.start(chapter, SEED, c.items, c.enemies, c.sets, _cfg(raw), args)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-06 键表与冻结配置：默认全开、旧键迁移、独立键优先、错误配置沿用基线、依赖不暗开、未知键保留")
	var all := _cfg({})
	t.eq(all.disabled().size(), 0, "空配置 = 全开")
	t.eq(Mod06Keys.ORDER.size(), 15, "15 个键")
	for key in Mod06Keys.ORDER:
		for dep in Mod06Keys.deps_of(key):
			t.check(Mod06Keys.ORDER.find(dep) < Mod06Keys.ORDER.find(key), "%s 的依赖排在它前面" % key)
	var raw := {"countdown": false, "hunters": "false", "map.erosion": false, "erosion": true, "map.chest": 0, "wear": false, "zzz": 3}
	var cfg := _cfg(raw)
	raw.clear()
	t.check(not cfg.on(Mod06Keys.COUNTDOWN) and cfg.query(Mod06Keys.COUNTDOWN).source == "legacy:countdown", "旧键 countdown 迁移到 map.countdown")
	t.eq(cfg.query(Mod06Keys.BUDGET).reason, "requires:map.countdown", "预算依赖倒计时：关倒计时预算随之停，原因写明")
	t.check(bool(cfg.query(Mod06Keys.BUDGET).configured), "预算自身配置仍是开（不改写配置值）")
	t.check(not cfg.on(Mod06Keys.HUNTERS), "旧键非布尔按宿主旧含义算关")
	t.check(not cfg.on(Mod06Keys.EROSION), "独立键优先于旧键")
	t.check(cfg.on(Mod06Keys.CHEST) and bool(cfg.query(Mod06Keys.CHEST).invalid), "独立键非布尔 = 错误配置，不启用新候选（宝箱照开）")
	t.eq(cfg.unknown, {"wear": false, "zzz": 3}, "其他模块与未知键原样保留")
	t.check(cfg.on(Mod06Keys.SEARCH), "冻结后外部字典清空不影响")
	t.eq(cfg.legacy_switches({"wear": false}), {"wear": false, "countdown": false, "hunters": false, "erosion": false}, "回写宿主旧开关只动有旧键的三项")
	var s := _cfg({"map.search": false})
	for key in [Mod06Keys.RARE, Mod06Keys.RESOURCE_MERGE, Mod06Keys.SEARCH_RISK]:
		t.eq(s.query(key).reason, "requires:map.search", "关搜索 → %s 停" % key)
	t.check(s.on(Mod06Keys.CHEST) and s.on(Mod06Keys.EVENTS), "关搜索不连累无关项")
	t.eq(_cfg({"map.events": false}).query(Mod06Keys.TRIALS).reason, "requires:map.events", "关事件 → 试炼停")
	var back := Mod06Config.from_dict(cfg.to_dict())
	t.eq(back.to_dict(), cfg.to_dict(), "快照读回一致")
	t.eq(Mod06Config.from_dict(back.to_dict()).to_dict(), cfg.to_dict(), "读回两次仍一致")
	t.eq(_cfg({}).query(&"map.nope").reason, "unknown", "查未登记的键给原因")
	t.eq(Mod06Keys.key_of_type(&"chest"), Mod06Keys.CHEST, "类型 → 键")
	t.eq(Mod06Keys.key_of_type(&"battle"), &"", "基础敌人不归任何键")


static func run_rules_view(t: TestCase) -> void:
	t.begin("MOD-06 规则副本：随机点不揭成关掉的类型、搜索风险曲线归零但长度不变、精英箱稀有度 -1、原资源不动")
	var rules := ContentPaths.load_asset("node_rules", "standard") as NodeRules
	var orig_w := rules.random_weights.duplicate()
	var cfg := _cfg({"map.shop": false, "map.search_risk": false, "map.events": false, "map.chest": false})
	var v := Mod06RulesView.node_rules(rules, cfg)
	t.check(not v.random_weights.has("shop") and not v.random_weights.has(&"shop"), "随机权重去掉商店")
	t.check(not v.random_weights.has("event") and not v.random_weights.has(&"event"), "随机权重去掉事件")
	t.check(v.random_weights.has("battle") or v.random_weights.has(&"battle"), "战斗保留")
	t.eq(rules.random_weights, orig_w, "共用规则不动")
	t.eq(v.search.encounter_curve.size(), rules.search.encounter_curve.size(), "曲线长度不变（每搜一掷照旧）")
	t.check(v.search.encounter_curve.all(func(p: float) -> bool: return p == 0.0), "遭遇概率全 0")
	t.check(rules.search.encounter_curve.any(func(p: float) -> bool: return p > 0.0), "原曲线不动")
	t.check(v.events_by_type.is_empty() and v.event_groups.is_empty(), "关事件不配事件")
	t.is_null(v.chest, "关箱无箱规则")
	var dr := DropRule.new()
	dr.elite_rarity = 3
	t.eq(Mod06RulesView.drop_rule(dr, _cfg({"map.elite_chest": false})).elite_rarity, -1, "关精英箱")
	t.eq(dr.elite_rarity, 3, "原掉落规则不动")
	t.check(Mod06RulesView.drop_rule(dr, _cfg({})) == dr, "开着原样返回")
	var c := _content()
	var on := ContentPaths.load_asset("node_rules", "standard") as NodeRules
	var node := MapNode.new()
	node.content_seed = 4242
	var a := SearchSession.new(node, on.search, c.items, _rng(9))
	var b := SearchSession.new(node, v.search, c.items, _rng(9))
	a.encounter_builder = func() -> Dictionary: return {"enemy": "x"}
	b.encounter_builder = func() -> Dictionary: return {"enemy": "x"}
	var same := true
	var met_b := false
	var n := 0
	while a.can_search() and b.can_search():
		var ra := a.search()
		var rb := b.search()
		n += 1
		met_b = met_b or not (rb.get("encounter", {}) as Dictionary).is_empty()
		if (ra.get("encounter", {}) as Dictionary).is_empty():
			same = same and ra.get("found") == rb.get("found")
		else:
			break
	t.check(n > 0 and same, "没遇敌的那几次翻到的完全一样（%d 次）" % n)
	t.check(not met_b, "关风险不遇敌")


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func _line(ids: Array) -> MapGraph:
	var g := MapGraph.new()
	for i in ids.size():
		var n := MapNode.new()
		n.id = i
		n.type = StringName(ids[i])
		g.add_node(n)
	for i in ids.size() - 1:
		g.connect_nodes(i, i + 1)
	g.entry_ids = [0] as Array[int]
	return g


static func run_must_pass(t: TestCase) -> void:
	t.begin("MOD-06 开局前拒绝：预设图必经点无合法替代时拒绝组合；有绕路或生成图不拒绝")
	var g := _line(["spawn", "chest", "extract"])
	t.check(Mod06Check.must_pass(g, 1), "唯一通路上的宝箱是必经点")
	var n := MapNode.new()
	n.id = 3
	n.type = &"battle"
	g.add_node(n)
	g.connect_nodes(0, 3)
	g.connect_nodes(3, 2)
	t.check(not Mod06Check.must_pass(g, 1), "有绕路就不是")
	t.check(not Mod06Check.must_pass(g, 0), "出生点本身不算")
	var slice := _chapter(SLICE)
	var free := _chapter(FREE)
	for key in [&"map.shop", &"map.search", &"map.events", &"map.chest"]:
		var cfg := _cfg({String(key): false})
		var r := Mod06Check.refuse(Mod06Run.chapter_for(slice, cfg), cfg, SEED)
		var g2 := slice.map_source.resolve(SEED)
		var expect: Array = []
		for id in g2.node_ids():
			if Mod06Keys.key_of_type(g2.get_node(id).type) == key and Mod06Check.must_pass(g2, id):
				expect.append(id)
		t.eq(r.map(func(x: Dictionary) -> int: return int(x["id"])), expect, "预设图关 %s：拒绝点号与独立计算一致 %s" % [key, str(expect)])
		t.eq(Mod06Check.refuse(free, cfg, SEED), [], "生成图关 %s 不拒绝" % key)
	var c := _content()
	var cfg2 := _cfg({"map.shop": false})
	var res := Mod06Run.start(_line_chapter(), SEED, c.items, c.enemies, c.sets, _cfg({"map.chest": false}))
	t.is_null(res.run, "必经宝箱 + 关箱：开局前拒绝，不开局")
	t.eq((res.rejected as Array).size(), 1, "拒绝原因给出点号与键")
	if not (res.rejected as Array).is_empty():
		t.eq(res.rejected[0].key, "map.chest", "拒绝的键")
	t.not_null(Mod06Run.start(_line_chapter(), SEED, c.items, c.enemies, c.sets, cfg2).run, "同图关无关项照开")


## 手搭一张预设图章节：出生点 → 宝箱 → 撤离（写进临时文件）
static func _line_chapter() -> ChapterDef:
	var g := _line(["spawn", "chest", "extract"])
	g.goal_ids = [2] as Array[int]
	var path := "user://mod06_line.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(g.to_dict()))
	f.close()
	var ch := (_chapter(SLICE)).duplicate(false) as ChapterDef
	var src := MapSource.new()
	src.mode = MapSource.Mode.PRESET
	src.preset_path = path
	ch.map_source = src
	ch.auto_spawn = false
	return ch


static func run_default_equivalence(t: TestCase) -> void:
	t.begin("MOD-06 全开候选与原版同种子逐点一致（生成图 free_mode + 预设图 slice_ruins）")
	var c := _content()
	for id in [FREE, SLICE]:
		var ch := _chapter(id)
		var base := _base(c, ch)
		var cand := _cand(c, ch, {})
		t.not_null(base, "%s 原版开局" % id)
		t.not_null(cand.run, "%s 候选开局" % id)
		if base == null or cand.run == null:
			continue
		var a := base.map.to_dict()
		var b := (cand.run as RunState).map.to_dict()
		t.eq(b, a, "%s 全开：图逐点一致" % id)
		t.eq((cand.report.build as Array).size(), 0, "%s 全开：建图前没改点" % id)
		t.eq(cand.report.removed, {}, "%s 全开：收尾没去掉东西" % id)
		t.eq(Mod06Actions.clock(cand.run), Mod06Actions.clock(base), "%s 全开：耗时一段一致" % id)
