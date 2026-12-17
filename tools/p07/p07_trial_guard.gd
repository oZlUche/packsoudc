## P07-T09 trial "leave one shield place free and still hold" (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_guard.gd -- --table
##                                                                                     <- the comparison tables (markdown) on stdout
## Every row is a choice of what the three constructed places hold, judged by [P07TrialGuard.look] on L2-19's
## [P07MarcusGuard] with the real block of each shield definition. Exit 0 = every A1 row came out as the card says.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_guard.gd")
const G := preload("res://core/run/faith/p07_marcus_guard.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		var bad := 0
		for row in T.A1:
			var r := T.look(T.state_of(row))
			if int(r["guard"]["group"]) != StatMath.from_float(float(row[3])) or bool(r["met"]) != bool(row[4]):
				bad += 1
				print("A1 MISMATCH ", row, " → ", T.sig(r))
		print(table())
		print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", T.A1.size(), bad])
		finish(0 if bad == 0 else 1)
		return
	print("usage: --table")
	finish(2)


static func _row(cells: Array) -> String:
	return "| " + " | ".join(PackedStringArray(cells.map(func(c) -> String: return str(c)))) + " |"


static func _num(v: int) -> String:
	return G.shown(v)


static func _name(sample: String, uid: int) -> String:
	return T.shield_name(sample, uid, "zh") if uid > 0 else "—"


static func _places(sample: String, r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for p in r["places"]:
		var uid := int(p["uid"])
		if uid == 0:
			parts.append("位%d 空" % (int(p["at"]) + 1))
			continue
		var role := String(p["role"])
		var what := ""
		match role:
			T.R_MAIN:
				what = "主盾 %s" % _num(int(p["part"]))
			T.R_SECOND:
				what = ("副盾 %s → %s" % [_num(int(p["value"])), _num(int(p["part"]))]) if String(r["ch"]) == T.MARCUS \
					else "%s，原规则不计" % _num(int(p["value"]))
			_:
				what = "剔除（%s）" % String(p["why"])
		parts.append("位%d %s · %s" % [int(p["at"]) + 1, _name(sample, uid), what])
	return "<br>".join(parts)


static func _win(r: Dictionary) -> String:
	var g: Dictionary = r["guard"]
	match String(g["win_from"]):
		G.WIN_GROUP:
			return "盾组 %s" % _num(int(g["win"]))
		G.WIN_OTHER:
			return "独立来源 %s（%s）" % [_num(int(g["win"])), String(g["other_kind"])]
	return "无"


static func _gaps(r: Dictionary) -> String:
	return "**达标**" if bool(r["met"]) else ", ".join(PackedStringArray(r["gaps"]))


## Every A1 row, then what each choice changed against all three on
static func table() -> String:
	var out: PackedStringArray = []
	out.append("## 起点（真实定义，品质 0；位置是构造的，只表示可选数量）")
	out.append("")
	out.append(_row(["编号", "定义", "名字", "格挡", "盾身份"]))
	out.append(_row(["---", "---", "---", "---", "---"]))
	var shield := T.is_shield_of(T.S_THREE)
	for s in T.shields_of(T.S_THREE):
		out.append(_row([int(s["n"]), String(s["id"]), _name(T.S_THREE, int(s["uid"])), _num(int(s["value"])),
			"是" if bool(shield[int(s["uid"])]) else "否"]))
	out.append("")
	out.append("## A1 各选择（目标：至少空出一处，盾组胜出且挡 ≥ 11）")
	out.append("")
	out.append(_row(["选择", "角色", "三处", "副盾合计 → 折 40%", "盾组", "独立来源", "胜出", "空位", "结论"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---", "---"]))
	var full := T.look(T.fresh(T.S_THREE))
	for row in T.A1:
		var r := T.look(T.state_of(row))
		var g: Dictionary = r["guard"]
		out.append(_row([row[0], "马库斯" if String(row[2]) == T.MARCUS else "其他角色（%s）" % row[2], _places(T.S_THREE, r),
			"%s → %s" % [_num(int(g["second_sum"])), _num(int(g["second_part"]))], _num(int(g["group"])),
			_num(int(g["other_value"])) if int(g["other_value"]) > 0 else "—", _win(r),
			",".join(PackedStringArray((r["empty"] as Array).map(func(i) -> String: return "位%d" % (int(i) + 1)))) if not (r["empty"] as Array).is_empty() else "—",
			_gaps(r)]))
	out.append("")
	out.append("## 确认后的对照（原样 = 三件全装）")
	out.append("")
	out.append(_row(["选择", "盾组 原样 → 所选", "主盾 原样 → 所选", "空出", "取下的盾（原来贡献）", "挪位", "少挡", "原样 / 所选"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---"]))
	for row in T.A1:
		if String(row[2]) != T.MARCUS:
			continue
		var r := T.look(T.state_of(row))
		var c := T.compare(full, r)
		var gone: PackedStringArray = []
		for f in c["removed"]:
			gone.append("%s（%s %s）" % [_name(T.S_THREE, int(f["uid"])), "主盾" if String(f["role"]) == T.R_MAIN else "副盾", _num(int(f["part"]))])
		var moves: PackedStringArray = []
		for m in c["moved"]:
			moves.append("%s 位%d → 位%d" % [_name(T.S_THREE, int(m["uid"])), int(m["from"]) + 1, int(m["to"]) + 1])
		out.append(_row([row[0], "%s → %s" % [_num(int(c["group"][0])), _num(int(c["group"][1]))],
			"%s → %s%s" % [_name(T.S_THREE, int(c["main"][0])), _name(T.S_THREE, int(c["main"][1])), "（不变）" if bool(c["same_main"]) else ""],
			",".join(PackedStringArray((c["freed"] as Array).map(func(i) -> String: return "位%d" % (int(i) + 1)))) if not (c["freed"] as Array).is_empty() else "—",
			"<br>".join(gone) if not gone.is_empty() else "—", "<br>".join(moves) if not moves.is_empty() else "—", _num(int(c["lost"])),
			"%s / %s" % ["达标" if bool(c["met"][0]) else "不达标", "达标" if bool(c["met"][1]) else "不达标"]]))
	out.append("")
	out.append("## 身份显式给（圆盾 3 不给盾身份，同名也不进组）")
	out.append("")
	out.append(_row(["选择", "三处", "盾组", "独立来源", "胜出", "结论"]))
	out.append(_row(["---", "---", "---", "---", "---", "---"]))
	var named := {T.UID0 + 1: true, T.UID0 + 2: true, T.UID0 + 3: false}
	for row in [["all three", [1, 2, 3]], ["take off round 2", [1, 0, 3]]]:
		var r := T.look(T.state_of([row[0], row[1], T.MARCUS]), named)
		var g: Dictionary = r["guard"]
		out.append(_row([row[0], _places(T.S_THREE, r), _num(int(g["group"])),
			"%s（%s）" % [_num(int(g["other_value"])), String(g["other_kind"])] if int(g["other_value"]) > 0 else "—", _win(r), _gaps(r)]))
	return "\n".join(out)
