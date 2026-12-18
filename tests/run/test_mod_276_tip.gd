extends RefCounted
## MOD-276：地图浮窗模板来源与敌情可见。真实章节开一局：逐点与原 NodeTooltip.text_for 对照（中英两种），
## 已用节点、资源多选、章节自定义缺项、节点自带模板；进阶十一远处的敌人未见时不说身份与装备、不揭示、不动存档；
## 换点、切语言、揭示后、重读后判旧。

const K := preload("res://core/run/mod_276/mod276_keys.gd")
const M := preload("res://core/run/mod_276/mod276_tip.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


static func _eleven() -> DifficultyDef:
	for d in GameFlow.load_difficulties():
		if (d as DifficultyDef).id == &"ascension_11":
			return d
	return null


static func _plain(c: TestSupport.Content) -> RunState:
	var run := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets)
	if run.travel.current_id < 0:
		run.pick_spawn(run.map.entry_ids[0])
	return run


static func _first(run: RunState, cat: String) -> MapNode:
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if NodeTooltip.category_of(n) == cat:
			return n
	return null


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-276 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: 1}) == {"on": false, "why": "bad_value"}, "数字：只停这一项")
	var c := NodeScreens._content()
	var run := _plain(c)
	var n := run.map.get_node(run.map.node_ids()[0])
	t.check(M.view(run, run.chapter, n, {K.KEY: false}) == {"on": false, "why": "set"}, "关了只给开关结果")


static func run_match(t: TestCase) -> void:
	t.begin("MOD-276 · 逐点与原入口一致（中、英），来源与原优先级一致，看得见的敌人才可画棋盘")
	var c := NodeScreens._content()
	var run := _plain(c)
	var keep := UiText.lang
	var bad := 0
	var cats := {}
	var boards := 0
	var en_diff := 0
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			var v := M.view(run, run.chapter, n)
			if String(v["text"]) != NodeTooltip.text_for(run, run.chapter, n) or String(v["lang"]) != lang:
				bad += 1
			cats[v["category"]] = true
			if bool(v["board"]):
				boards += 1
				if String(v["category"]) != "battle" and not EnemyKit.has_enemy(n.content):
					bad += 1
	UiText.lang = "zh"
	var rest := _first(run, "rest")
	var zh_text := String(M.view(run, run.chapter, rest)["text"]) if rest != null else ""
	UiText.lang = "en"
	var en_text := String(M.view(run, run.chapter, rest)["text"]) if rest != null else ""
	if zh_text != en_text:
		en_diff = 1
	UiText.lang = keep
	t.eq(bad, 0, "全图 %d 点 × 2 种语言，文字与原 text_for 逐一相同" % run.map.node_ids().size())
	t.check(cats.has("battle") and cats.has("search"), "图上有战斗与搜索类（%s）" % str(cats.keys()))
	t.check(boards > 0, "普通难度敌情全可见：有敌人的点可画棋盘（%d）" % boards)
	t.eq(en_diff, 1, "双语默认：歇脚点中英文不同")


static func run_sources(t: TestCase) -> void:
	t.begin("MOD-276 · 来源：节点自带 > 章节自定义（缺项退回内置）> 内置；资源多选按种类换句；用过的点归 visited")
	var c := NodeScreens._content()
	var run := _plain(c)
	var ch: ChapterDef = run.chapter.duplicate()
	ch.tooltip_mode = "custom"
	ch.tooltip_texts = {"shop": "SHOP {node_type}"}
	var shop := _first(run, "shop")
	var rest := _first(run, "rest")
	var search := _first(run, "search")
	t.check(shop != null and rest != null and search != null, "图上有买卖、歇脚、搜索点")
	if shop == null or rest == null or search == null:
		return
	var vs := M.view(run, ch, shop)
	t.eq([vs["source"], String(vs["text"]).begins_with("SHOP")], ["chapter", true], "章节自定义有这一类 → 用章节的")
	t.eq(String(vs["text"]), NodeTooltip.text_for(run, ch, shop), "与原入口相同")
	var vr := M.view(run, ch, rest)
	t.eq([vr["source"], vr["template"]], ["default", NodeTooltip.default_for("rest")], "章节缺这一类 → 退回内置")
	rest.content["tooltip"] = "OWN"
	var vo := M.view(run, ch, rest)
	t.eq([vo["source"], vo["text"]], ["node", "OWN"], "节点自带压过章节和内置")
	rest.content.erase("tooltip")
	var keep_content := search.content.duplicate(true)
	search.content["search_kind"] = "ore"
	search.content[ResourceNodes.KEY] = ["ore", "wood", "bone"]
	var vk := M.view(run, run.chapter, search)
	t.eq(vk["source"], "kind", "资源点：内置句按种类换掉")
	t.check(String(vk["text"]).contains(NodeTooltip.kind_names(search)), "列出三种可搜（%s）" % vk["text"])
	t.eq(String(vk["text"]), NodeTooltip.text_for(run, run.chapter, search), "与原入口相同")
	search.content = keep_content
	shop.state = MapNode.State.VISITED
	var vv := M.view(run, ch, shop)
	t.eq([vv["category"], vv["text"]], ["visited", NodeTooltip.text_for(run, ch, shop)], "用过的点归 visited，章节没写 → 内置")
	t.check(not bool(vv["board"]), "用过的买卖点不画棋盘")


static func _far_enemy(run: RunState) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	for id in run.map.node_ids():
		if EnemyKit.has_enemy(run.map.get_node(id).content) and dist.has(id) and int(dist[id]) >= 5:
			return id
	return -1


static func run_hidden(t: TestCase) -> void:
	t.begin("MOD-276 · 进阶十一：远处未见不说身份装备（自带战斗占位也不渲染）、不揭示、不动存档；见过才画棋盘")
	var c := NodeScreens._content()
	var d := _eleven()
	t.not_null(d, "进阶十一在")
	if d == null:
		return
	var run := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d)
	if run.travel.current_id < 0:
		run.pick_spawn(run.map.entry_ids[0])
	run.intel_visible(run.travel.current_id)     # 原版开局后会问一次，先让揭示落在出生点
	var far := _far_enemy(run)
	t.check(far >= 0, "有远处的敌人（%d）" % far)
	if far < 0:
		return
	var n := run.map.get_node(far)
	n.content["tooltip"] = "{enemy_name} {battle_data}"
	var name := Names.of(c.enemies.enemy(StringName(String(n.content.get("enemy", "")))))
	var before := JSON.stringify(run.to_dict())
	var seen_before := run.intel_seen.size()
	var v := M.view(run, run.chapter, n)
	t.eq([v["hidden"], v["board"], v["source"], v["template"]], [true, false, "hidden", ""], "未见：藏起来、不画棋盘、不给模板")
	t.check(String(v["text"]).contains(UiText.t("node.unknown_enemy")), "说敌情不明")
	t.check(name != "" and not String(v["text"]).contains(name), "不说敌人名字（%s）" % name)
	var leak := 0
	for raw in n.content.get("items", []):
		var def := c.items.get_def(StringName(String((raw as Dictionary).get("id", "")))) if raw is Dictionary else null
		if def != null and String(v["text"]).contains(Names.of(def)) and not String(v["text"]).contains(UiText.t("node.guard").split("{")[0]):
			leak += 1
	t.eq(leak, 0, "不说装备")
	t.eq(String(v["text"]), NodeTooltip.text_for(run, run.chapter, n), "与原入口相同")
	t.eq([run.intel_seen.size(), JSON.stringify(run.to_dict()) == before], [seen_before, true], "已见集合和整份存档都没动（不揭示、不开战、不掷随机）")
	# 走到别处但还没问过：原入口会顺手揭示一圈，这里只读旧结论
	var copy := RunState.from_dict(JSON.parse_string(before), run.chapter, c.items, c.enemies, c.sets)
	copy.difficulty = d     # 读档只记难度编号，难度对象由宿主接回
	var dist := MapNavigator.distance_map(copy.map, far)
	var near_far := -1
	for id in copy.map.node_ids():
		if dist.has(id) and int(dist[id]) == 1:
			near_far = id
			break
	copy.travel.current_id = near_far
	var cn := copy.map.get_node(far)
	var seen_copy := copy.intel_seen.size()
	var vc := M.view(copy, copy.chapter, cn)
	t.eq([vc["hidden"], (vc["intel"] as Dictionary)["pending"], copy.intel_seen.size()], [true, true, seen_copy], "站点变了：服务标出待揭示，仍只读旧结论，不写已见")
	t.check(copy.intel_visible(far) and copy.intel_seen.size() > seen_copy, "对照：原入口一问就揭示了")
	var vc2 := M.view(copy, copy.chapter, cn)
	t.eq([vc2["hidden"], vc2["board"], String(vc2["text"]).contains(name)], [false, true, true], "揭示后：说名字、可画棋盘")
	t.check(not M.still_valid(copy, copy.chapter, cn, vc), "揭示前那份判旧")
	t.eq(String(vc2["text"]), NodeTooltip.text_for(copy, copy.chapter, cn), "揭示后与原入口相同")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-276 · 判旧：换点、切语言、重读后不沿用旧内容")
	var c := NodeScreens._content()
	var run := _plain(c)
	var keep := UiText.lang
	UiText.lang = "zh"
	var ids := run.map.node_ids()
	var a := run.map.get_node(ids[0])
	var b := run.map.get_node(ids[1])
	var va := M.view(run, run.chapter, a)
	t.check(M.still_valid(run, run.chapter, a, va), "原样：有效")
	t.check(not M.still_valid(run, run.chapter, b, va), "换点：旧的不能拿来用")
	UiText.lang = "en"
	t.check(not M.still_valid(run, run.chapter, a, va), "切语言：判旧")
	var ve := M.view(run, run.chapter, a)
	t.check(String(ve["lang"]) == "en" and M.still_valid(run, run.chapter, a, ve), "重算后按英文")
	UiText.lang = "zh"
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, c.items, c.enemies, c.sets)
	var ba := back.map.get_node(a.id)
	var vb := M.view(back, back.chapter, ba)
	t.eq([vb["text"], vb["stamp"]], [va["text"], va["stamp"]], "重读：同一份局面算出同样结果")
	ba.state = MapNode.State.VISITED
	t.check(not M.still_valid(back, back.chapter, ba, vb), "重读后点用过了：判旧")
	t.eq(M.view(back, back.chapter, ba)["category"], "visited", "重算归 visited")
	t.check(not M.still_valid(run, run.chapter, a, {"on": false, "why": "set"}), "关着的结果永远不算有效")
	UiText.lang = keep
