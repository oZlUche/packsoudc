## MOD-423 证据表：单次探针（原 unpaid）各情形、固定种子战斗逐次对照、换序与开关明细的差异。
## godot --headless --path . --script res://tools/mod_423_chance_order.gd
extends SceneTree

const X := preload("res://core/run/mod_423/mod423_chance.gd")


func _specs(s: Array) -> String:
	return "、".join(s.map(func(x: Array) -> String: return ("概率 %d%%" if x[0] == "c" else "耐力 %d") % int(x[1])))


func _rolls(rs: Array) -> String:
	if rs.is_empty():
		return "—"
	return "、".join(rs.map(func(r: Dictionary) -> String: return "%d≤%d %s" % [int(r["value"]), int(r["need"]), "中" if bool(r["hit"]) else "不中"]))


func _fight(out: Array[String], title: String, f: Dictionary) -> void:
	out.append("### %s（种子 %d，耐力 20，每秒一次，12 秒）" % [title, int(f["seed"])])
	out.append("")
	out.append("| 时刻 | 实际掷骰 | 是否出手 | 拦下的那笔 | 预期掷骰 | 预期首次失败 | 一致 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- |")
	for r: Dictionary in f["rows"]:
		var w: Dictionary = r["want"]
		out.append("| %.1f s | %s | %s | %s | %s | %s | %s |" % [StatMath.to_float(int(r["t"])), _rolls(r["rolls"]), "出手" if bool(r["fire"]) else "跳过",
			r["cost"] if r["cost"] != "" else "—", _rolls(w["rolls"]), str(w["fail"]), "是" if bool(r["match"]) else "否"])
	out.append("")
	out.append("其余用途的骰子 %d 个，副本核对%s；全部一致：%s。" % [int(f["others"]), "一致" if bool(f["other_ok"]) else "不一致", "是" if bool(f["all_match"]) else "否"])
	out.append("")


func _init() -> void:
	var out: Array[String] = ["# MOD-423 概率条件短路与战斗随机序列", "", "种子 7 的前 6 个 1..100 随机数：%s" % str(X.first_rolls(7, 6)), "", "## 单次探针（原 RuleEngine.unpaid，耐力 20）", ""]
	out.append("| 条件顺序 | 实际掷骰 | 首次失败 | 是否放行 | 拦下原因 | 之后的随机值 | 与副本一致 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- |")
	var v0 := int(X.first_rolls(7, 1)[0])
	for s in [[["c", 0]], [["c", 100]], [["c", -5]], [["c", 150]], [["c", v0]], [["c", v0 - 1]], [["c", 100], ["c", 50]], [["c", v0 - 1], ["c", 100]],
			[["s", 30], ["c", 50]], [["c", 100], ["s", 30]], [["s", 12], ["c", 100], ["s", 12]]]:
		var p := X.probe(s)
		var info: Dictionary = p["info"]
		out.append("| %s | %s | %s | %s | %s | %d | %s |" % [_specs(s), _rolls(p["rolls"]), str(p["fail"]), "放行" if bool(p["fire"]) else "拦下",
			JSON.stringify(info).replace("|", "\\|") if not info.is_empty() else "—", int(p["next"]), "是" if bool(p["match"]) else "否"])
	out.append("")
	out.append("## 固定种子战斗")
	out.append("")
	var w := X.reorder([["c", 50], ["s", 3]], [["s", 3], ["c", 50]])
	_fight(out, "概率在前：概率 50%、耐力 3", w["fight_a"])
	_fight(out, "耐力在前：耐力 3、概率 50%", w["fight_b"])
	out.append("## 换序与开关")
	out.append("")
	var r := X.reorder([["c", 100], ["s", 30]], [["s", 30], ["c", 100]])
	out.append("- 单次（概率 100%%、耐力 30 ↔ 耐力 30、概率 100%%）：掷骰 %d ↔ %d 次，之后的随机值 %d ↔ %d" % [(r["a"]["rolls"] as Array).size(), (r["b"]["rolls"] as Array).size(), int(r["a"]["next"]), int(r["b"]["next"])])
	out.append("- 整场换序：出手时刻 %s ↔ %s；掷骰流%s" % [str(w["fight_a"]["fires"].map(func(x: int) -> float: return StatMath.to_float(x))), str(w["fight_b"]["fires"].map(func(x: int) -> float: return StatMath.to_float(x))), "不同" if bool(w["rng_diff"]) else "相同"])
	var s := X.switch_case([["c", 50], ["s", 3]])
	out.append("- 开关开 / 关 / 非布尔同一场：掷骰流与出手%s" % ("逐条一样" if bool(s["same"]) else "不一样"))
	var dir := "res://docs/collaboration/推进/工作中/claude-4/MOD-423-evidence"
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("chance.md"), FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()
	print("\n".join(out))
	quit()
