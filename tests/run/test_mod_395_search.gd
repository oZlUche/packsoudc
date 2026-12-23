extends RefCounted
## MOD-395：百科检索结果与当页可见内容。合成小本（空查询、大小写、标题与正文、只在记号里、同名不同页）+ 真内容（未引发反应、
## 相关与配方表）；核标题优先、原顺序、不重复、查两次不变；逐页记搜索命中与打开后能不能看到这段字；不改页、不改点亮。

const K := preload("res://core/run/mod_395/mod395_keys.gd")
const S := preload("res://core/run/mod_395/mod395_search.gd")


static func _def(id: String, title: String, text: String, order: int) -> HelpPageDef:
	var d := HelpPageDef.new()
	d.id = StringName(id)
	d.display_name = title
	d.category = &"flow"
	d.order = order
	d.text = text
	return d


static func _small() -> Encyclopedia:
	var db := ItemDatabase.new()
	db.load_dir()
	return Encyclopedia.build([
		_def("qa_one", "Qalpha", "plain body qzeta", 1),
		_def("qa_two", "Qbeta", "see {link:qa_one} and qnote", 2),
		_def("qa_three", "Qalpha", "other qtext", 3),
		_def("qa_four", "Qgamma", "[b]QZeta[/b] strong", 4),
		_def("qa_five", "Qdelta", "{img:qpic} qalpha in body", 5),
	], db)


static func _row(tab: Dictionary, id: String) -> Dictionary:
	for r in tab["rows"]:
		if r["id"] == id:
			return r
	for r in tab["missed"]:
		if r["id"] == id:
			return r
	return {}


static func _shape(t: TestCase, tab: Dictionary, tag: String) -> void:
	t.check(tab["requery_same"] and tab["order_ok"] and tab["no_dup"], "%s：查两次一样、标题优先且原顺序、不重复（%s）" % [tag, str(tab["hits"].slice(0, 6))])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-395 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var book := _small()
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(S.detail(book, "qzeta", {}, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(S.detail(book, "qzeta")["on"], "缺键：照常出表")


static func run_blank_case(t: TestCase) -> void:
	t.begin("MOD-395 · 空查询与大小写")
	var book := _small()
	for q in ["", "   ", "\t"]:
		var tab := S.table(book, q)
		t.check(tab["blank"] and tab["hits"].is_empty() and tab["rows"].is_empty(), "空查询「%s」：没有结果" % q.c_escape())
	var low := S.table(book, "qzeta")
	var up := S.table(book, "QZETA")
	t.eq(low["hits"], up["hits"], "大小写不同，结果一样")
	t.eq(Array(low["hits"]), ["qa_one", "qa_four"], "正文命中按原顺序")
	t.eq(_row(low, "qa_four")["kind"], "body", "样式里的字去掉样式后命中，打开也看得到")
	_shape(t, low, "qzeta")


static func run_title_body(t: TestCase) -> void:
	t.begin("MOD-395 · 标题命中排前、同名不同页各算一页、正文命中在后")
	var book := _small()
	var tab := S.table(book, "qalpha")
	t.eq(Array(tab["hits"]), ["qa_one", "qa_three", "qa_five"], "两页同名标题在前（原顺序），正文命中在后")
	t.eq(tab["same_title"], ["Qalpha"], "同名不同页分开列出")
	t.eq([_row(tab, "qa_one")["kind"], _row(tab, "qa_three")["kind"], _row(tab, "qa_five")["kind"]], ["title", "title", "body"], "两页标题命中、插图旁的正文命中")
	_shape(t, tab, "qalpha")


static func run_markup(t: TestCase) -> void:
	t.begin("MOD-395 · 只在记号里的命中：页链接的 id 被搜到但看不到；链接画出的标题看得到却搜不到；插图名两边都不算")
	var book := _small()
	var by_id := S.table(book, "qa_one")
	var r := _row(by_id, "qa_two")
	t.eq([r["search_hit"], r["raw_hit"], r["visible_hit"], r["kind"]], [true, true, false, "markup_only"], "{link:qa_one}：搜索看的是 id，页上画的是标题")
	var shown := S.table(book, "qalpha")
	var two := _row(shown, "qa_two")
	t.eq([two["search_hit"], two["visible_hit"], two["kind"]], [false, true, "visible_unsearched"], "{link:qa_one} 画成「Qalpha」：页上看得到，搜索看不到")
	var pic := S.row_for(book, "qa_five", "qpic", {}, false)
	t.eq([S.table(book, "qpic")["hits"].size(), pic["raw_hit"], pic["searched_hit"], pic["visible_hit"]], [0, true, false, false], "插图名：原文有、搜索与页面都不算")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-395 · 真内容：未引发的反应页正文被搜到但打开看不到；页底「相关」看得到却搜不到；查前查后页不变")
	var db := ItemDatabase.new()
	db.load_dir()
	var book := Encyclopedia.build(GameFlow.load_help_pages(), db)
	var ctx := {"_items": db}
	book.reaction_lit = func(_id: StringName) -> bool: return false
	var rid := ""
	for id in book.ids():
		if id.begins_with("reaction:"):
			rid = id
			break
	t.check(rid != "", "有反应页（%s）" % rid)
	var seen := S.visible_text(book, rid, ctx).to_lower()
	var full := S.searched_text(book, rid, ctx)
	var q := ""
	for i in range(full.length() - 4):
		var piece := full.substr(i, 4)
		if piece.strip_edges() == piece and not seen.contains(piece.to_lower()) and not String(book.page(rid)["title"]).to_lower().contains(piece.to_lower()):
			q = piece
			break
	t.check(q != "", "未引发反应页有只在全文里的字（%s）" % q)
	var tab: Dictionary = S.detail(book, q, ctx)
	t.eq(_row(tab, rid).get("kind", ""), "hidden_unlit", "未引发（%s 搜「%s」）：" % [rid, q] + "搜索命中、打开只见两种元素")
	t.check(tab["pages_unchanged"], "查前查后页不变")
	_shape(t, tab, "未引发反应")
	book.reaction_lit = Callable()
	t.eq(_row(S.table(book, q, ctx), rid).get("kind", ""), "body", "引发过：同一查询打开就看得到")
	# 相关一行：画出的链接标题看得到，搜不到
	var counts := {}
	for word in ["合成", "护甲", "伤害", "相关", "秒"]:
		var w: Dictionary = S.table(book, word, ctx)
		_shape(t, w, word)
		counts[word] = [w["hits"].size(), w["missed"].size(), w["kinds"], (w["missed"] as Array).slice(0, 3).map(func(m: Dictionary) -> String: return m["id"])]
	t.check(counts["相关"][1] > 0, "「相关」只出现在页底：看得到却搜不到（%s）" % str(counts["相关"]))
	print("  · " + "真内容各查询：%s" % str(counts))
