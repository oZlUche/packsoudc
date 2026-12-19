## MOD-395（QA-Entrust-Coverage#main342-395）：百科检索与正文共用反应发现条件。
## 没引发过的反应页只能按标题、元素组合、未触发提示搜到，隐藏的效果词搜不到；引发过恢复全文；无发现回调与正文一致。
## 新档 / 已发现档、中英、三档字号，经 GameFlow 的百科与真实百科屏的检索框。
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")

const ID := "reaction:fire_ice"
const HIDDEN := {"zh": "削减的护甲", "en": "Deals no damage"}


static func _flow(prefix: String, keep: bool = false) -> GameFlow:
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, prefix, 0.0, null, keep)
	f.help_pages = GameFlow.load_help_pages()
	return f


static func _screen(f: GameFlow, root: Window) -> Control:
	var sc = load("res://ui/game/encyclopedia_screen.gd").new()
	sc.flow = f
	sc.font = UiPalette.cjk_font()
	root.add_child(sc)
	sc.open({})
	return sc


## 百科屏检索框里输 [param q]，目录列出的页
static func _listed(f: GameFlow, root: Window, q: String) -> Array[String]:
	var sc: Control = _screen(f, root)
	sc.set_query(q)
	var out: Array[String] = sc.listed()
	sc.free()
	return out


static func _plain(book: Encyclopedia, id: String) -> String:
	return TextTemplate.strip_bbcode(book.render(id))


static func frame_new_and_found(t: TestCase, root: Window) -> void:
	t.begin("MOD-395 · 新档：隐藏效果词搜不到淬裂、标题 / 元素 / 未触发提示搜得到；同会话引发后全文搜得到；中英 × 三档字号，书与百科屏一致")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for tier in [&"small", &"medium", &"large"]:
			UiTheme.with_text_size(tier, func():
				var tag := "%s %s" % [lang, tier]
				var f := _flow("q395")
				var book := f.encyclopedia()
				var hidden: String = HIDDEN[lang]
				t.check(book.page(ID).size() > 0 and String(book.page(ID)["text"]).contains(hidden), "%s：原文里有「%s」" % [tag, hidden])
				t.check(not _plain(book, ID).contains(hidden), "%s：没引发过，正文不写效果" % tag)
				t.check(not book.search(hidden).has(ID), "%s：搜「%s」不命中淬裂" % [tag, hidden])
				t.check(not _listed(f, root, hidden).has(ID), "%s：百科屏检索框也不列" % tag)
				var title := String(book.page(ID)["title"])
				t.check(book.search(title).has(ID) and _listed(f, root, title).has(ID), "%s：标题「%s」命中" % [tag, title])
				var pair := Encyclopedia.pair_line(ReactionResolver.by_id(&"fire_ice"))
				t.check(book.search(pair).has(ID), "%s：元素组合「%s」命中" % [tag, pair])
				t.check(book.search(UiText.t("codex.not_triggered")).has(ID), "%s：未触发提示命中" % tag)
				t.eq(book.search("   "), [] as Array[String], "%s：空查询没有结果" % tag)
				f.meta.note_reactions([&"fire_ice"])     # 同一会话里引发了（局外记账）
				t.check(_plain(book, ID).contains(hidden), "%s：引发后正文写效果" % tag)
				t.check(book.search(hidden).has(ID) and _listed(f, root, hidden).has(ID), "%s：引发后搜「%s」命中" % [tag, hidden])
				S.cleanup("q395"))
	UiText.lang = keep_lang


static func frame_found_save(t: TestCase, root: Window) -> void:
	t.begin("MOD-395 · 已发现档存读重开：引发过的全文搜得到；没引发过的别的反应仍按显示文字；新档重开仍搜不到")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var f := _flow("q395s")
		f.meta.note_reactions([&"fire_ice"])
		t.check(MetaSave.write(f.meta, f.meta_path) == OK, "%s：存局外档" % lang)
		var again := _flow("q395s", true)
		t.check(again.meta.reaction_seen(&"fire_ice"), "%s：读回记着淬裂" % lang)
		var book := again.encyclopedia()
		var hidden: String = HIDDEN[lang]
		t.check(book.search(hidden).has(ID) and _listed(again, root, hidden).has(ID), "%s：重开后搜「%s」命中" % [lang, hidden])
		var other := "reaction:fire_poison"
		var desc := Glossary.strip_bbcode(Names.description_of(ReactionResolver.by_id(&"fire_poison"))).strip_edges()
		var word := desc.substr(0, mini(6, desc.length()))
		t.check(word != "" and not book.search(word).has(other), "%s：没引发过的爆燃按说明「%s」搜不到" % [lang, word])
		S.cleanup("q395s")
		var fresh := _flow("q395s")
		t.check(not fresh.encyclopedia().search(hidden).has(ID), "%s：新档重开仍搜不到" % lang)
		S.cleanup("q395s")
	UiText.lang = keep_lang


static func run_plain_pages(t: TestCase) -> void:
	t.begin("MOD-395 · 无发现回调（编辑器 / 测试）照旧全文；非反应页照旧全文；排序标题在前")
	var db := ItemDatabase.new()
	db.load_dir()
	var book := Encyclopedia.build(GameFlow.load_help_pages(), db)
	t.check(not book.reaction_lit.is_valid() and book.search("削减的护甲").has(ID), "无回调：效果词命中（与正文一致）")
	t.check(_plain(book, ID).contains("削减的护甲"), "无回调：正文写效果")
	book.reaction_lit = func(_id: StringName) -> bool: return false
	var nonreact := ""
	var probe := ""
	for id in book.ids():
		if id.begins_with("reaction:"):
			continue
		var txt := TextTemplate.strip_bbcode(TextTemplate.plain(HelpPageDef.strip_marks(String(book.page(id)["text"])))).strip_edges()
		if txt.length() >= 12 and not String(book.page(id)["title"]).contains(txt.substr(4, 6)):
			nonreact = id
			probe = txt.substr(4, 6)
			break
	t.check(nonreact != "" and book.search(probe).has(nonreact), "非反应页「%s」照旧按正文命中（%s）" % [probe, nonreact])
	var hits := book.search("淬裂")
	t.check(not hits.is_empty() and hits[0] == ID, "标题命中排在前面")
