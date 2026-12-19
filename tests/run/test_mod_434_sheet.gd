## MOD-434：稀疏配置表的列位置与单元格类型 —— 独立按单元格位置读出的值与 XlsxReader 读出的行列、表头映射、格子文字、JSON 格对照（核对模块：core/run/mod_434/）
extends RefCounted

const M := preload("res://core/run/mod_434/mod434_sheet_check.gd")


static func _book(name: String) -> String:
	for s in M.samples():
		if s[0] == name:
			return M.write_book(s[0], s[1], s[2])
	return ""


static func run_address(t: TestCase) -> void:
	t.begin("MOD-434 · 格位换算：Z → AA → AB、行号；不合格的格位 [-1, -1]")
	t.eq([M.col_name(0), M.col_name(25), M.col_name(26), M.col_name(27), M.col_name(51), M.col_name(52), M.col_name(701), M.col_name(702)],
		["A", "Z", "AA", "AB", "AZ", "BA", "ZZ", "AAA"], "列号 → 字母")
	t.eq([M.addr_of("Z9"), M.addr_of("AA1"), M.addr_of("AB12"), M.addr_of("a1"), M.addr_of("A"), M.addr_of("12")], [[9, 25], [1, 26], [12, 27], [-1, -1], [-1, -1], [-1, -1]], "字母 + 行号 → [行, 列]")
	for i in [0, 25, 26, 27, 700, 701, 702]:
		t.eq(XlsxReader._col_of(M.col_name(i) + "1"), i, "XlsxReader._col_of 与独立换算一致：%s" % M.col_name(i))


static func run_z_to_aa(t: TestCase) -> void:
	t.begin("MOD-434 · 跨 Z 到 AA：Y / Z / AA / AB 四列逐格一致，表头映射一致")
	var path := _book("z_to_aa")
	var r := M.compare_read(path)
	t.eq([r.cells, r.bad], [9, []], "9 格逐格一致")
	var rows: Array = XlsxReader.read(path)["表"]
	t.eq([rows[0].size(), rows[0][26], rows[1][27]], [28, "aa", "x"], "AA 落在第 26 列、AB 落在第 27 列")
	var d := M.compare_dicts(path, "表")
	t.eq([d.rows, d.own_rows, d.bad], [2, 2, []], "两行表头映射一致")
	M.drop(path)


static func run_gaps_and_short(t: TestCase) -> void:
	t.begin("MOD-434 · 行间空行与短行：空行照算一行；短行右边的表头是「缺键」，行内空格是「有键空值」")
	var path := _book("gaps_short")
	t.eq(M.compare_read(path).bad, [], "逐格一致")
	var d := M.compare_dicts(path, "表")
	t.eq([d.rows, d.bad], [4, []], "四行（第 2 行空）一致")
	var got := XlsxReader.rows_as_dicts(XlsxReader.read(path), "表", path, [] as Array[String])
	t.eq(got[0], {}, "空行：四个键都缺")
	t.eq(got[1], {"a": "only_a"}, "只有 A：b / c / d 缺键")
	t.eq(got[2], {"a": 1.0, "b": null, "c": ""}, "A4 有数、B4 空格子（有键空值）、C4 空文字、D 缺键")
	t.check(got[2].has("b") and not got[2].has("d"), "空值有键，缺的没键")
	t.eq(got[3], {"a": null, "b": 5.0, "c": null, "d": 9.0}, "宽到 D：A / C 有键空值")
	t.eq([d.keys, d.nulls, d.missing], [8, 3, 8], "有键 8（其中空值 3）、缺键 8")
	M.drop(path)


static func run_headers(t: TestCase) -> void:
	t.begin("MOD-434 · 空表头：没表头的列不进字典；表头是空文字时键为空串；重名表头后者覆盖；表头是数会让 rows_as_dicts 报脚本错误（先拦下）")
	var path := _book("blank_header")
	var d := M.compare_dicts(path, "表")
	t.eq(d.bad, [], "与独立映射一致")
	t.eq(d.dups, ["id"], "记出重名表头 id")
	var got := XlsxReader.rows_as_dicts(XlsxReader.read(path), "表", path, [] as Array[String])
	t.eq(got, [{"id": "dup", "": "empty_head"}], "B 列没表头被丢；C 列键是空串；两个 id 只留后一个")
	M.drop(path)
	path = _book("number_header")
	d = M.compare_dicts(path, "表")
	t.eq(d.first.why, "header_not_text", "表头 B1 = 7：先拦下")
	t.eq([d.first.key, d.first.got, d.first.where], ["B1", 7.0, "XlsxReader.rows_as_dicts"], "出处 B1、值 7")
	M.drop(path)


static func run_shared_inline(t: TestCase) -> void:
	t.begin("MOD-434 · 共享与内联文本：富文本分段拼起来、前后空格保留、越界下标当空、公式文字照读；注音段被并进正文（首次错位 B2）")
	var path := _book("shared_inline")
	var r := M.compare_read(path)
	t.eq(r.cells, 6, "6 格有值")
	t.eq(r.bad.size(), 1, "只错一格")
	t.eq([r.first.addr, r.first.want, r.first.got, r.first.where], ["B2", "注", "注zhu", "XlsxReader.read"], "首次错位：B2 的注音 zhu 被拼进正文")
	var rows: Array = XlsxReader.read(path)["表"]
	t.eq([rows[1][0], rows[1][2], rows[1][3], rows[1][4]], ["甲乙", " 空 格 ", null, "公式结果"], "分段拼起来、空格保留、越界为空、公式文字")
	t.eq(M.compare_dicts(path, "表").first.key, "内联", "表头映射也在 B 列（内联）这格错位")
	M.drop(path)


static func run_bool_number(t: TestCase) -> void:
	t.begin("MOD-434 · 布尔与整数浮点：1 / 0 是布尔；数全读成浮点（3、3.0 都是 3.0）；1E3、-0、1e20 照读；错误格为空；布尔写 true 读成 false，数写 abc 读成 0")
	var path := _book("bool_number")
	var line: Array = XlsxReader.read(path)["表"][0]
	t.eq([line[0], line[1], line[3], line[4], line[5], line[6], line[8]], [true, false, 3.0, 3.0, 3.25, 1000.0, null], "布尔、整数浮点、科学计数、错误格")
	t.check(line[3] is float and line[0] is bool, "整数值也是浮点，布尔是布尔")
	t.eq([line[7], line[9]], [0.0, 1.0e20], "-0 → 0、1e20 照读")
	var r := M.compare_read(path)
	t.eq(r.bad.map(func(b: Dictionary) -> Array: return [b.addr, b.got, b.why]), [["C1", false, "extra"], ["K1", 0.0, "extra"]], "独立判为无效的两格：C1 布尔写 true → false、K1 数写 abc → 0")
	M.drop(path)


static func run_no_ref_and_sheets(t: TestCase) -> void:
	t.begin("MOD-434 · 没写 r 的格子（标准允许省略）被丢掉；多张表各读各的；缺表进问题清单")
	var path := _book("no_ref")
	var r := M.compare_read(path)
	t.eq(r.bad.map(func(b: Dictionary) -> String: return b.addr), ["A1", "B1", "E1", "A2", "B2"], "五格没写 r：都读丢，只有写了 D1 的那格在")
	t.eq(XlsxReader.read(path)["表"], [[null, null, null, "d"]], "读出来只剩 D1，第二行整行没了")
	M.drop(path)
	path = _book("two_sheets")
	t.eq(M.compare_read(path).bad, [], "两张表逐格一致")
	t.eq(XlsxReader.read(path)["乙"], [[], [null, 2.0]], "乙表第一行空")
	var d := M.compare_dicts(path, "无此表")
	t.eq(d.problems.size(), 1, "缺表记一条问题")
	t.check(String(d.problems[0]).contains("无此表"), "问题写表名（%s）" % d.problems)
	M.drop(path)
	t.eq(XlsxReader.read(OS.get_temp_dir().path_join("mod434_none.xlsx")), {}, "没有这本：空字典")


static func run_text_and_json(t: TestCase) -> void:
	t.begin("MOD-434 · cell_text / json_cell：空 / 全空白 JSON 为 {}；数组、null、数、布尔、坏 JSON 进问题；1e20 以上的整数值写成 64 位整数下限")
	for v in M.JSON_CELLS:
		var p: Array[String] = []
		var got := XlsxReader.json_cell(v, "w", p)
		var want := M.own_json(v)
		t.eq([got, p.is_empty()], want, "JSON 格 %s" % str(v))
	for v in M.TEXT_CELLS:
		var want := M.own_text(v)
		if v is float and absf(v) >= 9.0e18:
			t.eq(XlsxReader.cell_text(v), "-9223372036854775808", "%s：转成 64 位整数溢出（独立 %s）" % [str(v), want])
		else:
			t.eq(XlsxReader.cell_text(v), want, "文字 %s" % str(v))


static func run_real(t: TestCase) -> void:
	t.begin("MOD-434 · 通用实表只读：科技表两张、神明总表逐格与表头映射一致；读前读后哈希与修改时间不变；临时工作簿用完删掉")
	for pair in M.REAL:
		var r := M.real(pair[0], pair[1])
		t.check(r.read.cells > 100 and r.read.bad.is_empty(), "%s：%d 格逐格一致（%s）" % [pair[0], r.read.cells, r.read.first])
		t.check(r.dicts.rows > 0 and r.dicts.rows == r.dicts.own_rows and r.dicts.bad.is_empty(), "%s / %s：%d 行映射一致（%s）" % [pair[0], pair[1], r.dicts.rows, r.dicts.first])
		t.check(r.untouched, "%s：没被改动" % pair[0])
	var left := 0
	for f in DirAccess.get_files_at(OS.get_temp_dir()):
		if f.begins_with("mod434_"):
			left += 1
	t.eq(left, 0, "临时目录里没留下 mod434_ 文件")
