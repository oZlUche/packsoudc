## P07-T11 trial "swap back to your own bag and keep the same goods" (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_packing.gd -- --table
##                                                                                     <- the A1 comparison table (markdown) on stdout
## Every row is a list of steps from Brutus' start (lent A, B, C; own leather bags 1 and 2 on the rack; the shortsword
## across A and B; the salve in C), run through [P07LoanLayout] on the copy and judged by [P07TrialPacking.look].
## Exit 0 = every row came out as the card says (refusal and gaps). Loan bags are shown as L+n (n above
## P07LoanLayout.LOAN_UID); the grids are printed for the start and every row whose layout differs from it.
extends CliTool

const P := preload("res://core/run/faith/p07_trial_packing.gd")
const L := preload("res://core/run/faith/p07_loan_layout.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		var bad := 0
		for row in P.A1:
			var out := P.run_steps(row["steps"])
			var r: Dictionary = out["look"]
			if String(out["refused"]) != String(row["refuse"]) or r["gaps"] != row["gaps"] or not bool(r["legal"]) \
					or not bool(r["goods_ok"]):
				bad += 1
				print("A1 MISMATCH ", row["name"], " → ", P.sig(r), " refused ", out["refused"])
		print(table())
		print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", P.A1.size(), bad])
		finish(0 if bad == 0 else 1)
		return
	print("usage: --table")
	finish(2)


#region tables
static func _step_text(st: Array) -> String:
	match String(st[0]):
		"swap":
			return "换 %s ← 自有 %d" % [st[1], int(st[2])]
		"move":
			return "%s → (%d,%d) 转 %d" % ["短剑" if String(st[1]) == "sword" else String(st[1]), (st[2] as Vector2i).x,
				(st[2] as Vector2i).y, int(st[3])]
		"unload":
			return "卸下 %s" % st[1]
		"put_back":
			return "放回 %s" % st[1]
	return String(st[0])


static func _slots_text(r: Dictionary) -> String:
	var parts := PackedStringArray()
	for row in r["slots"]:
		var k := String(row["kind"])
		if k == L.LOAN:
			parts.append("%s 借 L+%d（%s）" % [row["slot"], int(row["uid"]) - L.LOAN_UID, row["loan"]])
		elif k == L.OWN:
			parts.append("%s 自有 %d 号 %d" % [row["slot"], int(row["no"]), int(row["uid"])])
		else:
			parts.append("%s 空" % row["slot"])
	return "；".join(parts)


static func table() -> String:
	var out := PackedStringArray()
	out.append("| 行 | 步骤（从起点） | 拒绝 | 三个槽位 | 短剑压在 | 空格（手算 / 真实） | 差距 | 达成 |")
	out.append("|---|---|---|---|---|---|---|---|")
	var grids := PackedStringArray()
	var start := "\n".join(L.diagram(P.lay_of(P.fresh()), P.db()))
	grids.append("**起点**（大写 = 包的空格，小写 = 有货的格，`.` = 没有包）\n\n```text\n%s\n```" % start)
	for row in P.A1:
		var res := P.run_steps(row["steps"])
		var r: Dictionary = res["look"]
		var steps := PackedStringArray()
		for st in row["steps"]:
			steps.append(_step_text(st))
		out.append("| %s | %s | %s | %s | %s | %d / %d | %s | %s |" % [row["name"], "，".join(steps) if steps.size() > 0 else "（原样）",
			String(res["refused"]) if String(res["refused"]) != "" else "—", _slots_text(r), r["sword_on"],
			int(r["room"]["free"]), int(r["room"]["real_free"]), ", ".join(PackedStringArray(r["gaps"])) if not (r["gaps"] as Array).is_empty() else "—",
			"是" if bool(r["met"]) else "否"])
		var grid := "\n".join(L.diagram(P.lay_of(res["state"]), P.db()))
		if grid != start:
			grids.append("**%s**\n\n```text\n%s\n```" % [row["name"], grid])
	return "\n".join(out) + "\n\n" + "\n\n".join(grids)
#endregion
