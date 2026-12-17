## P07-T14 trial "the last precheck" (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_appraiser.gd -- --table
##                                                                                     <- the samples and the A1 comparison
##                                                                                        table (markdown) on stdout
## Every sample starts with two of the chapter's three prechecks spent on two other pieces, the appraisal unused; the
## table lists each piece's slots with L2-12's own legality ([method P07AppraiserCheck.slot_why]) and real candidates
## ([method P07AppraiserCheck.options], for the record only: the trial never shows them before a confirm). Every A1
## row runs its steps from the start ([method P07TrialAppraiser.run_steps]) and is judged against the start by
## [method P07TrialAppraiser.judge]. Exit 0 = every row matched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_appraiser.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		var bad := 0
		for row in T.A1:
			var m := T.misses(row)
			if not m.is_empty():
				bad += 1
				print("A1 MISMATCH ", row["name"], " → ", m)
		print(table())
		print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", T.A1.size(), bad])
		finish(0 if bad == 0 else 1)
		return
	print("usage: -- --table")
	finish(2)


static func _affs(p: Dictionary) -> String:
	var out := PackedStringArray()
	for r in p["rolls"]:
		out.append(String((r as Dictionary)["id"]))
	return "[" + ", ".join(out) + "]"


static func _ints(a: Array) -> String:
	var out := PackedStringArray()
	for v in a:
		out.append(str(v))
	return "+".join(out) if out.size() > 0 else "—"


static func _step(st: Array) -> String:
	match String(st[0]):
		"slot":
			return "点 %d 的 %d 槽" % [int(st[1]), int(st[2])]
		"pick":
			return "换到 %d" % int(st[1])
		"confirm":
			return "确认"
		"stale":
			return "按旧版本确认"
		"raw":
			return "直接请求 %d %s" % [int(st[1]), str(st[2])]
		"cancel":
			return "取消"
		"reset":
			return "重试"
	return str(st)


static func table() -> String:
	var out := PackedStringArray()
	out.append("**样本**（编号 = 演练 uid；号 = 同名两件的编号；每槽：当前词条 · 原规则判定 · 真实候选，只给验收看，窗口确认前不露）")
	out.append("")
	out.append("| 样本 | 列表顺序 | 持有 | 件 | 号 | 词条 | 每槽 | 已查过 | 鉴定资格 | 能达标的件 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|")
	for name in T.ORDER:
		var s := T.fresh(name)
		for u in s["order"]:
			var p := T.piece(s, int(u))
			var slots := PackedStringArray()
			for i in (p["rolls"] as Array).size():
				var why := R.slot_why(p, i)
				var ok: Array = R.options(String(p["id"]), p["rolls"], i)["ok"]
				slots.append("%d %s · %s · %s" % [i, String((p["rolls"][i] as Dictionary)["id"]),
					"可查" if why == R.X_OK else why, "/".join(PackedStringArray(ok)) if ok.size() > 0 else "无"])
			out.append("| %s | %s | %s | %d %s | %s | %s | %s | %s | %s | %s |" % [name, _ints(s["order"]),
				_ints(s["held"]) if (s["held"] as Array).size() > 0 else "无 08P2", int(u), String(p["id"]),
				str(int(p["no"])) if int(p["no"]) > 0 else "—", _affs(p), "<br>".join(slots),
				_ints(R.seen_slots(s["rec"], int(u))), "有" if P07AppraiserCheckAppraise.piece_why(p) == R.X_OK
					else P07AppraiserCheckAppraise.piece_why(p), str(T.want(name)) if int(u) == T.want(name) else ""])
	out.append("")
	out.append("**A1 对照**（每行从初态起按步骤走；判定 = 与初态比：同一实例新增的槽、扣次、鉴定状态与每件鉴定资格）")
	out.append("")
	out.append("| 行 | 样本 | 步骤 | 拒绝 | 新增最多的件 | 新增的槽 | 扣次 | 剩余 | 鉴定保留 | 差距 | 达标 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for row in T.A1:
		var ran := T.run_steps(row["steps"], String(row["sample"]))
		var steps := PackedStringArray()
		for st in row["steps"]:
			steps.append(_step(st))
		var flow := " → ".join(steps) if steps.size() > 0 else "（不动）"
		if String(ran["refused"]) != "":
			out.append("| %s | %s | %s | %s | — | — | — | — | — | — | — |" % [row["name"], row["sample"], flow,
				ran["refused"]])
			continue
		var j := T.judge(ran["state"])
		var news: Array = (j["new"] as Dictionary).get(int(j["uid"]), [])
		out.append("| %s | %s | %s | — | %s | %s | %d | %d | %s | %s | %s |" % [row["name"], row["sample"], flow,
			str(int(j["uid"])) if int(j["uid"]) > 0 else "—", _ints(news), int(j["charged"]), int(j["left"]),
			"是" if bool(j["kept"]) else "否", String(j["gap"]) if String(j["gap"]) != "" else "—",
			"是" if bool(j["met"]) else "否"])
	return "\n".join(out)
