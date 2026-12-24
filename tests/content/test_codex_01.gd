## CODEX-01 图鉴补页：没遇到过的页只有名字和「在哪遇到」，正文、相关都不露、也搜不到；各样怎么算遇到；一局结束后记住；
## 数字从规则里读；中英文都在；页与页点得过去
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "codex_01"


static func _pages() -> Array[HelpPageDef]:
	var out: Array[HelpPageDef] = []
	for h in GameFlow.load_help_pages():
		if h.met != &"":
			out.append(h)
	return out


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "hunter_defs", "difficulties", "buffs", "meta_rules", "faiths"])


static func _flow(c: TestSupport.Content) -> GameFlow:
	var f := Support.flow(c, PREFIX)
	f.chapters = GameFlow.load_chapters()
	f.help_pages = GameFlow.load_help_pages()
	Support.pass_tutorials(f)
	f.settings.reveal_names = false
	f.meta.commissions.gated = true
	return f


static func run_words(t: TestCase) -> void:
	t.begin("CODEX-01 · 每样一页：中英文都在，数字读得出、没写死，两边用的数一样多")
	var pages := _pages()
	t.eq(pages.size(), CodexMet.ALL.size(), "一样一页")
	var re := RegEx.create_from_string("\\{rule:(\\w+)\\}")
	var cjk := RegEx.create_from_string("[\\x{4e00}-\\x{9fff}]")
	for h in pages:
		t.check(CodexMet.ALL.has(h.met), "%s 认得" % h.id)
		var used := {}
		for lang: String in ["zh", "en"]:
			t.check(h.where_for(lang) != "" and h.text_for(lang) != "" and String(h.display_names.get("en", "")) != "", "%s %s 有字" % [h.id, lang])
			t.check(not TextLint.has_bare_number(h.where_for(lang) + h.text_for(lang)), "%s %s 没有写死的数" % [h.id, lang])
			var keys: Array = re.search_all(h.text_for(lang)).map(func(m: RegExMatch) -> String: return m.get_string(1))
			keys.sort()
			used[lang] = keys
			for k: String in keys:
				t.check(RuleNumbers.of(k) != null, "%s 的数 %s 读得出" % [h.id, k])
			for img in HelpPageDef.image_names(h.text_for(lang)):
				t.check(ResourceLoader.exists(HelpPageDef.image_path(img, lang)), "%s 的图 %s" % [h.id, img])
		t.eq(used["zh"], used["en"], "%s 两种语言的数一样" % h.id)
		t.check(cjk.search(h.text_for("en") + h.where_for("en")) == null, "%s 英文里没有中文" % h.id)


static func run_hidden(t: TestCase) -> void:
	t.begin("CODEX-01 · 新存档：页都列着，只写在哪遇到；正文搜不到；相关、道具都不露；名字全显时都看得到")
	var c := _content()
	var f := _flow(c)
	var book := f.encyclopedia()
	var ctx := {"_items": f.items}
	for h in _pages():
		var id := String(h.id)
		t.check(book.ids().has(id) and book.hidden(id), "%s 列着、没解开" % id)
		var shown := TextTemplate.strip_bbcode(book.render(id, ctx))
		t.eq(shown, UiText.t("codex.where") % TextTemplate.strip_bbcode(TextTemplate.render(h.where_for(), ctx)), "%s 只写在哪" % id)
	t.eq(book.search("绳子也越容易断", ctx), [] as Array[String], "没遇到的规矩搜不到")
	t.check(book.search("枯井", ctx).is_empty() and book.search("特别的搜索点", ctx).has("search_spots"), "名字搜得到")
	f.settings.reveal_names = true
	t.check(not book.hidden("search_spots") and book.search("绳子也越容易断", ctx).has("search_spots"), "名字全显")
	for h in _pages():
		var text := book.render(String(h.id), ctx)
		t.check(not text.contains("{rule") and text.contains(UiText.t("codex.see_also").left(2)), "%s 画得全" % h.id)
		for r in h.related:
			t.check(text.contains("[url=%s]" % r), "%s 点得到 %s" % [h.id, r])
	var from := {}
	for h in GameFlow.load_help_pages():
		for r in h.related:
			from[r] = true
	for h in _pages():
		t.check(from.has(String(h.id)), "有别的页通到 %s" % h.id)
	Support.cleanup(PREFIX)



static func run_paced(t: TestCase) -> void:
	t.begin("CODEX-03 · 分批露面的存档：没轮到的连名字也不列，走够了才列；名字全显时都列")
	var f := _flow(_content())
	var ids := func() -> Array: return f.visible_help_pages().map(func(h: HelpPageDef) -> StringName: return h.id)
	var all: int = ids.call().size()
	f.meta.pace = {"runs": 0, "at": 0, "lit": []}
	t.check(not ids.call().has(&"weather") and not ids.call().has(&"rule_runs") and not ids.call().has(&"terrain") and ids.call().has(&"armor"), "没轮到的不列，别的照常")
	t.check(not f.encyclopedia().has_page("weather"), "目录、搜索里都没有")
	f.settings.reveal_names = true
	t.check(ids.call().has(&"weather") and ids.call().has(&"rule_runs"), "名字全显")
	f.settings.reveal_names = false
	f.meta.pace["runs"] = 6
	t.eq(ids.call().size(), all, "走够了")
	Support.cleanup(PREFIX)


static func run_met(t: TestCase) -> void:
	t.begin("CODEX-01 · 各样碰见了才解开：路上看得见的点、手里的东西、开着的选项、研究过的科技；隔壁以外的点不算")
	var c := _content()
	var f := _flow(c)
	var r := f.begin(f.chapter_of(&"free_mode"), null, 5, [] as Array[int], null, [], c.difficulties[0], &"small")
	f.pick_spawn(r.map.entry_ids[0])
	Support.settle(f)
	r.weather = &""
	r.wagon = {}
	for id in r.map.node_ids():
		for key in [OddShop.KEY, PuzzleSpot.KEY, EliteOrigin.KEY, Terrain.KEY]:
			r.map.get_node(id).content.erase(key)
		if r.map.get_node(id).type in [&"shop", &"chest"]:
			r.map.get_node(id).type = &"battle"
	t.eq(CodexMet.in_run(r), [] as Array[StringName], "什么特别的都没有")
	var here := r.travel.current_id
	var near := r.map.get_node(r.map.neighbors(here)[0])
	var far: MapNode = null
	for id in r.map.node_ids():
		if id != here and not r.map.neighbors(here).has(id) and not r.map.get_node(id).is_visited():
			far = r.map.get_node(id)
	var marks := {
		CodexMet.TERRAIN: func(n: MapNode) -> void: n.content[Terrain.KEY] = Terrain.make(Terrain.PASS),
		CodexMet.ODD_SHOP: func(n: MapNode) -> void: n.content[OddShop.KEY] = String(OddShop.WEIGH),
		CodexMet.SPOT: func(n: MapNode) -> void: n.content[PuzzleSpot.KEY] = {"kind": PuzzleSpot.WELL},
		CodexMet.ELITE: func(n: MapNode) -> void: n.content[EliteOrigin.KEY] = String(EliteOrigin.HASTY),
		CodexMet.CHEST: func(n: MapNode) -> void: n.content[ChestPlacer.KEY] = {ChestTemper.KEY: String(ChestTemper.BELL)},
		CodexMet.PAWN: func(n: MapNode) -> void: n.type = &"shop",
	}
	for id: StringName in marks:
		var kept := [near.type, near.content.duplicate(true), far.type, far.content.duplicate(true)]
		(marks[id] as Callable).call(far)
		t.check(not CodexMet.in_run(r).has(id), "%s 在远处：还不知道" % id)
		(marks[id] as Callable).call(near)
		t.check(CodexMet.in_run(r).has(id), "%s 在隔壁" % id)
		near.type = kept[0]
		near.content = kept[1]
		far.type = kept[2]
		far.content = kept[3]
	r.wagon = {"node": far.id, "until": 9, "seen": false}
	t.check(not CodexMet.in_run(r).has(CodexMet.WAYS_OUT), "车还没看见")
	r.wagon["seen"] = true
	t.check(CodexMet.in_run(r).has(CodexMet.WAYS_OUT), "看见车了")
	r.weather = Weather.FOG
	r.storage.insert(ItemInstance.create(f.items.get_def(&"bone_flute")))
	t.eq(CodexMet.in_run(r), [CodexMet.WEATHER, CodexMet.WAYS_OUT, CodexMet.INSTRUMENT] as Array[StringName], "天候、货车、乐器")
	var book := f.encyclopedia()
	t.check(not book.hidden("instruments") and book.hidden("pawn_board"), "路上打开百科就看得到")
	for id: StringName in CodexMet.TECHS:
		t.check(book.hidden(String(id)), "%s 没研究" % id)
		f.meta.tech_levels[String(CodexMet.TECHS[id])] = 1
		t.check(not book.hidden(String(id)), "%s 研究了" % id)
	t.check(book.hidden("linked_trip") and book.hidden("side_areas") and book.hidden("night"), "没打赢过首领")
	f.meta.core_clears.assign([&"free_mode", &"frozen_ford"])
	t.check(not book.hidden("linked_trip") and not book.hidden("side_areas") and not book.hidden("night"), "打赢过：出发页上有了")
	f.meta.commissions.gated = true
	f.meta.commissions.grants.erase("canteen")
	t.check(book.hidden("brewing"), "食堂没开")
	f.meta.commissions.grants["canteen"] = true
	t.check(not book.hidden("brewing"), "食堂开了，桶就在那里")
	t.eq(f.meta.flag(&"met:instruments"), 0, "路上不改局外")
	r.force_extract()
	f._show_result()
	var again := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules, f.tech_defs)
	t.check(CodexMet.has(CodexMet.INSTRUMENT, again, null, f.chapters) and CodexMet.has(CodexMet.WAYS_OUT, again, null, f.chapters), "结算后记住，存读还在")
	t.check(not CodexMet.has(CodexMet.PAWN, again, null, f.chapters), "没碰见的还没解开")
	Support.cleanup(PREFIX)
