extends RefCounted
## MOD-409：模板内容引用与实际解析对象。同 id 跨库、重复引用、缺项、带过滤器、半截标记、嵌套样式；
## 展开、提取到却未展开、原文保留、回退到默认库分列；切换上下文后不沿用旧目标。真实机制页正文过一遍。

const K := preload("res://core/run/mod_409/mod409_keys.gd")
const R := preload("res://core/run/mod_409/mod409_refs.gd")


static func _db(id: String, name: String) -> ItemDatabase:
	var real := TextTemplate._default_items()
	var d := real.get_def(&"knife").duplicate() as ItemDef
	d.id = StringName(id)
	d.display_name = name
	d.display_names = {}
	var db := ItemDatabase.new()
	db.register(d)
	return db


static func _row(c: Dictionary, i: int) -> Array:
	var r: Dictionary = c["rows"][i]
	return [r["class"], r["found"], r["from"]]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-409 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: true}), {"on": true, "why": "set"}, "布尔开")
	t.eq(K.resolve({K.KEY: {}}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(R.detail("{item:knife}", {}, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(R.detail("{item:knife}")["rows"][0]["class"], "expanded", "缺键：照常出表")


static func run_cross(t: TestCase) -> void:
	t.begin("MOD-409 · 同 id 跨库按种类查；重复引用各展开一次")
	var ctx := {"_items": _db("adept_mage", "法师小刀")}
	var c := R.check("{item:adept_mage} 与 {enemy:adept_mage}", ctx)
	t.eq([_row(c, 0), _row(c, 1)], [["expanded", true, "ctx"], ["expanded", true, "default"]], "物品走上下文库，敌人走默认库")
	var enemy_name: String = c["rows"][1]["name"]
	t.check(c["plain"].contains("法师小刀") and c["plain"].contains(enemy_name) and enemy_name != "法师小刀", "各解析到各自的对象（%s）" % c["plain"])
	var rep := R.check("{item:knife}、{item:knife}、{item:knife}")
	t.eq([rep["counts"], rep["refs"], rep["rows"].map(func(r: Dictionary) -> String: return r["class"])], [{"item:knife": 3}, 3, ["expanded", "expanded", "expanded"]], "重复 3 次：refs 也列 3 次，各展开")


static func run_classes(t: TestCase) -> void:
	t.begin("MOD-409 · 缺项、带过滤器、半截标记：提取到却未展开；不认识的种类原文保留")
	var miss := R.check("{item:q_missing}")
	t.eq(_row(miss, 0), ["extracted_not_expanded", false, "default"], "缺项：refs 有、原文保留")
	var filt := R.check("{item:knife|abs}")
	t.eq([_row(filt, 0), filt["rows"][0]["filter"]], [["extracted_not_expanded", true, "default"], "abs"], "带过滤器：目标在，但不展开（只记）")
	var half := R.check("前文{item:knife")
	t.eq([_row(half, 0), half["rows"][0]["closed"], half["shown"]], [["extracted_not_expanded", true, "default"], false, "前文{item:knife"], "半截标记：refs 照样提取，原文保留")
	var stat := R.check("{item_stat:q_missing:block}")
	t.eq(_row(stat, 0), ["extracted_not_expanded", false, "default"], "物品数值缺项：refs 按物品记，原文保留")
	t.eq(R.check("{weapon:knife}")["scanned"], 0, "不认识的种类：不算引用")
	t.eq(TextTemplate.render("{weapon:knife}"), "{weapon:knife}", "不认识的种类：原文保留")


static func run_style(t: TestCase) -> void:
	t.begin("MOD-409 · 嵌套样式：外层颜色里的引用照样展开，纯文本只剩名字")
	var c := R.check("{c:faith}{b}{item:knife}{/b}{/c}")
	t.eq([_row(c, 0), c["rows"][0]["name_ok"]], [["expanded", true, "default"], true], "嵌套样式中展开（%s）" % c["plain"])
	t.check(not c["plain"].contains("[") and not c["plain"].contains("{"), "纯文本无残留标记")


static func run_fallback(t: TestCase) -> void:
	t.begin("MOD-409 · 回退到默认库：没给库、信仰表为空；给了库但缺项不回退")
	t.eq(_row(R.check("{faith:brute}"), 0), ["expanded", true, "default"], "没给信仰表：默认库")
	t.eq(_row(R.check("{faith:brute}", {"_faiths": {}}), 0), ["expanded", true, "default_empty_ctx"], "给了空信仰表：回退默认库")
	var faiths := FaithDef.load_all()
	var only := {&"sun": faiths[&"sun"]}
	t.eq(_row(R.check("{faith:brute}", {"_faiths": only}), 0), ["extracted_not_expanded", false, "ctx"], "给了只有太阳神的表：蛮神不回退、原文保留")
	t.eq(_row(R.check("{item:knife}", {"_items": _db("other", "别的")}), 0), ["extracted_not_expanded", false, "ctx"], "给了物品库但缺小刀：不回退默认库")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-409 · 切换上下文：同一 id 换库后解析到新库的对象，不沿用旧目标")
	var a := {"_items": _db("q_same", "甲库刀")}
	var b := {"_items": _db("q_same", "乙库刀")}
	var first := R.check("{item:q_same}", a)
	var second := R.check("{item:q_same}", b)
	var third := R.check("{item:q_same}", a)
	t.check(first["plain"] == "甲库刀" and second["plain"] == "乙库刀" and third["plain"] == "甲库刀", "甲 → 乙 → 甲 各用当下的库（%s / %s / %s）" % [first["plain"], second["plain"], third["plain"]])
	t.eq(_row(R.check("{item:q_same}"), 0), ["extracted_not_expanded", false, "default"], "不给库：默认库里没有，不沿用刚才的")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-409 · 真实机制页正文：每个引用的归类与默认库解析一致")
	var classes := {}
	var bad: Array = []
	var n := 0
	for h in GameFlow.load_help_pages():
		var text: String = (h as HelpPageDef).text_for("zh")
		var c := R.check(text)
		for r in c["rows"]:
			n += 1
			classes[r["class"]] = int(classes.get(r["class"], 0)) + 1
			if (r["class"] == "expanded") != r["found"] and r["filter"] == "" and r["closed"]:
				bad.append([String(h.id), r["kind"], r["id"], r["class"]])
	t.check(n > 0, "机制页里的引用 %d 个：%s" % [n, str(classes)])
	t.eq(bad, [], "找得到的都展开、找不到的都保留原文")
