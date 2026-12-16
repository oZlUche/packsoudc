## P07-T02 sun trial (nothing is saved, the real foe is never written):
##     godot --headless --path . --script res://tools/p07/p07_trial_sun.gd -- --table
extends CliTool


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		print(table())
	finish(0)


static func table() -> String:
	var lines: PackedStringArray = ["| 样本 | 长度 | 接收者 | 白昼让出 | 夜里取回 | 放过 | 白天少打 | 夜里实增 | 净差 | 达标 | 差距 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	for s in P07TrialSun.SAMPLES:
		for length in P07TrialSun.LENGTHS:
			for k in P07TrialSun.keys_of(s):
				var a := P07TrialSun.attempt(s, k, length)
				var d: Dictionary = a["day"]
				var n: Dictionary = a["night"]
				var day := "—" if d.is_empty() else "%.1fs %s %s→%s" % [StatMath.to_float(int(d["t"])), d["key"], _n(int(d["base"])), _n(int(d["carry"]))]
				var night := "—" if n.is_empty() else "%.1fs %s %s→%s" % [StatMath.to_float(int(n["t"])), n["key"], _n(int(n["base"])), _n(int(n["carry"]))]
				var passes := ",".join(PackedStringArray((a["passes"] as Array).map(func(p): return "%.1fs %s" % [StatMath.to_float(int(p["t"])), p["key"]])))
				lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [s, length, k, day, night, passes, _n(int(a["lost"])), _n(int(a["gained"])), _n(int(a["net"])),
					"是" if a["met"] else "否", ",".join(PackedStringArray(a["gaps"]))])
	return "\n".join(lines)


static func _n(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v
