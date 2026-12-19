## MOD-394：交易原因串的金币标记与纯文本回退。无金额、零、长数字、双标记、首尾标点、中英文冒号、残缺与错误标记、真实原因串样本。
## 分「检测到前缀」与「取到合法数值」；核首项取值、清掉全部合法标记、再清一次。不执行交易、不改翻译。
extends RefCounted

const M := preload("res://core/run/mod_394/mod394_coin_scan.gd")


static func _same(t: TestCase, r: Dictionary, msg: String) -> void:
	t.check(r.same, "%s：原实现与独立一致（strip「%s」/「%s」）" % [msg, r.strip, r.own_strip])


static func run_make(t: TestCase) -> void:
	t.begin("MOD-394 · 记号的写法：tag / coin")
	t.eq(CoinShort.tag(), "[coin_short]", "不带数")
	t.eq(CoinShort.tag(-7), "[coin_short]", "负数也当不带数")
	t.eq(CoinShort.tag(0), "[coin_short=0]", "零带数")
	t.eq(CoinShort.coin(0), "[coin=0]", "零")
	var neg := M.check(CoinShort.coin(-5))
	t.eq(neg.text, "[coin=-5]", "coin(−5) 照写负号")
	t.check(neg.has_coin and not neg.coin_valid, "检测到前缀，但不是合法标记")
	t.eq(neg.coin_amount, -1, "原 coin_amount 取不到数")
	t.eq(neg.strip, "[coin=-5]", "strip 去不掉，纯文本里留着记号")
	_same(t, neg, "coin(−5)")


static func run_plain(t: TestCase) -> void:
	t.begin("MOD-394 · 无金额与零")
	var none := M.check("「纱布」买不了")
	t.check(not none.has and not none.has_coin, "没有前缀")
	t.eq([none.amount, none.coin_amount], [-1, -1], "都 −1")
	t.eq(none.strip, "「纱布」买不了", "原样")
	_same(t, none, "无金额")
	var bare := M.check("买不了：[coin_short]")
	t.check(bare.has and bare.short_valid, "不带数的合法记号")
	t.eq(bare.amount, -1, "不带数 = −1（与没记号一样）")
	t.eq(bare.strip, "买不了", "连冒号去掉")
	var zero := M.check("差：[coin_short=0]，余：[coin=0]")
	t.eq([zero.amount, zero.coin_amount], [0, 0], "零都取到 0")
	t.eq(zero.strip, "差，余", "两种都去掉，各带走前面的冒号")
	_same(t, zero, "零")


static func run_long(t: TestCase) -> void:
	t.begin("MOD-394 · 长数字：64 位上限、刚过上限、20 位以上")
	var top := M.check("[coin=9223372036854775807]")
	t.eq(top.coin_amount, 9223372036854775807, "上限本身取得到")
	t.check(not top.coin_overflow, "不算超出")
	var over := M.check("[coin_short=9223372036854775808]")
	t.check(over.amount_overflow, "独立判出超出")
	t.eq(over.amount, -9223372036854775807 - 1, "原 amount 绕成最小负数（不报错）")
	t.eq(over.strip, "", "strip 照样去掉")
	var lead := M.check("[coin=0009223372036854775807]")
	t.check(not lead.coin_overflow, "前导 0 不算位")
	t.eq(lead.coin_amount, 9223372036854775807, "原实现也取到上限")
	var huge := M.check("费用：[coin=123456789012345678901234]")
	t.check(huge.coin_valid and huge.coin_overflow, "24 位：合法标记但超出")
	t.eq(huge.coin_amount, -2, "原 coin_amount 不调（会报错并截成上限，见记录）")
	t.eq(huge.strip, "费用", "strip 不转数，照样去掉")
	_same(t, huge, "24 位")


static func run_double(t: TestCase) -> void:
	t.begin("MOD-394 · 双标记：首项取值，全部合法的都去掉")
	var two := M.check("买：[coin_short=3]，修：[coin_short=5]")
	t.eq(two.amount, 3, "取第一个")
	t.eq(two.strip, "买，修", "两个都去掉")
	var first_bad := M.check("[coin_short=x] 再试：[coin_short=7]")
	t.eq(first_bad.amount, 7, "第一个残缺，取到后面那个合法的")
	t.eq(first_bad.strip, "[coin_short=x] 再试", "残缺的留在文本里")
	t.eq(first_bad.bad, ["[coin_short=x"], "残缺片段列到第一个不对的字")
	var mixed := M.check("[coin=9][coin_short=2]")
	t.eq([mixed.amount, mixed.coin_amount], [2, 9], "两种各取各的")
	t.eq(mixed.strip, "", "两个挨着都去掉")
	var nest := M.check("[coin_short[coin_short=4]")
	t.eq(nest.amount, 4, "前一个没收尾，后一个合法")
	t.eq(nest.strip, "[coin_short", "前一个留下")
	for r in [two, first_bad, mixed, nest]:
		_same(t, r, r.text)


static func run_punct(t: TestCase) -> void:
	t.begin("MOD-394 · 首尾标点与冒号")
	var cases := [
		["（[coin=30]）", "（）", "括号留成空括号"],
		["−[coin=8]", "−", "减号留下"],
		["卖掉 3 件[coin=40]。", "卖掉 3 件。", "句号留下"],
		["费用：[coin=5]", "费用", "中文冒号带走"],
		["Fee: [coin=5]", "Fee", "英文冒号 + 空格带走"],
		["费用 ：[coin=5]", "费用", "冒号前的空格靠首尾去空白收掉"],
		["a :[coin=1] b", "a  b", "句中：冒号前的空格留下，成两个空格"],
		["费用：：[coin=5]", "费用：", "只带走一个冒号"],
		["a　：　[coin=1]", "a　：　", "全角空格不算空白：冒号也不带走"],
		["\n费用：[coin=5]\n", "费用", "换行算空白"],
		["Fee:\t[coin_short=2]", "Fee", "制表符算空白"],
	]
	for c in cases:
		var r := M.check(c[0])
		t.eq(r.strip, c[1], c[2])
		_same(t, r, c[2])


static func run_broken(t: TestCase) -> void:
	t.begin("MOD-394 · 残缺与错误标记：检测到前缀不等于取到合法数值")
	var cases := [
		["没收尾：[coin_short", true, false, "[coin_short 没收尾"],
		["[coin_short=]", true, false, "等号后没数"],
		["[coin_short=abc]", true, false, "不是数字"],
		["[coin_shorts]", true, false, "多一个字母"],
		["[coin_short=-3]", true, false, "负数"],
		["[coin_short=３]", true, false, "全角数字"],
		["[coin_short= 3]", true, false, "等号后空格"],
		["[COIN_SHORT=3]", false, false, "大写"],
		["[ coin_short=3]", false, false, "方括号后空格"],
	]
	for c in cases:
		var r := M.check(c[0])
		t.eq(r.has, c[1], "%s：has %s" % [c[3], str(c[1])])
		t.eq(r.short_valid, c[2], "%s：合法 %s" % [c[3], str(c[2])])
		t.eq(r.amount, -1, "%s：amount −1" % c[3])
		t.eq(r.strip, String(c[0]).strip_edges(), "%s：strip 不动" % c[3])
		_same(t, r, c[3])
	var coins := [["[coin=5", "没收尾"], ["[coin=]", "空"], ["[coin=５]", "全角"], ["[coin=1.5]", "小数"], ["[coin=1e3]", "科学计数"]]
	for c in coins:
		var r := M.check(c[0])
		t.check(r.has_coin and not r.coin_valid, "%s：检测到前缀，不合法" % c[1])
		t.eq(r.coin_amount, -1, "%s：coin_amount −1" % c[1])
		_same(t, r, c[1])
	var both := M.check("[coin_short]")
	t.check(not both.has_coin, "[coin_short] 不会被当成 [coin= 前缀")


static func run_twice(t: TestCase) -> void:
	t.begin("MOD-394 · 重复清理：去掉中间的合法标记会拼出新的记号")
	var r := M.check("[coin_[coin=1]short]")
	t.eq(r.strip, "[coin_short]", "第一次清完拼出 [coin_short]")
	t.eq(r.strip2, "", "再清一次才没了")
	t.check(not r.idempotent, "不是一次清干净")
	t.eq(r.leftover, 1, "第一次清完还剩 1 个前缀")
	_same(t, r, "拼接")
	var ok := M.check("买：[coin_short=3]，修：[coin=5]")
	t.check(ok.idempotent, "普通样本清一次就干净")


static func run_samples(t: TestCase) -> void:
	t.begin("MOD-394 · 真实原因串（中英）：原实现与独立一致")
	var keep := UiText.lang
	var all := M.samples()
	t.eq(UiText.lang, keep, "取样后语言还原")
	t.eq(all.size(), 15, "15 条")
	for s in all:
		var r := M.check(s[1])
		_same(t, r, s[0])
		t.eq(r.leftover, 0, "%s：清完不剩记号" % s[0])
	var fee := M.check(all[2][1])
	t.check(fee.strip.contains("（）"), "付不起撤离点：费用括号清成空括号「%s」" % fee.strip)
	var en_fee := M.check(all[9][1])
	t.check(en_fee.strip.contains("()"), "英文同：「%s」" % en_fee.strip)
