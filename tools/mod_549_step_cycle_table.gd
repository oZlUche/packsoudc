## MOD-549：免费步周期逐步表（[Mod549FreeStepCycle]）。每个样例 × 两个种子：每一步的周期 / 倍数、免费与否、cost_of、预览、
## 时钟增量、已付步数前后、last_cost、复算、对上；样例末尾列两本账（意图次数 / 实际消耗）和计数回零点。
##
##     godot --headless --path . --script res://tools/mod_549_step_cycle_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/run/test_mod_549_free_step_cycle.gd")
const Q := preload("res://core/run/mod_549/mod549_free_step_cycle.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-549 免费步周期与实际行动点扣费", ""]
	var body: Array[String] = []
	var n := 0
	var bad := 0
	for c in T.cases():
		for p_seed in [21, 33]:
			var r := T.run_case(c, p_seed)
			var led: Dictionary = r["ledger"]
			n += 1
			var ok: bool = (r["diffs"] as Array).is_empty() and int(led["free"]) == int(c[2]) and int(led["refused"]) == int(c[3])
			if not ok:
				bad += 1
			body.append("### %s · 种子 %d（%s）" % [c[0], p_seed, c[4]])
			body.append("")
			body.append("来回点对 %d↔%d，远点 %s。意图 %d 次（被拒 %d）；实际消耗 %d，复算 %d；免费 %d 次；计数回零在第 %s 行。%s" % [
				r["pair"][0], r["pair"][1], r["far"], led["intents"], led["refused"], led["spent"], led["oracle"], led["free"],
				", ".join((led["zeros"] as Array).map(func(x: int) -> String: return str(x))) if not (led["zeros"] as Array).is_empty() else "—",
				"对上。" if ok else "对不上：" + "；".join(r["diffs"])])
			body.append("")
			body.append("| # | 动作 | 起→终 | 周期 | 倍数 | 走成 | 免费 | cost_of | 预览 | 时钟+ | 已付 | last | 复算(扣/计) | 对上 |")
			body.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
			for row in r["rows"]:
				body.append(_row(row))
			body.append("")
	lines.append("共 %d 组；对不上 %d 组。「周期」「倍数」是这一行开始时旅程上的值；「复算」= 独立公式（免费：周期 > 0 且已付 ≥ 周期）。注入 = 直接写旅程字段，不是自然可达。" % [n, bad])
	lines.append("")
	lines.append_array(body)
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 组，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)


static func _v(x: Variant) -> String:
	return "—" if x == null or int(x) == Q.NO_COST else str(x)


static func _row(row: Dictionary) -> String:
	var op := String(row["op"])
	var w: Dictionary = row["want"]
	var b: Dictionary = row["before"]
	var a: Dictionary = row.get("after", b)
	var label := op
	if row.has("v"):
		label = "%s=%s%s" % [op, row["v"], "（注入）" if row["inject"] else "（宿主）"]
	elif op == "path":
		label = "path×%d 整段预览（复算 %s，实走 %s）" % [row["k"], row["want_sum"], row.get("walked", "—")]
	var want := "—" if w.is_empty() else "%d/%d%s" % [w["actions"], w["paid"], "·免" if w["free"] else ""]
	return "| %d | %s | %d→%d | %d | %d | %s | %s | %s | %s | %s | %d→%d | %d | %s | %s |" % [row["i"], label, row["from"], row["to"],
		row["every"], row["mult"], "是" if row["ok"] else "拒", "是" if row["free0"] else "", _v(row["cost"]), _v(row["preview"]),
		_v(row.get("spent", null)), b["paid"], a["paid"], a["last"], want, "是" if (row["diffs"] as Array).is_empty() else "否：" + "；".join(row["diffs"])]
