extends RefCounted
## MOD-177：百科遮名（展示许可）与图鉴事实分开。真内容（手写页、道具库、配方）对照原版 GameFlow.encyclopedia：
## 已见 / 未见道具与反应、缺定义、空档、切语言、切档位、换内容源、信仰页资格；标题、正文、目录、搜索、跳转一致；只读不写存档。

const S := preload("res://tests/run/flow_support.gd")
const V := preload("res://core/run/mod_177/mod177_view.gd")
const C := preload("res://core/run/mod_177/mod177_cache.gd")
const PREFIX := "mod177_"
const QUERIES := ["格挡", "合成", "护甲", "刀", "blood"]


static func _flow(tag: String) -> GameFlow:
	var c := TestSupport.load_content("free_mode", PackedStringArray(["faiths"]))
	var f := S.flow(c, PREFIX + tag)
	f.help_pages = GameFlow.load_help_pages()
	f.recipes = RecipeDef.load_all()
	return f


static func _light(f: GameFlow, ids: Array) -> void:
	for id in ids:
		var d := f.items.get_def(StringName(id))
		if d != null:
			f.meta.light_codex(d)


## 两本百科逐项比：目录、页 id、每页标题与正文、搜索、配方行
static func _same(a: Encyclopedia, b: Encyclopedia) -> String:
	if a.ids() != b.ids():
		return "页 id 不同"
	if JSON.stringify(a.toc()) != JSON.stringify(b.toc()):
		return "目录不同"
	for id in a.ids():
		if JSON.stringify(a.page(id)) != JSON.stringify(b.page(id)):
			return "页数据不同：" + id
		if a.render(id) != b.render(id):
			return "正文不同：" + id
	for q in QUERIES:
		if a.search(q) != b.search(q):
			return "搜索不同：" + q
	if a.recipe_lines() != b.recipe_lines():
		return "配方行不同"
	return ""


static func run_same_as_host(t: TestCase) -> void:
	t.begin("MOD-177 · 同一时刻候选视图与原版百科逐项相同（遮名 / 名字全显各一遍）")
	var f := _flow("same")
	_light(f, ["knife", "whetstone", "bandage"])
	f.meta.note_reactions([&"melt"])
	for reveal in [false, true]:
		f.settings.reveal_names = reveal
		var v := V.build(V.inputs_of(f))
		t.eq(_same(f.encyclopedia(), v["book"]), "", "名字全显=%s：目录、正文、搜索、配方行全同" % reveal)
	f.settings.reveal_names = false
	S.cleanup(PREFIX + "same")


static func run_mask(t: TestCase) -> void:
	t.begin("MOD-177 · 遮名：未见道具名字成「？」、配方不写说明；未引发的反应只写两种元素；全显只改画法，事实不变")
	var f := _flow("mask")
	_light(f, ["knife"])
	f.settings.reveal_names = false
	var v := V.build(V.inputs_of(f))
	var book: Encyclopedia = v["book"]
	var unknown := UiText.t("codex.unknown")
	t.eq(book._item_name(&"knife"), Names.of(f.items.get_def(&"knife")), "见过的刀：写名字")
	t.eq(book._item_name(&"whetstone"), unknown, "没见过的磨刀石：遮名")
	var recipe_masked := book.recipe_lines().any(func(l: String) -> bool: return l.contains(unknown))
	t.check(recipe_masked, "配方行里有遮名")
	var react := ""
	for id in book.ids():
		if String(book.page(id).get("group", "")) == "reaction":
			react = id
			break
	if react != "":
		t.check(book.render(react).contains(UiText.t("codex.not_triggered")), "没引发过的反应：写「没引发过」")
	var before := JSON.stringify(v["facts"])
	f.settings.reveal_names = true
	var w := V.build(V.inputs_of(f))
	t.eq(JSON.stringify(w["facts"]), before, "全显：事实快照不变")
	t.eq((w["book"] as Encyclopedia)._item_name(&"whetstone"), Names.of(f.items.get_def(&"whetstone")), "全显：画出名字")
	t.check(not f.meta.codex_lit(&"whetstone"), "全显不点亮图鉴")
	if react != "":
		t.check(not (w["book"] as Encyclopedia).render(react).contains(UiText.t("codex.not_triggered")), "全显：反应页写全")
		t.check(f.meta.reactions_seen.is_empty(), "全显不记反应")
	f.settings.reveal_names = false
	S.cleanup(PREFIX + "mask")


static func run_read_only(t: TestCase) -> void:
	t.begin("MOD-177 · 只读：把每页画一遍、搜索、目录、配方行（全显开）后局外档逐字相同，不写盘；往返读档图鉴与配方不变")
	var f := _flow("ro")
	_light(f, ["knife"])
	f.save_meta()
	var path := String(S.paths(PREFIX + "ro")["meta"])
	var disk0 := FileAccess.get_file_as_string(path)
	var mem0 := JSON.stringify(f.meta.to_dict())
	f.settings.reveal_names = true
	var cache := C.new()
	var book := cache.book_of(f)
	for id in book.ids():
		book.render(id)
	for q in QUERIES:
		book.search(q)
	book.toc()
	book.recipe_lines()
	t.eq(JSON.stringify(f.meta.to_dict()), mem0, "内存里的局外档逐字相同")
	t.eq(FileAccess.get_file_as_string(path), disk0, "盘上的局外档没动")
	for turn in [1, 2]:
		var g := S.flow(TestSupport.load_content("free_mode", PackedStringArray(["faiths"])), PREFIX + "ro", 10000.0, null, true)
		var back := g.meta
		t.eq(JSON.stringify(back.codex), JSON.stringify(f.meta.codex), "第 %d 轮读档：图鉴相同" % turn)
		t.eq(JSON.stringify(back.lore.to_dict() if back.lore != null else {}), JSON.stringify(f.meta.lore.to_dict() if f.meta.lore != null else {}), "第 %d 轮读档：配方 / 认识的东西相同" % turn)
	f.settings.reveal_names = false
	S.cleanup(PREFIX + "ro")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-177 · 切语言、切档位、换内容源、信仰页资格：戳变就重建，不沿用旧档的可见结果；原版换内容源时沿用旧书（对照）")
	var f := _flow("sw")
	var cache := C.new()
	var b1 := cache.book_of(f)
	t.eq(cache.builds, 1, "第一次造")
	cache.book_of(f)
	t.eq(cache.builds, 1, "什么都没变：不重造")
	var keep := UiText.lang
	UiText.lang = "en"
	var b2 := cache.book_of(f)
	t.eq(cache.builds, 2, "切语言：重造")
	t.eq(_same(f.encyclopedia(), b2), "", "英文下同原版")
	UiText.lang = keep
	cache.book_of(f)
	t.eq(cache.builds, 3, "切回：再造")
	# 切档位：另一份局外档点亮了磨刀石
	var g := _flow("sw2")
	_light(g, ["whetstone"])
	var bg := cache.book_of(g)
	t.eq(cache.builds, 4, "切档位：重造")
	t.eq(bg._item_name(&"whetstone"), Names.of(g.items.get_def(&"whetstone")), "新档见过的：写名字")
	t.eq(b1._item_name(&"whetstone"), UiText.t("codex.unknown"), "旧档那本仍按旧档（没串）")
	# 事实变了：同一档又见了一件
	_light(f, ["whetstone"])
	cache.book_of(f)
	t.eq(cache.builds, 5, "事实变了：重造")
	# 换内容源：配方少一张
	var host_before := f.encyclopedia()
	var fewer: Array[RecipeDef] = []
	fewer.assign(f.recipes.slice(1))
	f.recipes = fewer
	var host_after := f.encyclopedia()
	t.check(host_before == host_after, "原版：同语言同信仰资格时不重造（沿用旧配方表）")
	t.check(host_after.recipe_lines().size() != V.build(V.inputs_of(f))["book"].recipe_lines().size(), "原版旧书的配方行与当前内容对不上")
	cache.book_of(f)
	t.eq(cache.builds, 6, "候选：换内容源就重造")
	t.eq(cache.book_of(f).recipes.size(), fewer.size(), "候选：配方表是当前的")
	# 信仰页资格
	var gate := f.faith_open()
	var had := cache.book_of(f).has_page("god_brute")
	f.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	var opened := f.faith_open()
	if opened != gate:
		t.check(cache.book_of(f).has_page("god_brute") != had, "信仰页资格变了：候选页跟着变")
		t.eq(cache.builds, 7, "资格变了：重造")
	else:
		t.eq(cache.book_of(f).has_page("god_brute"), had, "这份内容信仰资格未变（%s）：候选页也不变" % gate)
	S.cleanup(PREFIX + "sw")
	S.cleanup(PREFIX + "sw2")


static func run_missing_and_empty(t: TestCase) -> void:
	t.begin("MOD-177 · 缺定义与空档：缺的道具写 id（同原版）；没有局外档按原规则全显；空事实快照")
	var f := _flow("miss")
	var bad := RecipeDef.new()
	bad.id = &"mod177_bad"
	bad.inputs = [&"mod177_none", &"knife"] as Array[StringName]
	bad.output = &"mod177_gone"
	var rs: Array[RecipeDef] = []
	rs.assign(f.recipes)
	rs.append(bad)
	f.recipes = rs
	f._encyclopedia = null
	var v := V.build(V.inputs_of(f))
	t.eq(_same(f.encyclopedia(), v["book"]), "", "带缺定义配方：同原版")
	t.check((v["book"] as Encyclopedia).recipe_lines().any(func(l: String) -> bool: return l.contains("mod177_none")), "缺的道具写 id")
	var none := V.facts(null)
	t.eq(none, {"has_meta": false, "lit": {}, "reactions": []}, "没有局外档：空快照")
	t.check(V.shows(none, false, &"whetstone"), "没有局外档：按原规则当点亮")
	var empty := V.facts(MetaState.new())
	t.check(not V.shows(empty, false, &"whetstone"), "新空档：不点亮")
	t.check(V.shows(empty, true, &"whetstone"), "新空档 + 全显：画名字")
	S.cleanup(PREFIX + "miss")


static func run_links(t: TestCase) -> void:
	t.begin("MOD-177 · 目录、搜索、跳转一致：目录列的页都在、正文不空、按标题搜得到、正文里的链接都能跳")
	var f := _flow("links")
	var book: Encyclopedia = V.build(V.inputs_of(f))["book"]
	var listed: Array[String] = []
	for cat in book.toc():
		for g in cat["groups"]:
			for id in g["ids"]:
				listed.append(String(id))
	listed.sort()
	var all := book.ids()
	all.sort()
	t.eq(listed, all, "目录正好列全部页")
	var bad_body := 0
	var bad_search := 0
	var bad_link: Array[String] = []
	var re := RegEx.create_from_string("\\[url=([^\\]]+)\\]")
	for id in book.ids():
		var body := book.render(id)
		if body == "":
			bad_body += 1
		if not book.search(String(book.page(id)["title"])).has(id):
			bad_search += 1
		for m in re.search_all(body):
			var to := m.get_string(1)
			if not book.has_page(to) and not bad_link.has(to):
				bad_link.append(to)
	t.eq(bad_body, 0, "每页正文不空")
	t.eq(bad_search, 0, "每页按标题搜得到")
	var host := f.encyclopedia()
	var host_bad: Array[String] = []
	for id in host.ids():
		for m in re.search_all(host.render(id)):
			if not host.has_page(m.get_string(1)) and not host_bad.has(m.get_string(1)):
				host_bad.append(m.get_string(1))
	t.eq(bad_link, host_bad, "跳不过去的链接与原版一致（原版既有：%s）" % [host_bad])
	S.cleanup(PREFIX + "links")
