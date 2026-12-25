## 百科搜索（[PageSearch]）：别名、几个词、问话、同音、拼音、错字；两个字的词不认错字；没遇到过的页别名搜不到
extends RefCounted


static func _book() -> Encyclopedia:
	var db := ItemDatabase.new()
	db.load_dir()
	return Encyclopedia.build(GameFlow.load_help_pages(), db)


static func run_ways(t: TestCase) -> void:
	t.begin("百科搜索 · 别名、几个词、问话、同音、拼音、错字、英文拼错，都找得到那一页")
	var book := _book()
	var cases := {
		"摆法册": "layout_book", "小题册": "puzzle_book", "合成台": "crafting", "折角": "bag_work", "拾荒者": "characters", "寒意": "map_ford",
		"背包 旋转": "drag_and_rotate", "怎么撤离": "extraction_and_defeat", "仓库满了": "warehouse", "背包怎么转？": "drag_and_rotate",
		"摆法侧": "layout_book", "穿戴": "bags", "营地大集": "camp_fair", "摆摊": "front_stall", "货车": "map_post_road", "车轴": "map_post_road", "鉴定": "old_charms", "换晶石": "transmute", "行商执照": "faction_specialties", "小提册": "puzzle_book", "小题": "puzzle_book", "宝酷": "vault",
		"cangku": "warehouse", "baifa": "layout_book", "xtc": "puzzle_book",
		"extracton": "extraction_and_defeat", "how to forge": "smithy", "Puzzle Book": "puzzle_book",
	}
	for q: String in cases:
		t.check(book.search(q).has(cases[q]), "「%s」找到 %s（%s）" % [q, cases[q], ", ".join(book.search(q).slice(0, 4))])
	t.eq(book.search("小题册")[0], "puzzle_book", "标题一样的排第一")
	for q: String in ["", "　", "吗", "鳗鱼饭盒子", "zzzz"]:
		t.eq(book.search(q), [] as Array[String], "「%s」没有" % q)


static func run_strict(t: TestCase) -> void:
	t.begin("百科搜索 · 有原样写着的就不放宽；没遇到过的页，别名搜不到，标题搜得到")
	var pages := [
		{"id": "a", "names": ["仓库"], "aliases": ["储物"], "text": func() -> String: return "放东西的地方"},
		{"id": "b", "names": ["苍苦"], "aliases": [], "text": func() -> String: return "仓库里没有"},
	]
	t.eq(PageSearch.find("仓库", pages), ["a", "b"] as Array[String], "标题在前，正文在后")
	t.eq(PageSearch.find("储物", pages), ["a"] as Array[String], "别名")
	t.eq(PageSearch.find("仓裤", pages), ["a", "b"] as Array[String], "同音")
	t.eq(PageSearch.find("仓门", pages), [] as Array[String], "两个字错一个不算像")
	t.eq(PageSearch.distance("extracton", "extraction"), 1, "漏一个字母")
	var book := _book()
	book.met = func(_id: StringName) -> bool: return false
	t.check(book.page("layout_book")["aliases"].has("布局") and not book.search("布局").has("layout_book"), "别名不露")
	t.check(book.search("摆法册").has("layout_book") and book.search("Layout Book").has("layout_book"), "标题两种语言都行")
