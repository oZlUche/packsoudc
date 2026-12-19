## MOD-401：属性表状态引用与可见行（[Mod401StatRefs]）。引用分类 → 源头名 → 表里显示名 → 页面第几格；
## 回调次数与次序、分隔符、中英切换；省略与错误替换分开记。不改状态表、术语表和翻译。
extends RefCounted

const M := preload("res://core/text/mod_401/mod401_stat_refs.gd")


static func _kinds(v: Dictionary, side: String) -> Array:
	return (v["refs"][side] as Array).map(func(p): return p["kind"])


static func run_axis(t: TestCase) -> void:
	t.begin("MOD-401 · 同轴两向：+/- 同一条轴，两个名字不同，都和源头一致")
	UiText.lang = "zh"
	var pos := M.parse_ref("+attack_speed")
	var neg := M.parse_ref("-attack_speed")
	t.eq([pos["kind"], neg["kind"], pos["key"], neg["key"]], [M.AXIS_POS, M.AXIS_NEG, "attack_speed", "attack_speed"], "分类和轴")
	t.check(bool(pos["found"]) and bool(neg["found"]) and pos["shown"] != neg["shown"], "两向都找到、名字不同（%s / %s）" % [pos["shown"], neg["shown"]])
	t.eq([pos["shown"], neg["shown"]], [StatAxes.name_of(&"attack_speed", 1), StatAxes.name_of(&"attack_speed", -1)], "和 StatAxes.name_of 一致")
	t.check(not bool(pos["wrong"]) and not bool(neg["wrong"]), "没有错误替换")


static func run_mixed(t: TestCase) -> void:
	t.begin("MOD-401 · 混合引用与缺定义：轴 / 术语 / 状态留下，缺轴、缺术语、缺状态、认不出、空串都省略，不算错误替换")
	UiText.lang = "zh"
	var row := {"name": {"zh": "混合", "en": "Mixed"}, "text": {"zh": "x", "en": "x"},
		"good": ["+block", "term:吃力", "buff:numb"], "bad": ["+mod401_nope", "term:mod401无", "buff:mod401_nope", "x:y", ""]}
	var v := M.row_view(row)
	t.eq(_kinds(v, "good"), [M.AXIS_POS, M.TERM, M.BUFF], "正面三类")
	t.eq(_kinds(v, "bad"), [M.AXIS_POS, M.TERM, M.BUFF, M.UNKNOWN, M.UNKNOWN], "负面：缺的照样分类，x:y 和空串认不出")
	t.eq((v["kept"]["good"] as Array).size(), 3, "正面三个都留下")
	t.eq(v["kept"]["bad"], [], "负面全省略")
	t.eq(v["omitted"], ["+mod401_nope", "term:mod401无", "buff:mod401_nope", "x:y", ""], "省略逐个列出")
	t.eq(v["wrong"], [], "没有错误替换")
	t.eq(v["name_from"], M.NAME_OWN, "行名来自自带 name")
	t.eq(StatTable.refs_text(row["good"]), "、".join(v["kept"]["good"]), "refs_text = 留下的按次序用顿号连")
	t.eq(StatTable.refs_text(row["bad"]), "", "全省略的一侧给空")


static func run_page(t: TestCase) -> void:
	t.begin("MOD-401 · 整页（中文）：回调次数和次序 = 行名 → 正面 → 负面逐行；说明回调每行一次；每格内容和位置对上；全空行是「—」")
	var r := M.walk_in("zh", func(n): return "<" + n + ">", func(n): return "{" + n + "}")
	t.check(bool(r["order_ok"]), "名字回调 %d 次、说明回调 %d 次，次序对上" % [(r["whole_calls"] as Array).size(), (r["body_calls"] as Array).size()])
	t.eq((r["body_calls"] as Array).size(), StatTable.ROWS.size(), "说明回调每行一次")
	t.check(bool(r["cells_ok"]) and bool(r["sep_ok"]), "每格内容对上、多名一格用顿号")
	t.eq(r["cell_count"], 4 * (StatTable.ROWS.size() + 1), "表头 + 每行 4 格")
	var armor: Dictionary = r["rows"][2]
	t.eq([armor["cells"]["good"], armor["cells"]["bad"], armor["at"]["good"]], ["—", "—", 14], "护甲行正负都空：「—」，正面在第 14 格")
	var dmg: Dictionary = r["rows"][14]
	t.eq([dmg["name_from"], dmg["cells"]["name"]], [M.NAME_DTYPE, "<" + DamageTypes.name_of(&"physical") + "伤害>"], "物理那行：伤害类型名 + 「伤害」，整个包一次")
	var omitted := 0
	var wrong := 0
	for v in r["rows"]:
		omitted += (v["omitted"] as Array).size()
		wrong += (v["wrong"] as Array).size()
	t.eq([omitted, wrong], [0, 0], "正式表：没有省略、没有错误替换")


static func run_lang(t: TestCase) -> void:
	t.begin("MOD-401 · 切到英文：分隔符换成英文的「, 」、表头和行名跟着换；走完语言换回原来的")
	UiText.lang = "zh"
	var zh := M.walk_in("zh")
	var en := M.walk_in("en")
	t.eq(UiText.lang, "zh", "语言换回中文")
	t.check(bool(en["cells_ok"]) and bool(en["sep_ok"]), "英文每格对上，多名用「, 」分开")
	t.check(String(en["page"]).contains("[b]Stat[/b]") and String(zh["page"]).contains("[b]属性[/b]"), "表头随语言")
	t.check(not String(en["rows"][14]["cells"]["name"]).contains("伤害") and String(en["rows"][14]["cells"]["name"]).ends_with(" damage"), "物理那行英文名带 damage")
	t.eq(en["rows"][11]["cells"]["name"], "Damage taken", "自带名字的行取英文")
	t.check(zh["whole_calls"] == [] and zh["body_calls"] == [], "不传回调：一次都没调")


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-401 · 同名不同引用：列出所有显示名相同但引用不同的组，每组都确实同名")
	var r := M.walk_in("zh")
	var groups := M.same_name(r["rows"])
	var ok := true
	for n in groups:
		for ref in groups[n]:
			ok = ok and StatTable.ref_name(String(ref)) == n
	t.check(ok, "每组的引用都显示成这个名字（%s）" % [groups])
	var syn := M.same_name([M.row_view({"name": {"zh": "a"}, "text": {"zh": ""}, "good": ["+attack_speed"], "bad": ["+attack_speed", "-attack_speed"]})])
	t.eq(syn, {}, "同一个引用出现两次不算；两向名字不同也不算")


static func run_readonly(t: TestCase) -> void:
	t.begin("MOD-401 · 只读：中英各走一遍后，属性表行、术语表都不变")
	var before := JSON.stringify([StatTable.ROWS, Glossary.TERMS])
	M.walk_in("zh", func(n): return n, func(n): return n)
	M.walk_in("en", func(n): return n, func(n): return n)
	t.eq(JSON.stringify([StatTable.ROWS, Glossary.TERMS]), before, "没变")
