## MOD-415：多份内容导入诊断的来源、路径、严重度、空结果与三种输出的定位；输入只在内存里造，不落盘
extends RefCounted

const X := preload("res://core/run/mod_415/mod415_diag.gd")


static func _b(id: String) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/authoring/buffs/bleed.json"))
	d["id"] = id
	return d


static func _in(source: String, data: Dictionary, kind: String = "buffs") -> Dictionary:
	return {"source": source, "kind": kind, "data": data}


static func _samples() -> Array:
	var warn := _b("mod415_warn")
	warn["has_blurb"] = true
	warn["blurb"] = ""
	var deep := _b("mod415_deep")
	deep["rules"][0]["effects"][0]["zzz"] = 1
	var notype := _b("mod415_notype")
	notype["rules"][0]["trigger"].erase("type")
	var badtype := _b("mod415_badtype")
	badtype["rules"][0]["cadence"]["type"] = "mod415_nope"
	return [_in("a/ok.json", _b("mod415_ok")), _in("a/warn.json", warn), _in("a/deep.json", deep), _in("a/notype.json", notype),
		_in("a/badtype.json", badtype), _in("a/kind.json", {"id": "x"}, "mod415_kind"), _in("b/ok.json", _b("mod415_ok")),
		_in("c/noid.json", {"display_name": "无"})]


static func _row(b: Dictionary, src: String) -> Dictionary:
	return (b["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["source"] == src)[0]


static func _ref(id: String, target: String) -> Dictionary:
	var d := _b(id)
	d["rules"][0]["effects"] = [{"type": "apply_status", "buff": target, "target": "SELF"}]
	return d


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原导入照跑；未知键留；存读回")
	var inputs := [_in("a/ok.json", _b("mod415_ok"))]
	t.eq(String(X.look(inputs)["why"]), "", "缺省开")
	var off := X.look(inputs, {"content.import_diag_detail": false})
	t.check(off["why"] == "off" and bool(off["ok"]) and not off.has("locate"), "关：原导入照跑")
	t.eq(String(X.look(inputs, {"content.import_diag_detail": "1"})["why"]), "invalid", "非布尔")
	var c := Mod415Config.from({"content.import_diag_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod415Run.restore(JSON.parse_string(JSON.stringify(Mod415Run.save(c)))).why(), "off", "存读回")


static func run_levels(t: TestCase) -> void:
	t.begin("各级：成功 / 仅警告 / 深层数组错 / 缺类型 / 未知类型 / 未知种类 / 缺 id；ok、实得资源与诊断数")
	var b := X.run_batch(_samples())
	var want := {
		"a/ok.json": [true, true, 0, 0], "a/warn.json": [true, true, 0, 1], "a/deep.json": [false, true, 1, 0], "a/notype.json": [false, true, 1, 0],
		"a/badtype.json": [false, true, 1, 0], "a/kind.json": [false, false, 1, 0], "b/ok.json": [true, true, 0, 0], "c/noid.json": [false, true, 1, 0],
	}
	for src in want:
		var r := _row(b, src)
		t.eq([r["ok"], r["got"], r["errors"], r["warnings"]], want[src], src)
	t.eq([b["ok"], b["errors"], b["warnings"], b["got"], b["built"]], [false, 5, 1, 7, 3], "整批：有错 = 不通过；7 份有资源、3 份干净")
	t.check(X.summary_ok(b) and (b["report"] as ImportReport).summary() == "5 条错误，1 条警告", "摘要与逐份计数一致")
	var paths: Array = (_row(b, "a/deep.json")["entries"] as Array).map(func(e: Dictionary) -> String: return e["path"]) \
		+ (_row(b, "a/notype.json")["entries"] as Array).map(func(e: Dictionary) -> String: return e["path"]) \
		+ (_row(b, "a/badtype.json")["entries"] as Array).map(func(e: Dictionary) -> String: return e["path"]) \
		+ (_row(b, "a/kind.json")["entries"] as Array).map(func(e: Dictionary) -> String: return e["path"])
	t.eq(paths, ["rules[0].effects[0].zzz", "rules[0].trigger", "rules[0].cadence", ""], "深层路径带下标；未知种类空路径")
	t.check((_row(b, "a/deep.json")["entries"] as Array).all(func(e: Dictionary) -> bool: return e["source"] == "a/deep.json" and e["sev"] == "error"), "来源与严重度归到本份")
	t.eq(String(_row(b, "a/warn.json")["entries"][0]["sev"]), "warning", "仅警告：严重度 warning")
	t.check(String(_row(b, "a/badtype.json")["entries"][0]["message"]).contains("cooldown"), "未知类型：列出可用类型")


static func run_locate(t: TestCase) -> void:
	t.begin("定位：路径回到原字段；纯文本带来源与路径；富文本只有路径、不带来源；空路径与缺字段")
	var inputs := _samples()
	var b := X.run_batch(inputs)
	var loc := X.locate(b, inputs)
	t.eq(loc.size(), 6, "6 条诊断")
	var by := {}
	for l in loc:
		by[l["source"]] = l
	t.check(["a/deep.json", "a/notype.json", "a/badtype.json", "a/warn.json"].all(func(s: String) -> bool: return bool(by[s]["resolves"]) and bool(by[s]["text_has"]) and bool(by[s]["bb_has_path"])), "四条路径可回原字段，纯文本 / 富文本都带路径")
	t.check(loc.all(func(l: Dictionary) -> bool: return not bool(l["bb_has_source"])), "富文本都不带来源：多份合并后看不出是哪个文件")
	t.check(bool(by["a/kind.json"]["empty_path"]) and bool(by["a/kind.json"]["text_has"]) and not bool(by["a/kind.json"]["bb_has_path"]), "未知种类：空路径，纯文本靠来源定位，富文本无从定位")
	t.check(not bool(by["c/noid.json"]["resolves"]) and bool(by["c/noid.json"]["text_has"]), "缺 id：路径指向不存在的字段")


static func run_brackets(t: TestCase) -> void:
	t.begin("含方括号的路径：纯文本原样，富文本把 [b]、[color=…] 当标签吞掉，路径与来源都对不上")
	var br := _b("mod415_br")
	br["x[b]y"] = 1
	br["rules"][0]["effects"][0]["[color=red]k"] = 2
	var inputs := [_in("d/[b]br.json", br)]
	var b := X.run_batch(inputs)
	var loc := X.locate(b, inputs)
	var paths: Array = loc.map(func(l: Dictionary) -> String: return l["path"])
	paths.sort()
	t.eq(paths, ["rules[0].effects[0].[color=red]k", "x[b]y"], "原路径")
	t.check(loc.all(func(l: Dictionary) -> bool: return bool(l["text_has"]) and not bool(l["bb_has_path"]) and not bool(l["resolves"])), "纯文本带全；富文本丢字；按下标写法也反查不回")
	t.check(X.visible((b["report"] as ImportReport).bbcode()).contains("[/color]"), "富文本残留不配对的收尾标签")


static func run_dup(t: TestCase) -> void:
	t.begin("同 ID 不同来源：都算成功、不报冲突，上下文只留后来的那份")
	var a := _b("mod415_dup")
	a["display_name"] = "前"
	var c := _b("mod415_dup")
	c["display_name"] = "后"
	var b := X.run_batch([_in("a/dup.json", a), _in("b/dup.json", c)])
	t.check(bool(b["ok"]) and int(b["errors"]) == 0 and int(b["built"]) == 2, "两份都成功，无诊断")
	var ctx: ContentImporter.Context = b["ctx"]
	t.eq(String((ctx.buffs[&"mod415_dup"] as BuffDef).display_name), "后", "上下文只留后来的")


static func run_order(t: TestCase) -> void:
	t.begin("先失败后成功：失败那份照样登记进上下文，后一份引用它仍算成功；隔离重跑不串批")
	var deep := _b("mod415_deep")
	deep["rules"][0]["effects"][0]["zzz"] = 1
	var b := X.run_batch([_in("a/deep.json", deep), _in("a/ref.json", _ref("mod415_ref", "mod415_deep"))])
	t.check(not bool(_row(b, "a/deep.json")["ok"]) and bool(_row(b, "a/ref.json")["ok"]), "失败份在前，引用它的后一份成功")
	t.check((b["ctx"] as ContentImporter.Context).buffs.has(&"mod415_deep"), "失败份进了上下文")
	t.check(not bool(b["ok"]), "整批仍不通过（全有或全无）")
	var alone := X.run_batch([_in("a/ref.json", _ref("mod415_ref", "mod415_deep"))])
	t.check(not bool(alone["ok"]) and String(_row(alone, "a/ref.json")["entries"][0]["message"]).contains("mod415_deep"), "新上下文单跑：找不到被引用的增益")
	var reuse := X.run_batch([_in("a/ref.json", _ref("mod415_ref", "mod415_deep"))], false, b["ctx"])
	t.check(bool(reuse["ok"]), "沿用上一批上下文：串批，引用到上一批失败的那份")
	var fixed := _b("mod415_deep")
	var again := X.run_batch([_in("a/deep.json", deep), _in("a/deep.json", fixed)])
	t.check(not bool(again["ok"]) and int(again["errors"]) == 1 and String(_row(again, "a/deep.json")["entries"][0]["path"]).ends_with("zzz"), "同一份先坏后好：前一份的错留在合并报告里")
	var b1 := X.run_batch(_samples())
	var b2 := X.run_batch(_samples())
	t.eq((b1["report"] as ImportReport).to_text(), (b2["report"] as ImportReport).to_text(), "两轮新上下文：诊断逐字相同")


static func run_shared(t: TestCase) -> void:
	t.begin("共用一张报告换来源（批量导入的写法）与每份一张再合并（规范化的写法）结果一致；不落盘")
	var before := X.fingerprint()
	var a := X.run_batch(_samples(), true)
	var b := X.run_batch(_samples(), false)
	t.eq((a["report"] as ImportReport).to_text(), (b["report"] as ImportReport).to_text(), "纯文本逐字相同")
	t.eq((a["rows"] as Array).map(func(r: Dictionary) -> Array: return [r["source"], r["ok"], r["errors"], r["warnings"]]),
		(b["rows"] as Array).map(func(r: Dictionary) -> Array: return [r["source"], r["ok"], r["errors"], r["warnings"]]), "逐份计数相同")
	t.eq(X.fingerprint(), before, "资源目录与用户目录文件数、字节数不变")
