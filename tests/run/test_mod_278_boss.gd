extends RefCounted
## MOD-278：强化首领的称号、持物与保底清单。真实章节 + 进阶十：拿掉映射开一局当「新图」，服务与原 DifficultyMap.upgrade_bosses 在两份副本上逐点对照；
## 再与真进阶十开局的首领比；有映射、未映射、非核心、缺物品定义、空标题、已有保底；重试、读回不重复追加（原入口对照会重复）。

const K := preload("res://core/run/mod_278/mod278_keys.gd")
const M := preload("res://core/run/mod_278/mod278_boss.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const STOCK := "brass_gear"


static func _ten() -> DifficultyDef:
	for d in GameFlow.load_difficulties():
		if (d as DifficultyDef).level == 10:
			return d
	return null


static func _clone(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))


static func _dump(g: MapGraph) -> String:
	return JSON.stringify(g.to_dict())


static func _cores(g: MapGraph) -> Array[int]:
	var out: Array[int] = []
	for id in g.node_ids():
		var n := g.get_node(id)
		if n.type == &"core" and EnemyKit.has_enemy(n.content):
			out.append(id)
	return out


## 与进阶十同一份难度，只拿掉首领映射 → 开局后首领没被处理过的「新图」
static func _fresh(c: TestSupport.Content, ten: DifficultyDef, seed_: int = 5) -> RunState:
	var bare: DifficultyDef = ten.duplicate()
	bare.boss_upgrades = {}
	return RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], bare)


## 进阶十的映射，物品换成库里有的一件（原数据里的两件还没有定义，见记录）
static func _stocked(ten: DifficultyDef) -> DifficultyDef:
	var ups := {}
	for k in ten.boss_upgrades:
		var d: Dictionary = (ten.boss_upgrades[k] as Dictionary).duplicate(true)
		d["item"] = STOCK
		ups[k] = d
	return _with(ten, ups)


static func _with(ten: DifficultyDef, ups: Dictionary) -> DifficultyDef:
	var d: DifficultyDef = ten.duplicate()
	d.boss_upgrades = ups
	return d


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-278 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: "on"}) == {"on": false, "why": "bad_value"}, "字符串：只停这一项")
	t.check(M.apply(MapGraph.new(), null, null, {K.KEY: false}) == {"on": false, "why": "set"}, "关了只给开关结果")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-278 · 真图：服务与原入口在新图副本上逐点相同；与真进阶十开局的首领称号、持物、保底一致")
	var c := NodeScreens._content()
	var ten := _ten()
	t.not_null(ten, "进阶十在")
	if ten == null:
		return
	var checked := 0
	var bad := 0
	var real_bad := 0
	var missing := 0
	for k in ten.boss_upgrades:
		if c.items.get_def(StringName(String(ten.boss_upgrades[k].get("item", "")))) == null:
			missing += 1
	t.eq(missing, ten.boss_upgrades.size(), "原数据：进阶十映射的 %d 件多带物品都还没有物品定义（只会写称号）" % missing)
	for seed_ in [5, 11, 23]:
		var fresh := _fresh(c, ten, seed_)
		for dd in [ten, _stocked(ten)]:
			var a := _clone(fresh.map)
			var b := _clone(fresh.map)
			var before := _dump(a)
			var p := M.plan(a, dd, c.items)
			if _dump(a) != before:
				bad += 1
			var r := M.apply(a, dd, c.items)
			var n_orig := DifficultyMap.upgrade_bosses(b, dd, c.items)
			if int(r["count"]) != n_orig or int(p["will_upgrade"]) != n_orig or n_orig == 0 or _dump(a) != _dump(b) or before == _dump(a):
				bad += 1
		var up_map := _clone(fresh.map)
		M.apply(up_map, ten, c.items)
		var real := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], ten)
		for id in _cores(up_map):
			checked += 1
			var mine := up_map.get_node(id).content
			var theirs := real.map.get_node(id).content
			if String(mine.get("title", "")) != String(theirs.get("title", "")) or M._ids(mine.get("items", [])) != M._ids(theirs.get("items", [])) or JSON.stringify(mine.get("guaranteed_drops", [])) != JSON.stringify(theirs.get("guaranteed_drops", [])) or bool(mine.get("upgraded", false)) != bool(theirs.get("upgraded", false)):
				real_bad += 1
	t.eq(bad, 0, "3 个种子 × 原数据 / 换成有定义的物品：计划不改图、应用后与原入口整图相同、计数相同")
	t.check(checked > 0, "核对了 %d 名首领" % checked)
	t.eq(real_bad, 0, "与真进阶十开局逐名相同（称号、持物 id 顺序、保底、已处理）")


static func run_cases(t: TestCase) -> void:
	t.begin("MOD-278 · 有映射 / 未映射 / 非核心 / 缺物品 / 空标题 / 已有保底；多语称号")
	var c := NodeScreens._content()
	var ten := _ten()
	if ten == null:
		t.check(false, "进阶十在")
		return
	var fresh := _fresh(c, ten)
	var cores := _cores(fresh.map)
	t.check(not cores.is_empty(), "有首领")
	if cores.is_empty():
		return
	var boss := String(fresh.map.get_node(cores[0]).content["enemy"])
	var elite := -1
	for id in fresh.map.node_ids():
		var n := fresh.map.get_node(id)
		if n.type == &"elite" and EnemyKit.has_enemy(n.content):
			elite = id
			break
	t.check(elite >= 0, "有精英")
	var elite_enemy := String(fresh.map.get_node(elite).content["enemy"])
	var item := STOCK
	# 未映射
	var g := _clone(fresh.map)
	var r := M.apply(g, _with(ten, {"nobody": {"title": "X", "item": item}}), c.items)
	t.eq([r["count"], _dump(g) == _dump(_clone(fresh.map))], [0, true], "未映射：不动")
	t.check((r["rows"] as Array).all(func(x: Dictionary) -> bool: return x["will"] == "unmapped"), "首领都标未映射")
	# 非核心：精英的敌人在映射里也不动
	g = _clone(fresh.map)
	var keep_elite := JSON.stringify(g.get_node(elite).content)
	r = M.apply(g, _with(ten, {elite_enemy: {"title": "E", "item": item}}), c.items)
	var er: Array = (r["rows"] as Array).filter(func(x: Dictionary) -> bool: return int(x["node"]) == elite)
	t.check(not er.is_empty() and er[0]["will"] == "not_core", "精英列为非核心")
	t.eq(JSON.stringify(g.get_node(elite).content), keep_elite, "非核心不动")
	# 缺物品定义：只应用有效字段
	var g1 := _clone(fresh.map)
	var g2 := _clone(fresh.map)
	var miss := _with(ten, {boss: {"title": "缺物", "titles": {"en": "Missing"}, "item": "no_such_item"}})
	var before_items := M._ids(g1.get_node(cores[0]).content.get("items", []))
	r = M.apply(g1, miss, c.items)
	DifficultyMap.upgrade_bosses(g2, miss, c.items)
	var bc := g1.get_node(cores[0]).content
	t.eq([bc.get("title"), M._ids(bc.get("items", [])), bc.get("upgraded")], ["缺物", before_items, true], "缺物品：称号写上、不加持物、标已处理")
	t.eq(bool((r["rows"] as Array)[0]["item_ok"]), false, "清单写明物品缺定义")
	t.eq(_dump(g1), _dump(g2), "与原入口相同")
	# 空标题 + 已有保底
	g1 = _clone(fresh.map)
	g2 = _clone(fresh.map)
	g1.get_node(cores[0]).content["guaranteed_drops"] = ["old_a", "old_b"]
	g2.get_node(cores[0]).content["guaranteed_drops"] = ["old_a", "old_b"]
	var blank := _with(ten, {boss: {"title": "", "titles": {}, "item": item}})
	r = M.apply(g1, blank, c.items)
	DifficultyMap.upgrade_bosses(g2, blank, c.items)
	bc = g1.get_node(cores[0]).content
	t.check(not bc.has("title") and not bc.has("titles"), "空标题：不写称号，名牌仍是敌人原名")
	t.eq(bc["guaranteed_drops"], ["old_a", "old_b", item], "已有保底：原顺序不动，追加在末尾")
	var row: Dictionary = (r["rows"] as Array)[0]
	t.eq(row["items_after"], before_items + ([item] as Array[String]), "原装备顺序不动，多带的在末尾")
	t.eq(_dump(g1), _dump(g2), "与原入口相同")
	# 多语称号
	g1 = _clone(fresh.map)
	M.apply(g1, ten, c.items)
	var up: Dictionary = ten.boss_upgrades.get(boss, {})
	if not up.is_empty():
		var keep := UiText.lang
		UiText.lang = "zh"
		var zh := M.shown_title(g1.get_node(cores[0]), c.enemies)
		UiText.lang = "en"
		var en := M.shown_title(g1.get_node(cores[0]), c.enemies)
		UiText.lang = keep
		t.eq([zh, en], [String(up["title"]), String((up["titles"] as Dictionary).get("en", up["title"]))], "名牌按语言（%s / %s）" % [zh, en])
	else:
		t.check(true, "这一图首领不在进阶十映射里（%s），名牌不验" % boss)


static func run_retry(t: TestCase) -> void:
	t.begin("MOD-278 · 已处理图：重试与读回都不重复追加；对照原入口跑两次会重复")
	var c := NodeScreens._content()
	var ten := _ten()
	if ten == null:
		t.check(false, "进阶十在")
		return
	var fresh := _fresh(c, ten)
	var st := _stocked(ten)
	var g := _clone(fresh.map)
	M.apply(g, st, c.items)
	var once := _dump(g)
	var r2 := M.apply(g, st, c.items)
	t.eq([r2["count"], _dump(g) == once], [0, true], "重试：0 名、图不变")
	t.check((r2["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["core"] and x["mapped"]).all(func(x: Dictionary) -> bool: return x["will"] == "done"), "已处理的首领都标 done")
	var back := _clone(g)
	var r3 := M.apply(back, st, c.items)
	t.eq([r3["count"], _dump(back) == once], [0, true], "读回再跑：0 名、图不变")
	var real := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], ten)
	var saved := RunState.from_dict(JSON.parse_string(JSON.stringify(real.to_dict())), real.chapter, c.items, c.enemies, c.sets)
	var keep := _dump(saved.map)
	t.eq(M.apply(saved.map, ten, c.items)["count"], 0, "真进阶十开局存读后再跑：0 名")
	t.eq(_dump(saved.map), keep, "读回的图不变")
	var o := _clone(fresh.map)
	DifficultyMap.upgrade_bosses(o, st, c.items)
	var o1 := _dump(o)
	var n2 := DifficultyMap.upgrade_bosses(o, st, c.items)
	t.check(n2 > 0 and _dump(o) != o1, "对照：原入口再跑一次会再追加（%d 名）" % n2)
