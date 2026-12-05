## 193 §7（作者「让所有已实装的能力标注」）：信仰窗也列这位神的道具的赐福效果（独有道具写名字、赐福版合成一行；作者 2026-11-30 起不分阶），
## 信力来源后面加包内转化一句
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")


static func _text(def: FaithDef, items: ItemDatabase) -> String:
	return Glossary.strip_bbcode(String(FaithTooltip.describe_full(def, null, null, items).get("text", "")))


static func run_item_tiers(t: TestCase) -> void:
	t.begin("193 §7 · 狩猎之神：长弓的赐福效果进了赐福之物；新教没有这一段；蛮神的 perk 行不变、多出它的道具行；转化一句")
	var c := CS._content()
	var defs := FaithDef.load_all()
	var hunt: FaithDef = defs.get(&"hunt", null)
	t.not_null(hunt, "有狩猎之神")
	if hunt == null:
		return
	var groups := FaithTooltip.item_groups(hunt, c.items)
	var plus4 := false
	for g in groups:
		if not String(g["name"]).contains("长弓"):
			continue
		for l in g["lines"]:
			plus4 = plus4 or String(l).contains("+4")
	t.check(plus4, "长弓 伤害 +4（%s）" % str(groups))
	var full := FaithTooltip.describe_full(hunt, null, null, c.items)
	# 信仰重构 C：狩猎之神有了各级效果（拆解）—— 第一段是它，第二段才是赐福之物（257）
	t.check(Glossary.strip_bbcode(String(full["sections"][0])).contains("拆解"), "第一段是各级效果：拆解")
	t.check(full["sections"].size() > 1 and Glossary.strip_bbcode(String(full["sections"][1])).contains("长弓"), "第二段是赐福之物，写着长弓")
	t.check(not Glossary.strip_bbcode(String(FaithTooltip.describe_full(hunt)["sections"][0])).contains("长弓"), "不给道具库：照旧（没有这一段）")
	var church: FaithDef = defs.get(&"church", null)
	if church != null:
		t.check(not _text(church, c.items).contains("Lv."), "新教：没有阶号")
	var brute: FaithDef = defs.get(&"brute", null)
	if brute != null:
		var text := _text(brute, c.items)
		for pk in brute.perks:
			var line := (pk as FaithPerk).summary_for(brute)
			if line != "":
				t.check(text.contains(Glossary.strip_bbcode(line).substr(0, 6)), "perk 行还在：%s" % line.substr(0, 10))
		t.check(text.contains("胫骨大棒") and text.contains(FaithTooltip.blessed_name()), "多出胫骨大棒与赐福版的行")
		var blessed := 0
		for g in FaithTooltip.item_groups(brute, c.items):
			if String(g["name"]) != FaithTooltip.blessed_name():
				continue
			for l in g["lines"]:
				if String(l).begins_with("伤害 +10%"):
					blessed += 1
		t.eq(blessed, 1, "十几件赐福版同一句只列一行")
		t.check(text.contains("每走一步") and text.contains("8% 随机一件道具转为赐福版"), "转化一句（8%，446 起每步一次随机一件；257 起两列：事 / 所得）")
		t.eq(FaithTooltip.convert_parts(brute)[1], "8% 随机一件道具转为赐福版", "转化百分数 8（报告 446）")
	t.check(FaithTooltip.convert_parts(hunt).is_empty(), "狩猎之神没有赐福模板：不写转化")
