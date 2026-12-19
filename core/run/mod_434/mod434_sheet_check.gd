## MOD-434：稀疏配置表的列位置与单元格类型。独立按「单元格位置 → 值」读一本 .xlsx（自己的列号换算、自己的类型判断），
## 与 [method XlsxReader.read] 读出的行列逐格对照；再把表头那一行当键，独立算每行「有键有值 / 有键空值 / 缺键」，与
## [method XlsxReader.rows_as_dicts] 对照；[method XlsxReader.cell_text] / [method XlsxReader.json_cell] 按格对照。
## 记首次错位（表、格位、独立值、实际值、出处）。临时工作簿写在系统临时目录、用完删掉；实表只读、前后核哈希，不写回
class_name Mod434SheetCheck
extends RefCounted

const R_NS := "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
## 通用实表（只读）
const REAL := [["res://docs/techs.xlsx", "节点"], ["res://docs/techs.xlsx", "等级"], ["res://docs/gods.xlsx", "神明总表"]]


#region 格位
## 列号（0 起）→ 字母：0 = A、25 = Z、26 = AA
static func col_name(i: int) -> String:
	var s := ""
	var n := i + 1
	while n > 0:
		var m := (n - 1) % 26
		s = String.chr(65 + m) + s
		n = floori((n - 1) / 26.0)
	return s


## `AB12` → [12, 27]（行 1 起、列 0 起）；不是「大写字母 + 数字」的返回 [-1, -1]
static func addr_of(ref: String) -> Array:
	var i := 0
	var c := 0
	while i < ref.length() and ref[i] >= "A" and ref[i] <= "Z":
		c = c * 26 + (ref.unicode_at(i) - 64)
		i += 1
	var digits := ref.substr(i)
	if i == 0 or digits == "" or not digits.is_valid_int():
		return [-1, -1]
	return [int(digits), c - 1]
#endregion


#region 独立读
## 独立读整本：{表名: {"A1": {kind, raw, value}}}；表的顺序另放在 "_order"。没有 r 的格子按「上一格右边一格」补格位（标准允许省略）
static func cells(path: String) -> Dictionary:
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		return {}
	var files := zip.get_files()
	var rels := {}
	for el in _elements(zip.read_file("xl/_rels/workbook.xml.rels"), ["Relationship"]):
		var target := String(el.attrs.get("Target", ""))
		rels[el.attrs.get("Id", "")] = target.trim_prefix("/") if target.begins_with("/") else "xl/" + target
	var shared := own_shared(zip.read_file("xl/sharedStrings.xml")) if files.has("xl/sharedStrings.xml") else []
	var out := {"_order": []}
	for el in _elements(zip.read_file("xl/workbook.xml"), ["sheet"]):
		var file := String(rels.get(el.attrs.get("r:id", ""), ""))
		if file == "" or not files.has(file):
			continue
		out[el.attrs.name] = own_sheet(zip.read_file(file), shared)
		(out["_order"] as Array).append(el.attrs.name)
	zip.close()
	return out


## 只取标签与属性：[{name, attrs}]
static func _elements(buf: PackedByteArray, names: Array) -> Array:
	var out: Array = []
	var p := XMLParser.new()
	if buf.is_empty() or p.open_buffer(buf) != OK:
		return out
	while p.read() == OK:
		if p.get_node_type() == XMLParser.NODE_ELEMENT and names.has(p.get_node_name()):
			var attrs := {}
			for k in p.get_attribute_count():
				attrs[p.get_attribute_name(k)] = p.get_attribute_value(k)
			out.append({"name": p.get_node_name(), "attrs": attrs})
	return out


## 共享字符串：每个 si 只取正文的 t（直接在 si 下，或在 r 段里），注音（rPh）里的 t 不算
static func own_shared(buf: PackedByteArray) -> Array:
	var out: Array = []
	var p := XMLParser.new()
	if p.open_buffer(buf) != OK:
		return out
	var path: Array[String] = []
	var cur := ""
	while p.read() == OK:
		var kind := p.get_node_type()
		if kind == XMLParser.NODE_ELEMENT:
			if p.get_node_name() == "si":
				cur = ""
			if not p.is_empty():
				path.append(p.get_node_name())
		elif kind == XMLParser.NODE_ELEMENT_END:
			if p.get_node_name() == "si":
				out.append(cur)
			if not path.is_empty():
				path.pop_back()
		elif (kind == XMLParser.NODE_TEXT or kind == XMLParser.NODE_CDATA) and not path.is_empty() and path.back() == "t" and not path.has("rPh"):
			cur += p.get_node_data()
	return out


## 一张表：{"A1": {kind, raw, value}}，值为 null 的格子不收
static func own_sheet(buf: PackedByteArray, shared: Array) -> Dictionary:
	var out := {}
	var p := XMLParser.new()
	if p.open_buffer(buf) != OK:
		return out
	var row := 0
	var next_col := 0
	var ref := ""
	var kind := ""
	var raw := ""
	var grab := false
	var in_c := false
	while p.read() == OK:
		var nt := p.get_node_type()
		if nt == XMLParser.NODE_ELEMENT:
			match p.get_node_name():
				"row":
					var r := p.get_named_attribute_value_safe("r")
					row = int(r) if r.is_valid_int() else row + 1
					next_col = 0
				"c":
					var a := p.get_named_attribute_value_safe("r")
					var at := addr_of(a) if a != "" else [row, next_col]
					if at[0] > 0:
						row = at[0]
					next_col = int(at[1]) + 1
					ref = col_name(at[1]) + str(row) if int(at[1]) >= 0 else ""
					kind = p.get_named_attribute_value_safe("t")
					raw = ""
					in_c = not p.is_empty()
					if not in_c and ref != "":
						pass     # 空格子：没有值
				"v", "t":
					grab = in_c and not p.is_empty()
		elif (nt == XMLParser.NODE_TEXT or nt == XMLParser.NODE_CDATA) and grab:
			raw += p.get_node_data()
		elif nt == XMLParser.NODE_ELEMENT_END:
			match p.get_node_name():
				"v", "t":
					grab = false
				"c":
					in_c = false
					var v: Variant = own_value(kind, raw, shared)
					if v != null and ref != "":
						out[ref] = {"kind": kind, "raw": raw, "value": v}
	return out


## 独立定类型：s 查共享表；inlineStr / str 原文；b 只认 1 / 0；e 当空；其余（n 或不写）空串当空、其余当数
static func own_value(kind: String, raw: String, shared: Array) -> Variant:
	if kind == "s":
		return shared[int(raw)] if raw.is_valid_int() and int(raw) >= 0 and int(raw) < shared.size() else null
	if kind == "inlineStr" or kind == "str":
		return raw
	if kind == "b":
		if raw == "1":
			return true
		if raw == "0":
			return false
		return null
	if kind == "e" or raw == "":
		return null
	if not raw.is_valid_float():
		return null
	return raw.to_float()
#endregion


#region 对照
## 两个值同类型、同值才算一样
static func same(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b


## 逐格对照 [method XlsxReader.read]：独立有、实际没有或不同（missing / diff），实际有、独立没有（extra）。first = 首次错位
static func compare_read(path: String) -> Dictionary:
	var mine := cells(path)
	var got := XlsxReader.read(path)
	var res := {"sheets": (mine.get("_order", []) as Array).size(), "got_sheets": got.size(), "cells": 0, "bad": [], "first": {}}
	for sheet in mine.get("_order", []):
		var addrs: Dictionary = mine[sheet]
		var rows: Array = got.get(sheet, [])
		for ref in addrs:
			res.cells += 1
			var at := addr_of(ref)
			var line: Array = rows[at[0] - 1] if at[0] - 1 < rows.size() else []
			var have: Variant = line[at[1]] if at[1] < line.size() else null
			var want: Variant = addrs[ref].value
			if not same(want, have):
				_bad(res, {"sheet": sheet, "addr": ref, "want": want, "got": have, "where": "XlsxReader.read",
					"why": "missing" if have == null else "diff", "kind": addrs[ref].kind})
		for r in rows.size():
			var line: Array = rows[r]
			for c in line.size():
				if line[c] != null and not addrs.has(col_name(c) + str(r + 1)):
					_bad(res, {"sheet": sheet, "addr": col_name(c) + str(r + 1), "want": null, "got": line[c], "where": "XlsxReader.read", "why": "extra", "kind": ""})
	return res


static func _bad(res: Dictionary, row: Dictionary) -> void:
	if (res.first as Dictionary).is_empty():
		res.first = row
	(res.bad as Array).append(row)


## 独立的表头映射：表头行 = 第 1 行；第 r 行（2 起）的宽度 = 这一行最右一个有值的格子；表头有值的列，
## 在宽度内 → 有键（值可空），在宽度外 → 缺键。行号空着的照样算一行。返回 [{keys: {表头: 值}, missing: [表头]}]
static func own_dicts(sheet: Dictionary) -> Array:
	var header := {}
	var width := {}
	var last := 0
	for ref in sheet:
		var at := addr_of(ref)
		last = maxi(last, at[0])
		width[at[0]] = maxi(int(width.get(at[0], 0)), at[1] + 1)
		if at[0] == 1:
			header[at[1]] = sheet[ref].value
	var out: Array = []
	for r in range(2, last + 1):
		var keys := {}
		var missing: Array = []
		var cols := header.keys()
		cols.sort()
		for c in cols:
			var name := str(header[c])
			if c < int(width.get(r, 0)):
				var ref := col_name(c) + str(r)
				keys[name] = sheet[ref].value if sheet.has(ref) else null
			else:
				missing.append(name)
		out.append({"keys": keys, "missing": missing})
	return out


## 对照 [method XlsxReader.rows_as_dicts]：逐行比键集合与值；分「缺键」「空值」。first = 首次错位
static func compare_dicts(path: String, sheet_name: String) -> Dictionary:
	var mine := cells(path)
	var problems: Array[String] = []
	var res := {"problems": problems, "rows": 0, "own_rows": 0, "keys": 0, "nulls": 0, "missing": 0, "dups": [], "bad": [], "first": {}}
	if not mine.has(sheet_name):
		XlsxReader.rows_as_dicts(XlsxReader.read(path), sheet_name, path, problems)
		return res
	# 表头里有不是文字的格子（数、布尔）时 rows_as_dicts 的 String(...) 会直接报脚本错误 —— 这里先拦下、记出处，不去调它
	for ref in mine[sheet_name]:
		var at := addr_of(ref)
		var hv: Variant = mine[sheet_name][ref].value
		if at[0] == 1 and not (hv is String):
			_bad(res, {"row": 1, "key": ref, "want": "文字表头", "got": hv, "where": "XlsxReader.rows_as_dicts", "why": "header_not_text"})
	if not (res.first as Dictionary).is_empty():
		return res
	var got := XlsxReader.rows_as_dicts(XlsxReader.read(path), sheet_name, path, problems)
	res.rows = got.size()
	var seen := {}
	for ref in mine[sheet_name]:
		if addr_of(ref)[0] == 1:
			var name := str(mine[sheet_name][ref].value)
			if seen.has(name):
				(res.dups as Array).append(name)
			seen[name] = true
	var want := own_dicts(mine[sheet_name])
	res.own_rows = want.size()
	if want.size() != got.size():
		_bad(res, {"row": -1, "key": "", "want": want.size(), "got": got.size(), "where": "XlsxReader.rows_as_dicts", "why": "row_count"})
	for i in mini(want.size(), got.size()):
		var w: Dictionary = want[i].keys
		res.keys += w.size()
		res.missing += (want[i].missing as Array).size()
		for k in w:
			if w[k] == null:
				res.nulls += 1
			if not got[i].has(k):
				_bad(res, {"row": i + 2, "key": k, "want": w[k], "got": "（缺键）", "where": "XlsxReader.rows_as_dicts", "why": "missing_key"})
			elif not same(w[k], got[i][k]):
				_bad(res, {"row": i + 2, "key": k, "want": w[k], "got": got[i][k], "where": "XlsxReader.rows_as_dicts", "why": "diff"})
		for k in got[i]:
			if not w.has(k):
				_bad(res, {"row": i + 2, "key": k, "want": "（缺键）", "got": got[i][k], "where": "XlsxReader.rows_as_dicts", "why": "extra_key"})
	return res


## 独立的格子转文字：空 ""；布尔 true / false；数：整数值且在 64 位整数内写成整数，其余 str()；字符串原样
static func own_text(v: Variant) -> String:
	if v == null:
		return ""
	if v is float and is_finite(v) and v == floorf(v) and absf(v) < 9.0e18:
		return str(int(v))
	return str(v)


## 独立的 JSON 格：空 / 全空白 → {}、ok；能解析且是对象 → 对象、ok；其余 → {}、不 ok
static func own_json(raw: Variant) -> Array:
	var s := own_text(raw)
	if s.strip_edges() == "":
		return [{}, true]
	var json := JSON.new()
	if json.parse(s) != OK or not (json.data is Dictionary):
		return [{}, false]
	return [json.data, true]
#endregion


#region 临时工作簿
## 在系统临时目录写一本工作簿，用完调 [method drop]。[param sheets]：[[表名, 表 XML 的 sheetData 内容]]；
## [param shared] 非 null 就写 sharedStrings.xml（每项是 si 的内容）
static func write_book(name: String, sheets: Array, shared: Variant = null) -> String:
	var path := OS.get_temp_dir().path_join("mod434_%s_%d.xlsx" % [name, OS.get_process_id()])
	var zip := ZIPPacker.new()
	if zip.open(path) != OK:
		return ""
	var wb := "<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" xmlns:r=\"%s\"><sheets>" % R_NS
	var rel := "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
	for i in sheets.size():
		wb += "<sheet name=\"%s\" sheetId=\"%d\" r:id=\"rId%d\"/>" % [sheets[i][0], i + 1, i + 1]
		rel += "<Relationship Id=\"rId%d\" Type=\"worksheet\" Target=\"worksheets/sheet%d.xml\"/>" % [i + 1, i + 1]
		_put(zip, "xl/worksheets/sheet%d.xml" % (i + 1),
			"<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\"><sheetData>%s</sheetData></worksheet>" % sheets[i][1])
	_put(zip, "xl/workbook.xml", wb + "</sheets></workbook>")
	_put(zip, "xl/_rels/workbook.xml.rels", rel + "</Relationships>")
	if shared != null:
		var sst := "<sst xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">"
		for si in shared:
			sst += "<si>%s</si>" % si
		_put(zip, "xl/sharedStrings.xml", sst + "</sst>")
	zip.close()
	return path


static func _put(zip: ZIPPacker, file: String, text: String) -> void:
	zip.start_file(file)
	zip.write_file(text.to_utf8_buffer())
	zip.close_file()


static func drop(path: String) -> void:
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## 一行 XML：[param cells] 是 [格位, 类型, 原文, 内联?]；格位空 = 不写 r
static func row_xml(r: int, cells_: Array, with_r: bool = true) -> String:
	var s := "<row r=\"%d\">" % r if with_r else "<row>"
	for c in cells_:
		var attr := " r=\"%s\"" % c[0] if String(c[0]) != "" else ""
		if String(c[1]) != "":
			attr += " t=\"%s\"" % c[1]
		if c[1] == "inlineStr":
			s += "<c%s><is><t>%s</t></is></c>" % [attr, c[2]]
		elif c[2] == null:
			s += "<c%s/>" % attr
		else:
			s += "<c%s><v>%s</v></c>" % [attr, c[2]]
	return s + "</row>"
#endregion


#region 实表
## 实表只读核对：读前读后的 md5 与修改时间一样；逐格与表头映射对照
static func real(path: String, sheet_name: String) -> Dictionary:
	var md5 := FileAccess.get_md5(path)
	var mtime := FileAccess.get_modified_time(path)
	var r := compare_read(path)
	var d := compare_dicts(path, sheet_name)
	return {"read": r, "dicts": d, "untouched": FileAccess.get_md5(path) == md5 and FileAccess.get_modified_time(path) == mtime and md5 != ""}
#endregion


#region 样例
## 临时工作簿样例：[名字, 表列表, 共享字符串或 null]
static func samples() -> Array:
	var shared := ["<t>名称</t>", "<r><t>甲</t></r><r><t>乙</t></r>", "<t>注</t><rPh sb=\"0\" eb=\"1\"><t>zhu</t></rPh>", "<t xml:space=\"preserve\"> 空 格 </t>"]
	return [
		["z_to_aa", [["表", row_xml(1, [["Y1", "inlineStr", "y"], ["Z1", "inlineStr", "z"], ["AA1", "inlineStr", "aa"], ["AB1", "inlineStr", "ab"]])
			+ row_xml(2, [["Z2", "", "26"], ["AA2", "", "27"], ["AB2", "inlineStr", "x"]])
			+ row_xml(3, [["Y3", "", "25"], ["AA3", "", "27.5"]])]], null],
		["gaps_short", [["表", row_xml(1, [["A1", "inlineStr", "a"], ["B1", "inlineStr", "b"], ["C1", "inlineStr", "c"], ["D1", "inlineStr", "d"]])
			+ row_xml(3, [["A3", "inlineStr", "only_a"]])
			+ row_xml(4, [["A4", "", "1"], ["B4", "", null], ["C4", "inlineStr", ""]])
			+ row_xml(5, [["B5", "", "5"], ["D5", "", "9"]])]], null],
		["blank_header", [["表", row_xml(1, [["A1", "inlineStr", "id"], ["C1", "inlineStr", ""], ["E1", "inlineStr", "id"]])
			+ row_xml(2, [["A2", "inlineStr", "x"], ["B2", "inlineStr", "no_head"], ["C2", "inlineStr", "empty_head"], ["E2", "inlineStr", "dup"]])]], null],
		["number_header", [["表", row_xml(1, [["A1", "inlineStr", "id"], ["B1", "", "7"]]) + row_xml(2, [["A2", "inlineStr", "x"], ["B2", "", "1"]])]], null],
		["shared_inline", [["表", row_xml(1, [["A1", "s", "0"], ["B1", "inlineStr", "内联"]])
			+ row_xml(2, [["A2", "s", "1"], ["B2", "s", "2"], ["C2", "s", "3"], ["D2", "s", "9"], ["E2", "str", "公式结果"]])]], shared],
		["bool_number", [["表", row_xml(1, [["A1", "b", "1"], ["B1", "b", "0"], ["C1", "b", "true"], ["D1", "", "3"], ["E1", "n", "3.0"], ["F1", "", "3.25"],
			["G1", "", "1E3"], ["H1", "", "-0"], ["I1", "e", "#DIV/0!"], ["J1", "", "1e20"], ["K1", "", "abc"]])]], null],
		["no_ref", [["表", row_xml(1, [["", "inlineStr", "a"], ["", "inlineStr", "b"], ["D1", "inlineStr", "d"], ["", "inlineStr", "e"]], false)
			+ row_xml(2, [["", "", "1"], ["", "", "2"]], false)]], null],
		["two_sheets", [["甲", row_xml(1, [["A1", "inlineStr", "k"]]) + row_xml(2, [["A2", "", "1"]])], ["乙", row_xml(2, [["B2", "", "2"]])]], null],
	]


## JSON 格样例
const JSON_CELLS := [null, "", "   ", "{}", "{\"a\": 1, \"b\": [2]}", "[]", "[1, 2]", "null", "\"s\"", 5.0, "{bad", "{\"a\":1} x", true]
## 格子转文字样例
const TEXT_CELLS := [null, 3.0, -0.0, 3.25, 1.0e20, -1.0e20, 1.0e15, true, false, "", " 空 ", "07", 0.1 + 0.2]
#endregion
