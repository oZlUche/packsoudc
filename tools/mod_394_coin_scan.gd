## MOD-394 金币标记对照表（只读字符串，不执行交易、不改翻译、不写文件）：
##     godot --headless --path . --script res://tools/mod_394_coin_scan.gd -- --table
## 退出 0 = 各样本原实现与独立结果一致，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_394/mod394_coin_scan.gd")

static var all_ok := true

const EDGE := [
	["无金额", "「纱布」买不了"], ["不带数", "买不了：[coin_short]"], ["零", "差：[coin_short=0]，余：[coin=0]"],
	["64 位上限", "[coin=9223372036854775807]"], ["刚过上限", "[coin_short=9223372036854775808]"], ["24 位", "费用：[coin=123456789012345678901234]"],
	["双标记", "买：[coin_short=3]，修：[coin_short=5]"], ["前残后好", "[coin_short=x] 再试：[coin_short=7]"], ["两种挨着", "[coin=9][coin_short=2]"],
	["括号", "（[coin=30]）"], ["减号", "−[coin=8]"], ["句号", "卖掉 3 件[coin=40]。"], ["英文冒号", "Fee: [coin=5]"],
	["句中空格冒号", "a :[coin=1] b"], ["两个冒号", "费用：：[coin=5]"], ["全角空格", "a　：　[coin=1]"],
	["没收尾", "没收尾：[coin_short"], ["等号后空", "[coin_short=]"], ["全角数字", "[coin_short=３]"], ["负数", "[coin=-5]"], ["小数", "[coin=1.5]"],
	["大写", "[COIN_SHORT=3]"], ["拼接", "[coin_[coin=1]short]"],
]


func run() -> void:
	var files := _files()
	seed(20263940)
	var want := randi()
	seed(20263940)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _show(s: String) -> String:
	return "`" + s.replace("\n", "\\n").replace("\t", "\\t").replace("|", "\\|") + "`" if s != "" else "（空）"


static func _v(orig: int, mine: int, overflow: bool) -> String:
	if orig == -2:
		return "不调 / 超出"
	return str(orig) + ("（超出，独立不取）" if overflow else ("" if orig == mine else "（独立 %d）" % mine))


static func _rows(title: String, list: Array) -> Array[String]:
	var lines: Array[String] = ["", "## " + title, "", "| 样本 | 原文 | has | 合法短缺 | amount | has_coin | 合法金币 | coin_amount | strip | 再清 | 残片 | 一致 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for s in list:
		var r := M.check(s[1])
		all_ok = all_ok and r.same
		lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [s[0], _show(r.text), "是" if r.has else "否", "是" if r.short_valid else "否",
			_v(r.amount, r.own_amount, r.amount_overflow), "是" if r.has_coin else "否", "是" if r.coin_valid else "否", _v(r.coin_amount, r.own_coin, r.coin_overflow),
			_show(r.strip), "同" if r.idempotent else _show(r.strip2), ", ".join(PackedStringArray(r.bad)) if not r.bad.is_empty() else "—", "是" if r.same else "否"])
	return lines


static func table() -> String:
	var lines: Array[String] = ["# MOD-394 金币标记对照"]
	lines.append_array(_rows("真实原因串（中英）", M.samples()))
	lines.append_array(_rows("边界样本", EDGE))
	return "\n".join(lines)
