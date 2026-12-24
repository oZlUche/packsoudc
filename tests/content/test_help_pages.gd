## 125（作者定）：百科机制页首批全文 —— 六个分类（含 114 的「合成」），order 连续、相关能跳、目录有序、搜得到。467 起页的清单不写死（百科编辑器能加删页）
extends RefCounted

## 467：页的清单不再写死 —— 作者在百科编辑器里加页、删页不该把测试弄红。这里只守规矩：分类合法、先后连续、目录按先后排
static func _by_category(help: Array) -> Dictionary:
	var out := {}
	for cat in HelpPageDef.CATEGORIES:
		out[cat] = []
	for h in help:
		var def := h as HelpPageDef
		if out.has(String(def.category)):
			(out[String(def.category)] as Array).append(def)
	for cat in out:
		(out[cat] as Array).sort_custom(func(a: HelpPageDef, b: HelpPageDef) -> bool: return a.order < b.order)
	return out


static func run(t: TestCase) -> void:
	var help := GameFlow.load_help_pages()
	var db := ItemDatabase.new()
	db.load_dir()
	var book := Encyclopedia.build(help, db)
	var by_id := {}
	for h in help:
		by_id[String((h as HelpPageDef).id)] = h

	var by_cat := _by_category(help)
	t.begin("机制页：每页的分类都合法")
	var total := 0
	for cat in by_cat:
		total += (by_cat[cat] as Array).size()
	t.check(help.size() > 0, "有机制页")
	t.eq(total, help.size(), "每一页都在清单上的分类里")

	t.begin("125 · 每个分类的 order 从零连续、不撞位，目录按 order 排")
	var toc := book.toc()
	for cat in by_cat:
		var orders: Array[int] = []
		var ids: Array = []
		for def in by_cat[cat]:
			orders.append((def as HelpPageDef).order)
			ids.append(String((def as HelpPageDef).id))
			t.check((def as HelpPageDef).group == &"" or (HelpPageDef.GROUPS.get(cat, []) as Array).has(String((def as HelpPageDef).group)), "%s 的小组在清单里" % (def as HelpPageDef).id)
		var want: Array[int] = []
		for i in orders.size():
			want.append(i)
		t.eq(orders, want, "%s：order 连续" % cat)
		var listed: Array = []
		for sec in toc:
			if String(sec["category"]) == cat:
				for g in sec["groups"]:
					listed.append_array(g["ids"])
					t.check((g["ids"] as Array).size() <= 15, "%s %s 不超过十五页" % [cat, g["group"]])
		t.eq(listed, ids, "%s：目录顺序" % cat)
	var cats: Array[String] = []
	for sec in toc:
		cats.append(String(sec["category"]))
	var nonempty: Array[String] = []
	for cat in HelpPageDef.CATEGORIES:
		if not (by_cat[cat] as Array).is_empty():
			nonempty.append(cat)
	t.eq(cats.slice(0, nonempty.size()), nonempty, "机制页分类按清单顺序排在前面")

	t.begin("125 · related 都能跳（页 id 或词条名），see_items 都在库里，正文无裸数字")
	for h in help:
		var def := h as HelpPageDef
		for r in def.related:
			t.check(book.has_page(r) or book.page_for(r) != "" or book.has_page("term:" + r), "%s 的相关「%s」能跳" % [def.id, r])
		for item_id in def.see_items:
			t.not_null(db.get_def(item_id), "%s 的相关道具 %s 在库里" % [def.id, item_id])
		t.eq(TextLint.scan({"text": def.text}).size(), 0, "%s：正文没有裸数字" % def.id)
		t.check(not def.text.contains("<!--") and not def.text.contains("待核"), "%s：没有待核注释" % def.id)

	t.begin("125 · 搜索：「护甲」命中护甲页与词条页；「地上」命中地上页")
	var hits := book.search("护甲", {"_items": db})
	if by_id.has("armor"):
		t.check(hits.has("armor"), "护甲页")
	t.check(hits.has("term:护甲"), "护甲词条")
	if by_id.has("staging_zone"):
		t.check(book.search("地上", {"_items": db}).has("staging_zone"), "地上页")


static func run_single_bucket_wording(t: TestCase) -> void:
	t.begin("审查 D1 · 战斗页跟 133 单一乘区一致：不再写「四类乘区」「同区相加、跨区相乘」")
	var by_id := {}
	for h in GameFlow.load_help_pages():
		by_id[String((h as HelpPageDef).id)] = h
	for id in ["multipliers", "haste", "direct_damage_and_block"]:
		var page: HelpPageDef = by_id.get(id, null)
		t.not_null(page, "%s 在" % id)
		if page == null:
			continue
		var text := String(page.text)
		for stale in ["四类", "物理增伤", "元素增伤", "跨区", "不同乘区", "自己的乘区"]:
			t.check(not text.contains(stale), "%s 不再写「%s」" % [id, stale])
	var m: HelpPageDef = by_id.get("multipliers", null)
	if m != null:
		t.check(String(m.text).contains("只有一个乘区") and String(m.text).contains("先相加"), "乘区页写的是一个乘区、乘算先相加")
