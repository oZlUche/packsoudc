## 作者 12-05：钉住窗开「中毒」子窗，名字「中毒」里的「毒」被「毒」标签单独标成关键词（紫色下划线，点开只是标签说明）。
## 子窗不链自己，但自己的名字也要挡住，别让更短的词把它切开；百科正文同理。
extends RefCounted


static func run(t: TestCase) -> void:
	t.begin("子窗名字 · 关键词子窗：自己的名字不被短词切开（「中毒」里的「毒」）")
	var terms := {
		"buff:poison": {"name": "中毒", "text": "中毒　减益\n每秒受到 1 点毒素伤害，毒", "style": "poison"},
		"short": {"name": "毒", "text": "", "style": "term"},
	}
	var bb := String(HoverTip.term_parts(terms, "buff:poison")["bb"])
	t.check(not bb.contains("[u]毒[/u]中") and not bb.contains("中[url"), "名字「中毒」里没有切出「毒」（%s）" % bb)
	t.eq(bb.count("[url=term:short]"), 1, "名字之外单独出现的「毒」照样标")
	t.check(Glossary.strip_bbcode(bb).contains("中毒　减益"), "名字原样留下")

	# 作者 12-05：名字不带下划线，有百科页就点了直接去百科
	HoverTip.codex_page = func(n: String) -> String: return "buff:poison" if n == "中毒" else ""
	var linked := String(HoverTip.term_parts(terms, "buff:poison")["bb"])
	HoverTip.codex_page = Callable()
	t.check(linked.contains("[url=%sbuff:poison]中毒[/url]" % HoverTip.CODEX_META), "名字是百科链接（%s）" % linked)
	t.check(not linked.contains("[u]中毒") and not linked.contains("[u]毒[/u]中"), "名字不带下划线")
	t.eq(linked.count("[url=term:short]"), 1, "名字外的「毒」照旧")

	var plain := Glossary.wrap_terms("中毒，毒", ["毒"] as Array[String], func(w: String) -> String: return "<%s>" % w, ["中毒"] as Array[String])
	t.eq(plain, "中毒，<毒>", "wrap_terms 的 keep：挡住不包，短词只包外面的")

	t.begin("子窗名字 · 毒药瓶：钉住开「中毒」子窗，名字整块不带链接")
	var db := ItemDatabase.new()
	db.load_dir()
	var full := ItemTooltip.describe_full(ItemInstance.create(db.get_def(&"poison_vial")))
	var all: Dictionary = full["terms"]
	var buff_id := ""
	for k in all:
		if String(all[k]["name"]) == "中毒":
			buff_id = String(k)
	t.check(buff_id != "", "毒药瓶认得「中毒」词条")
	if buff_id == "":
		return
	var child := String(HoverTip.term_parts(all, buff_id)["bb"])
	t.check(not child.contains("[u]毒[/u]"), "子窗里没有单独标出的「毒」（%s）" % child)

	t.begin("作者 12-06 · 中毒：说明在效果前、伤害写每层基础值；标签不在子窗字里标成关键词")
	var poison: BuffDef = ContentLibrary.buffs()[&"poison"]
	var desc := Glossary.strip_bbcode(Glossary.describe_buff(poison))
	t.check(desc.contains("毒属性持续伤害，可以叠加\n每层每秒受到 1 点毒素伤害"), "说明 + 每层基础伤害（%s）" % desc)
	var five := Glossary.strip_bbcode(Glossary.describe_buff(poison, 5))
	t.check(five.contains("每秒受到 5 点毒素伤害（每层 1 点）"), "战斗中 5 层：合计 + 每层（%s）" % five)
	t.check(not child.contains("[url=term:tag:"), "子窗里没有标签关键词（%s）" % child)
