## P07-T12 trial "one cell, both daggers gain" (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_honor.gd -- --table
##                                                                                     <- the A1 comparison table (markdown) on stdout
## Every table row confirms one or more cells for the phalera from L2-20's constructed loan_items board (7 points =
## silver, 8 = gold), compared with the phalera where it stood on the same board with the same points
## ([method P07MarcusHonorPreview.compare]) and judged by [method P07TrialHonor.judge]. Exit 0 = every row matched.
extends CliTool

const H := preload("res://core/run/faith/p07_trial_honor.gd")
const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		var bad := 0
		for row in H.A1:
			var m := H.misses(row)
			if not m.is_empty():
				bad += 1
				print("A1 MISMATCH ", row["name"], " → ", m)
		print(table())
		print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", H.A1.size(), bad])
		finish(0 if bad == 0 else 1)
		return
	print("usage: --table")
	finish(2)


static func _shorts(rows: Array) -> String:
	var out := PackedStringArray()
	for e in rows:
		out.append(H.short_of(int(e["uid"])))
	return "、".join(out) if out.size() > 0 else "—"


static func table() -> String:
	var out := PackedStringArray()
	out.append("| 行 | 起点 | 确认的落点（依次） | 拒绝 | 受益（按实例） | 得到 | 保留 | 失去 | 空格 原样 → 试摆 | 差距 | 达标 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|")
	var grids := PackedStringArray()
	grids.append("**原盘**（M 徽记，1～5 匕首 K1～K5，S 小盾，A / B / C 包的空格，`.` 没有包；坐标从零起，先列后行）\n\n```text\n%s\n```"
		% "\n".join(S.diagram(H.sample_of())))
	for row in H.A1:
		var res := H.run_steps(row["steps"], String(row["sample"]))
		var r: Dictionary = res["result"]
		var steps := PackedStringArray()
		for st in row["steps"]:
			steps.append("(%d,%d)" % [st.x, st.y])
		var pts := int(H.POINTS[String(row["sample"])])
		if String(res["refused"]) != "":
			out.append("| %s | %d 点 | %s | %s | — | — | — | — | — | — | — |" % [row["name"], pts, " → ".join(steps), res["refused"]])
			continue
		var look: Dictionary = r["look"]
		var cmp: Dictionary = r["compare"]
		var gaps := PackedStringArray()
		for g in look["gaps"]:
			gaps.append(String(g) + (" " + "、".join(PackedStringArray(look["missing"])) if String(g) == H.G_MISS else ""))
		out.append("| %s | %d 点 | %s | — | %s | %s | %s | %s | %d → %d | %s | %s |" % [row["name"], pts, " → ".join(steps),
			"、".join(PackedStringArray(look["lit"])) if not (look["lit"] as Array).is_empty() else "—", _shorts(cmp["gained"]),
			_shorts(cmp["kept"]), _shorts(cmp["lost"]), int(cmp["before"]["free"]), int(cmp["after"]["free"]),
			"，".join(gaps) if gaps.size() > 0 else "—", "是" if bool(look["met"]) else "否"])
		if bool(look["met"]) or String(row["name"]) == "silver_0_2":
			var moved := H.board_now(res["state"])
			var circle: Array = cmp["after"]["cells"]
			grids.append("**%s**（`+` = 圈里没有受益者的格）\n\n```text\n%s\n```" % [row["name"], "\n".join(S.diagram(H.sample_of(), moved, circle))])
	return "\n".join(out) + "\n\n" + "\n\n".join(grids)
