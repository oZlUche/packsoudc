extends RefCounted
## MOD-407：说明词条匹配与链接目标。长短词嵌套、同词多次、同名附加词、保留词与候选重叠、中英切换、已有标签参数、未闭合括号、
## 禁用提示；逐项核标记前后纯文本、目标 id、标签成对与误链。真实全部固定词条的解释文字中英各过一遍。不含百科搜索排序。

const K := preload("res://core/run/mod_407/mod407_keys.gd")
const L := preload("res://core/run/mod_407/mod407_links.gd")


static func _ok(t: TestCase, r: Dictionary, tag: String) -> void:
	t.check(r["same"] and r["plain_same"] and r["tags_paired"] and (r["wrong"] as Array).is_empty(), "%s：链接与区间清单一致、纯文本不变、标签成对、无误链（%s）" % [tag, r["marked"]])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-407 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "1"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(L.detail("护甲", {}, [], "", {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(L.detail("护甲")["same"], "缺键：照常出表")


static func run_nest(t: TestCase) -> void:
	t.begin("MOD-407 · 长短词嵌套与同词多次：长词先占，短词只在空处成链；terms_in 会列出只嵌在长词里的短词")
	var r := L.check("中毒与毒", {"毒": "短词"})
	_ok(t, r, "中毒与毒")
	t.eq((r["want"] as Array).map(func(d: Dictionary) -> String: return d["word"]), ["中毒", "毒"], "长词「中毒」、独立的「毒」各一条")
	var only := L.check("只说中毒", {"毒": "短词"})
	_ok(t, only, "只说中毒")
	t.eq(only["listed_only"], ["毒"], "「毒」只嵌在「中毒」里：terms_in 列出、页上没标（侧窗会多一条）")
	var twice := L.check("护甲护甲，再加护甲")
	_ok(t, twice, "同词多次")
	t.eq((twice["want"] as Array).size(), 3, "同一个词出现 3 次各成一条链接")
	t.eq(Glossary.terms_in("护甲护甲").size(), 1, "terms_in 同一个词只列一次")


static func run_extra(t: TestCase) -> void:
	t.begin("MOD-407 · 同名附加词压过固定词条；保留词与候选重叠；禁用提示的词不标")
	var r := L.check("护甲很厚", {"护甲": {"id": "buff:q_armor", "text": "附加的解释"}})
	_ok(t, r, "同名附加词")
	t.eq(r["want"], [{"target": "term:buff:q_armor", "word": "护甲"}], "同名：链接到附加词的 id")
	var kr := L.check("中毒加毒", {"毒": "短词"}, ["中毒"] as Array[String])
	t.eq([(kr["spans"] as Array).map(func(s: Dictionary) -> String: return s["kind"]), kr["got"]], [["link", "link"], [{"target": "term:中毒", "word": "中毒"}, {"target": "term:毒", "word": "毒"}]], "保留词同时也是候选：照样成链接（候选优先）")
	var ko := L.check("中毒加毒", {"毒": "短词"}, ["中毒加"] as Array[String])
	_ok(t, ko, "保留词盖住候选")
	t.eq(ko["got"], [{"target": "term:毒", "word": "毒"}], "保留词「中毒加」占位：里面的「中毒」「毒」都不标，只剩后一个「毒」")
	var off := L.check("开战时获得护甲")
	_ok(t, off, "禁用提示")
	t.check(not off["terms"].has("开战时") and off["terms"].has("护甲"), "「开战时」提示关了：不认、不标；「护甲」照标（%s）" % str(off["terms"]))


static func run_lang(t: TestCase) -> void:
	t.begin("MOD-407 · 中英切换：英文正文认英文名，目标 id 仍是中文键；语言用完恢复")
	var en := L.check("Gain Armor and deal True damage.", {}, [], "en")
	_ok(t, en, "英文")
	t.eq(en["want"], [{"target": "term:护甲", "word": "Armor"}, {"target": "term:真实伤害", "word": "True damage"}], "英文名 → 中文键")
	t.eq(L.check("Gain Armor", {}, [], "zh")["terms"], [], "中文界面不认英文名")
	t.eq(UiText.lang, "zh", "语言已恢复")


static func run_tags(t: TestCase) -> void:
	t.begin("MOD-407 · 已有标签参数与未闭合括号")
	var r := L.check("[url=term:护甲]护甲[/url]与护甲")
	t.eq([r["plain_same"], r["tags_paired"]], [true, true], "参数里的「护甲」不动，纯文本不变、标签成对")
	t.eq(r["nested"], 1, "已有链接里的「护甲」又被包了一层：嵌套 1 处（只记）")
	var p := L.check("[color=red]护甲[/color]")
	_ok(t, p, "颜色标签参数")
	var u := L.check("护甲 [b 护甲")
	t.eq([u["same"], u["tags_paired"], (u["want"] as Array).size()], [true, true, 2], "未闭合的「[」之后整段当文字：两处都成链")
	t.eq([u["plain_same"], TextTemplate.strip_bbcode(u["marked"])], [false, "护甲 护甲"], "标记后「[b 」与新加的链接拼成一个标签头，去标签时「[b 」被一起吃掉（只记）")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-407 · 真实全部固定词条的解释文字中英：链接、纯文本、标签、误链")
	var bad: Array = []
	var listed := {}
	var nested := 0
	var n := 0
	for lang in ["zh", "en"]:
		var keep := UiText.lang
		UiText.lang = lang
		var texts: Array = Glossary.TERMS.keys().map(func(k: String) -> String: return Glossary.term_text(k))
		UiText.lang = keep
		for text in texts:
			n += 1
			var r := L.check(text, {}, [], lang)
			if not (r["same"] and r["plain_same"] and r["tags_paired"] and (r["wrong"] as Array).is_empty()):
				bad.append([lang, text.left(20), r["want"].size(), r["got"].size()])
			nested += int(r["nested"])
			for w in r["listed_only"]:
				listed["%s:%s" % [lang, w]] = true
	t.check(n > 0, "解释文字 %d 段" % n)
	t.eq(bad.slice(0, 4), [], "全部一致（%d 段不一致）" % bad.size())
	t.eq(nested, 0, "没有嵌套链接")
	print("  · " + "只嵌在长词里、列出却没标的词：%s" % str(listed.keys()))
