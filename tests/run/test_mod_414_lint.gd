## MOD-414：说明文字可见数字的逐段归类与原 TextLint.scan / message 对照（漏检、误报、路径）；负例只在内存里造
extends RefCounted

const X := preload("res://core/run/mod_414/mod414_lint.gd")


static func _kinds(text: String) -> Array:
	return X.segments(text).map(func(s: Dictionary) -> String: return s["kind"])


static func _paths(list: Array) -> Array:
	var out: Array = list.map(func(h: Dictionary) -> String: return String(h["path"]))
	out.sort()
	return out


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原检查照出；未知键留；存读回")
	t.eq(String(X.look("3 秒")["why"]), "", "缺省开")
	var off := X.look("3 秒", {"text.number_lint_detail": false})
	t.check(off["why"] == "off" and bool(off["host"]) and not off.has("segments"), "关：原检查照出")
	t.eq(String(X.look("3", {"text.number_lint_detail": 1})["why"]), "invalid", "非布尔")
	var c := Mod414Config.from({"text.number_lint_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod414Run.restore(JSON.parse_string(JSON.stringify(Mod414Run.save(c)))).why(), "off", "存读回")


static func run_segments(t: TestCase) -> void:
	t.begin("切段：模板参数、按键、样式参数、非标签方括号、半截括号与正文分开")
	t.eq(_kinds("造成 {dmg} 点[color=#ff3300]伤害[/color]，按 [key=rotate_cw]"), ["body", "param", "body", "style", "body", "style", "body", "key"], "混排")
	t.eq(_kinds("[开战时] 加速"), ["bracket", "body"], "非标签方括号算正文")
	t.eq(_kinds("持续 [3 秒"), ["body", "open"], "半截方括号")
	t.eq(_kinds("{dmg 点"), ["open"], "半截花括号")
	t.eq(_kinds("[key=slot_1]"), ["bracket"], "按键名带数字：不是合法按键标记，原样显示")
	t.eq(_kinds("[font_size=24]大[/font_size]"), ["style", "body", "style"], "带数字的样式参数")


static func run_numbers(t: TestCase) -> void:
	t.begin("逐类：负小数、百分号、汉字数、全角、色值、参数里的数、样式里的数；原检查是否判出")
	var cases := [
		["减少 -0.5 秒", true, true, "负小数"],
		["提高 25%", true, true, "百分号"],
		["三秒一下", false, false, "汉字数不算"],
		["{dmg} 点伤害", false, false, "模板参数"],
		["[color=#ff3300]红[/color]", false, false, "样式里的色值"],
		["[font_size=24]大[/font_size]", false, false, "样式里的字号"],
		["颜色 #ff3300 的字", true, true, "正文色值"],
		["持续 [3 秒", true, true, "半截括号：数字可见，原也判出"],
		["{dmg 点 2 次", true, true, "半截花括号"],
		["[第 3 阶段] 开始", true, false, "非标签方括号里的数：可见，原剥掉 = 漏检"],
		["按 [key=slot_1]", true, false, "非法按键标记里的数：原样显示，原剥掉 = 漏检"],
		["持续３秒", true, false, "全角数字：原只认半角 = 漏检"],
	]
	for c in cases:
		var text: String = c[0]
		t.check(X.should_flag(text) == bool(c[1]) and TextLint.has_bare_number(text) == bool(c[2]), "%s：应查 %s / 原 %s" % [c[3], c[1], c[2]])
	var ns := X.numbers("减少 -0.5 秒，提高 25%，颜色 #ff3300，三秒，３")
	t.eq(ns.map(func(n: Dictionary) -> String: return n["kind"]), ["number", "number", "color", "hanzi", "fullwidth"], "数的种类")
	t.eq(ns.map(func(n: Dictionary) -> String: return n["s"]), ["-0.5", "25%", "#ff3300", "三", "３"], "数的原样")


static func run_paths(t: TestCase) -> void:
	t.begin("路径：嵌套选项、双语字典、数组下标；原路径能反查回原字段与语言")
	var data := {"id": "ev_3", "value": 12, "options": [
		{"label": "走 2 步", "next": "n2"},
		{"labels": {"zh": "走 3 步", "en": "Walk 3"}, "result": {"text": "得 {gold} 金"}},
		{"label": "停", "sub": [{"description": "等 5 秒"}]},
	]}
	var c := X.compare(data, "events/ev_3.json")
	t.eq(_paths(c["host"]), ["options[0].label", "options[1].labels.en", "options[1].labels.zh", "options[2].sub[0].description"], "原命中路径")
	t.check(bool(c["same"]) and (c["bad_msg"] as Array).is_empty(), "独立与原一致、路径可反查、提示含路径与原文")
	var en: Dictionary = (c["mine"] as Array).filter(func(e: Dictionary) -> bool: return e["path"] == "options[1].labels.en")[0]
	t.eq(String(en["lang"]), "en", "语言记在路径尾")
	t.check((c["other"] as Array).is_empty() and int(c["seen"]) == 6, "id / value / next 里的数不属于说明：不查（说明串共 6 段）")
	var root := X.compare([{"text": "1 次"}], "x.json")
	t.eq(_paths(root["host"]), ["[0].text"], "根是数组")


static func run_gaps(t: TestCase) -> void:
	t.begin("覆盖缺口：单数键挂双语字典、复数键挂字符串 / 数组、说明键挂数组、键名带点、其他可见键")
	var c := X.compare({"text": {"zh": "3 秒", "en": "3 s"}})
	t.check((c["host"] as Array).is_empty() and _paths(c["miss"]) == ["text.en", "text.zh"], "单数键挂双语字典：原漏检两条")
	c = X.compare({"descriptions": "持续 4 秒"})
	t.check((c["host"] as Array).is_empty() and _paths(c["miss"]) == ["descriptions"], "复数键挂字符串：原漏检")
	c = X.compare({"texts": {"zh": ["第 1 句", "第二句"]}})
	t.check((c["host"] as Array).is_empty() and _paths(c["miss"]) == ["texts.zh[0]"], "复数键里语言挂数组：原漏检")
	c = X.compare({"text": ["第 1 句"]})
	t.check((c["host"] as Array).is_empty() and _paths(c["miss"]) == ["text[0]"], "说明键挂数组：原漏检")
	c = X.compare({"a.b": {"note": "2 次"}})
	t.check((c["host"] as Array).size() == 1 and (c["bad_path"] as Array).size() == 1 and (c["extra"] as Array).is_empty(), "键名带点：原路径 a.b.note 反查不回原字段")
	c = X.compare({"x": {"a": {"b": {"note": "7"}}}, "x.a": {"b": {"note": "8"}}})
	var hp := _paths(c["host"])
	t.check(hp.size() == 2 and hp[0] == hp[1], "两处不同字段拼出同一条路径 x.a.b.note（歧义）")
	c = X.compare({"name": "第 2 号", "title": "3 层", "lines": ["说 4 句"]})
	t.check((c["host"] as Array).is_empty() and (c["miss"] as Array).is_empty() and _paths(c["other"]) == ["lines[0]", "name", "title"], "名字 / 标题 / 台词也可见：原不查，单列不算漏检")


static func run_message(t: TestCase) -> void:
	t.begin("提示：原 message 带文件、路径与原文；多行原文会把提示拆成多行")
	var c := X.compare({"note": "一行 3 个"}, "items/a.json")
	t.check((c["bad_msg"] as Array).is_empty(), "单行原文")
	t.check(TextLint.message("items/a.json", c["host"][0]).begins_with("items/a.json note："), "文件与路径在前")
	c = X.compare({"note": "第一行\n第 2 行"}, "items/b.json")
	t.eq((c["bad_msg"] as Array).size(), 1, "多行原文：提示跨行")


static func run_real(t: TestCase) -> void:
	t.begin("正式作者内容：逐份独立与原一致，原整库检查为零，其他可见键无数字")
	var s := X.scan_all()
	t.check(int(s["files"]) > 500 and int(s["seen"]) > 1000, "文件 %d 份、说明串 %d 段" % [int(s["files"]), int(s["seen"])])
	t.eq(int(s["host_all"]), 0, "原整库零条")
	t.eq((s["rows"] as Array).map(func(r: Dictionary) -> String: return r["where"]), [], "独立无漏检、无误报、无路径错、无其他可见数字")
	t.check(not TextLint.has_bare_number("三秒一下"), "复跑后原检查无残留状态")
