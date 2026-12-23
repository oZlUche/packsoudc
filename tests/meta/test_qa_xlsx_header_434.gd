## MOD-434（推进区 acceptance「五项复核后的修复范围」，检验 #2484）：XlsxReader.rows_as_dicts 先验证表头再映射。
## 数字 / 布尔表头、重名、有数据没有列名的列报文件 + 表 + 列位置，非法表一行都不出；真正空白的间隔列保留。
## 检验线的临时工作簿原样重造（走真实 read）；跨 Z、短行；gods / techs 两本实表的副本六张表行数与内容不变。
extends RefCounted

const TMP := "user://test_434_tmp.xlsx"


## 造一本最小工作簿：{表名: [行 XML（<c> 们）]}，共享字符串按检验线样本（带注音）
static func _write_book(path: String, sheets: Dictionary) -> bool:
	var z := ZIPPacker.new()
	if z.open(path) != OK:
		return false
	var put := func(name: String, text: String) -> void:
		z.start_file(name)
		z.write_file(text.to_utf8_buffer())
		z.close_file()
	put.call("xl/sharedStrings.xml", '<sst><si><t>火</t><rPh sb="0" eb="1"><t>huo</t></rPh></si></sst>')
	var book := ""
	var rels := ""
	var n := 0
	for key in sheets:
		n += 1
		book += '<sheet name="%s" r:id="r%d"/>' % [key, n]
		rels += '<Relationship Id="r%d" Target="worksheets/sheet%d.xml"/>' % [n, n]
		var body := ""
		var j := 0
		for r in sheets[key]:
			j += 1
			body += '<row r="%d">%s</row>' % [j, r]
		put.call("xl/worksheets/sheet%d.xml" % n, "<worksheet><sheetData>%s</sheetData></worksheet>" % body)
	put.call("xl/workbook.xml", '<workbook xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>%s</sheets></workbook>' % book)
	put.call("xl/_rels/workbook.xml.rels", "<Relationships>%s</Relationships>" % rels)
	z.close()
	return true


static func _has_all(problems: Array[String], parts: Array) -> bool:
	for p in problems:
		var ok := true
		for part in parts:
			if not p.contains(String(part)):
				ok = false
				break
		if ok:
			return true
	return false


static func run_qa_book(t: TestCase) -> void:
	t.begin("MOD-434 · 检验线临时工作簿：重名、空名有数据、越过表头的数据、数字表头、布尔表头各报位置，不出部分字典、不再脚本错误")
	var sheets_xml := {
		"keys": ['<c r="A1" t="str"><v>name</v></c><c r="B1" t="str"><v>name</v></c><c r="C1" t="inlineStr"><is><t></t></is></c><c r="E1" t="str"><v>end</v></c>',
			'<c r="A2"><v>1</v></c><c r="B2"><v>2</v></c><c r="C2"><v>3</v></c><c r="D2"><v>4</v></c><c r="E2"><v>5</v></c>'],
		"number": ['<c r="A1"><v>9</v></c>', '<c r="A2"><v>1</v></c>'],
		"bool": ['<c r="A1" t="b"><v>1</v></c>', '<c r="A2"><v>2</v></c>'],
	}
	t.check(_write_book(TMP, sheets_xml), "写临时工作簿")
	var sheets := XlsxReader.read(TMP)
	t.eq(sheets.keys().size(), 3, "读出三张表")
	var p: Array[String] = []
	t.eq(XlsxReader.rows_as_dicts(sheets, "keys", "tmp.xlsx", p), [] as Array[Dictionary], "keys：一行都不出")
	t.check(_has_all(p, ["tmp.xlsx", "「keys」", "B 列", "name", "A 列", "重名"]), "keys：B 与 A 重名（%s）" % str(p))
	t.check(_has_all(p, ["「keys」", "C 列", "没有列名"]), "keys：C 空名有数据")
	t.check(_has_all(p, ["「keys」", "D 列", "没有列名"]), "keys：D 没表头有数据")
	t.eq(p.size(), 3, "keys：正好三条")
	for key in ["number", "bool"]:
		var q: Array[String] = []
		t.eq(XlsxReader.rows_as_dicts(sheets, key, "tmp.xlsx", q), [] as Array[Dictionary], "%s：一行都不出" % key)
		t.check(q.size() == 1 and _has_all(q, ["tmp.xlsx", "「%s」" % key, "A 列", "表头不是文字"]), "%s：报 A 列表头不是文字（%s）" % [key, str(q)])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))


static func run_spacers(t: TestCase) -> void:
	t.begin("MOD-434 · 真正空白的间隔列保留、空白名两边去空格；短行照常；没这张表照旧报")
	var sheets := {"ok": [["id", null, " 名称 ", "  ", "备注"], ["a", null, "甲", null, "x"], ["b"], ["c", "", "丙", "   "]]}
	var p: Array[String] = []
	var rows := XlsxReader.rows_as_dicts(sheets, "ok", "f.xlsx", p)
	t.eq(p, [] as Array[String], "无问题")
	t.eq(rows, [{"id": "a", "名称": "甲", "备注": "x"}, {"id": "b"}, {"id": "c", "名称": "丙"}] as Array[Dictionary], "间隔列不进字典、短行只有已有列")
	t.eq(XlsxReader.rows_as_dicts({"x": []}, "x", "f.xlsx", p), [] as Array[Dictionary], "空表无行")
	XlsxReader.rows_as_dicts({}, "无", "f.xlsx", p)
	t.check(p.size() == 1 and p[0].contains("没有「无」"), "缺表照旧报")
	var q: Array[String] = []
	XlsxReader.rows_as_dicts({"e": [[], ["v"]]}, "e", "f.xlsx", q)
	t.check(_has_all(q, ["「e」", "A 列", "没有列名"]), "表头行空、下面有数据：报 A 列")


static func run_past_z(t: TestCase) -> void:
	t.begin("MOD-434 · 跨 Z：列名 A / Z / AA / ZZ / AAA；表头到 AB 的读得全；表头止于 Z、AA 有数据报 AA")
	t.eq([XlsxReader.col_name(0), XlsxReader.col_name(25), XlsxReader.col_name(26), XlsxReader.col_name(27), XlsxReader.col_name(701), XlsxReader.col_name(702)],
		["A", "Z", "AA", "AB", "ZZ", "AAA"], "列名")
	var head: Array = []
	var line: Array = []
	for c in 28:
		head.append("k%d" % c)
		line.append(c)
	var p: Array[String] = []
	var rows := XlsxReader.rows_as_dicts({"w": [head, line]}, "w", "f.xlsx", p)
	t.check(p.is_empty() and rows.size() == 1 and rows[0].size() == 28 and rows[0]["k27"] == 27, "28 列全进")
	var short_head := head.slice(0, 26)
	var q: Array[String] = []
	t.eq(XlsxReader.rows_as_dicts({"w": [short_head, line]}, "w", "f.xlsx", q), [] as Array[Dictionary], "越过表头的数据：不出")
	t.check(_has_all(q, ["「w」", "AA 列", "没有列名"]) and _has_all(q, ["AB 列"]), "报 AA、AB（%s）" % str(q))
	var cells := ""
	for c in 28:
		cells += '<c r="%s1" t="str"><v>k%d</v></c>' % [XlsxReader.col_name(c), c]
	var vals := '<c r="AB2"><v>7</v></c><c r="B2"><v>1</v></c>'
	t.check(_write_book(TMP, {"w": [cells, vals]}), "写跨 Z 工作簿")
	var r := XlsxReader.rows_as_dicts(XlsxReader.read(TMP), "w", "tmp.xlsx", p)
	t.check(p.is_empty() and r.size() == 1 and r[0].get("k27") == 7.0 and r[0].get("k1") == 1.0, "真实读：AB、B 各归其列（%s）" % str(r))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))


## 修之前的映射（只用来比实表：合法表头下两者必须一样）
static func _old_map(sheets: Dictionary, name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rows: Array = sheets[name]
	var header: Array = rows[0]
	for r in range(1, rows.size()):
		var line: Array = rows[r]
		var d := {}
		for c in mini(header.size(), line.size()):
			if header[c] != null:
				d[String(header[c])] = line[c]
		out.append(d)
	return out


static func run_real_tables(t: TestCase) -> void:
	t.begin("MOD-434 · 实表副本：gods 四张、techs 两张行数与内容同修前，无问题；原文件不动；坏表头让导表一份不写")
	var want := {"res://docs/gods.xlsx": ["神明总表", "信力行为", "献祭", "神赐效果"], "res://docs/techs.xlsx": ["节点", "等级"]}
	for src in want:
		var hash0 := FileAccess.get_sha256(src)
		var copy := "user://test_434_%s" % String(src).get_file()
		DirAccess.copy_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path(copy))
		var sheets := XlsxReader.read(copy)
		for name in want[src]:
			var p: Array[String] = []
			var rows := XlsxReader.rows_as_dicts(sheets, name, copy, p)
			t.check(p.is_empty() and rows.size() > 0, "%s「%s」：%d 行，无问题（%s）" % [String(src).get_file(), name, rows.size(), str(p)])
			t.eq(rows, _old_map(sheets, name), "%s「%s」：内容同修前" % [String(src).get_file(), name])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(copy))
		t.eq(FileAccess.get_sha256(src), hash0, "%s 原文件不变" % String(src).get_file())
	var g := XlsxReader.read(GodsTable.PATH)
	var gp: Array[String] = []
	GodsTable.fields(g, gp)
	t.eq(gp, [] as Array[String], "神明表照常无问题")
	(g["神明总表"][0] as Array)[1] = 3.0     # 「名称」改成数字表头
	var bad: Array[String] = []
	t.eq(GodsTable.fields(g, bad), {}, "坏表头：神明一位都不出")
	t.check(_has_all(bad, ["gods.xlsx", "「神明总表」", "B 列", "表头不是文字"]), "报 B 列（%s）" % str(bad))
	var tsheets := XlsxReader.read(TechsTable.PATH)
	(tsheets["节点"][0] as Array).append("id")     # 末尾加一列重名
	var tp: Array[String] = []
	TechsTable.build(tsheets, tp)
	t.check(_has_all(tp, ["techs.xlsx", "「节点」", "重名"]), "科技表重名报出，导表全有或全无（%s）" % str(tp))
