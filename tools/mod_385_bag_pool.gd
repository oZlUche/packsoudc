## MOD-385 包池筛选与抽取对照表（只读道具库与 standard 包池，只用本地随机源，不写文件）：
##     godot --headless --path . --script res://tools/mod_385_bag_pool.gd -- --table
## 退出 0 = 原 pick 与独立抽取逐次一致、断点重放一致，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_385/mod385_bag_pool.gd")
const T := preload("res://tests/run/test_mod_385_bag_pool.gd")
const SEED := 20263850

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 抽取 %s" % ["不变" if same_rand else "有变",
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


static func _f(x: float) -> String:
	return ("%.4f" % x).rstrip("0").rstrip(".") if absf(x) >= 0.00005 else "0"


static func _screen(title: String, entries: Array, cap: int) -> Array[String]:
	var lines: Array[String] = ["", "## " + title, "", "| 表序 | 包 | 权重 | 稀有度 | 是包 | 结果 |", "|---:|---|---:|---:|---|---|"]
	for r in M.screen(entries, T._items(), cap):
		lines.append("| %d | %s | %s | %s | %s | %s |" % [r.index, String(r.bag) if r.bag != &"" else "（空 id）", _f(r.weight),
			str(r.rarity) if r.rarity >= 0 else "—", "是" if r.is_bag else "否", "留下" if r.kept else r.why])
	return lines


static func _draws(title: String, cands: Array[BagPoolEntry], seed_: int, n: int, boost: Array, mult: float) -> Array[String]:
	var iv := M.intervals(cands, boost, mult)
	var lines: Array[String] = ["", "## " + title, "", "| 候选序 | 包 | 权重 | 加权 | 加权后 | 区间 |", "|---:|---|---:|---|---:|---|"]
	for i in (iv.rows as Array).size():
		var r: Dictionary = iv.rows[i]
		lines.append("| %d | %s | %s | %s | %s | (%s, %s] |" % [i, String(r.bag), _f(r.weight), "× " + _f(mult) if r.boosted else "—", _f(r.eff), _f(r.lo), _f(r.hi)])
	lines.append("")
	lines.append("合计 %s。种子 %d 连抽 %d 次：" % [_f(iv.total), seed_, n])
	lines.append("")
	lines.append("| 次 | 方式 | 掷 | u | 掷点 | 命中 | 包 | 下一个 u | 原 pick |")
	lines.append("|---:|---|---:|---:|---:|---:|---|---:|---|")
	var mine := RandomNumberGenerator.new()
	mine.seed = seed_
	var orig := RandomNumberGenerator.new()
	orig.seed = seed_
	for i in n:
		var d := M.draw(cands, mine, boost, mult)
		var got := BagPool.pick(cands, orig, boost, mult)
		if got != d.bag or orig.state != mine.state:
			all_ok = false
		lines.append("| %d | %s | %d | %s | %s | %d | %s | %s | %s |" % [i + 1, d.mode, d.rolls, _f(d.u) if d.rolls > 0 else "—",
			_f(d.roll) if d.mode == M.MODE_ROLL else "—", d.index, String(d.bag) if d.bag != &"" else "（无）", _f(d.next), "同" if got == d.bag else String(got)])
	return lines


static func table() -> String:
	var lines: Array[String] = ["# MOD-385 包池筛选与抽取"]
	var std := BagPool.standard()
	lines.append_array(_screen("standard 包池 · 上限 1", std.entries, 1))
	var made: Array = [T._e("bag_small", 6.0), null, T._e("bag_long", 0.0), T._e("sack", -1.0), T._e("no_such_bag", 1.0), T._e("", 1.0),
		T._e("earth_crystal", 1.0), T._e("studded_satchel", 1.0), T._e("treasure_satchel", 0.4), T._e("bag_small", 4.0)]
	lines.append_array(_screen("自造行 · 上限 2", made, 2))
	var two := T._two()
	var none: Array[BagPoolEntry] = []
	lines.append_array(_draws("空候选", none, 1, 2, [], 1.0))
	lines.append_array(_draws("小包 6、长包 4", two, 1, 5, [], 1.0))
	lines.append_array(_draws("长包 × 2（部分加权）", two, 1, 5, [&"bag_long"], 2.0))
	lines.append_array(_draws("小包 × 0（部分乘零）", two, 1, 5, [&"bag_small"], 0.0))
	lines.append_array(_draws("全体 × 0", two, 1, 3, [&"bag_small", &"bag_long"], 0.0))
	lines.append_array(_draws("小包 × −1（合计为负）", two, 1, 3, [&"bag_small"], -1.0))
	lines.append_array(_draws("standard · 上限 1 · 长包与箭袋 × 2", std.candidates(T._items(), 1), SEED, 8, [&"bag_long", &"quiver"], 2.0))
	lines.append_array(["", "## 逐次对照与断点重放（standard 全表，200 次 / 100 次第 37 次断开）", "", "| 加权 | 倍率 | 逐次一致 | 断点重放 |", "|---|---:|---|---|"])
	var cands := std.candidates(T._items(), -1)
	for s in [[[], 1.0], [[&"bag_long", &"quiver"], 2.0], [[&"bag_long", &"quiver"], 0.0], [[&"bag_long", &"quiver"], -1.0]]:
		var cmp := M.compare(cands, SEED, 200, s[0], s[1])
		var rep := M.replay(cands, SEED, 100, 37, s[0], s[1])
		all_ok = all_ok and cmp.same and rep.same
		lines.append("| %s | %s | %s | %s |" % [str(s[0]) if not (s[0] as Array).is_empty() else "—", _f(s[1]), "是" if cmp.same else "否", "是" if rep.same else "否"])
	return "\n".join(lines)
