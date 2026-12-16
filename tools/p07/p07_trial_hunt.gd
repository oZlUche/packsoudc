## P07-T01 hunt trial (nothing is saved, the real foe is never written):
##     godot --headless --path . --script res://tools/p07/p07_trial_hunt.gd -- --table
##                                                                                  <- every sample x choice x length (markdown)
extends CliTool


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		print(table())
		finish(0)
		return
	finish(0)


## Every sample with every choice of main and second target (none included) and both lengths
static func table() -> String:
	var lines: PackedStringArray = ["| 样本 | 账本 | 长度 | 主标 | 副标 | 第一档 | 第二档 | 护甲减 | 恢复减 | 达标 | 差距 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	for s in P07TrialHunt.SAMPLES:
		var ts := P07TrialHunt.targets(s)
		var mains: Array = ts.duplicate()
		if mains.is_empty():
			mains = [&""]
		for length in P07TrialHunt.LENGTHS:
			for m in mains:
				var seconds: Array = [&""]
				for o in ts:
					if o != m:
						seconds.append(o)
				for o in seconds:
					var a := P07TrialHunt.attempt(s, m, o, length)
					var r: Dictionary = a["chosen"]
					lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [s, "隔离" if a["isolated"] else "实战", length, String(r["plan"]["primary"]),
						String(r["plan"]["secondary"]), _st(P07TrialHunt.stage_of(r, 1)), _st(P07TrialHunt.stage_of(r, 2)),
						_n(P07TrialHunt.lost(r, P07TrialHunt.ARMOR)), _n(P07TrialHunt.lost(r, P07TrialHunt.REGEN)), "是" if a["met"] else "否", ",".join(PackedStringArray(a["gaps"]))])
	return "\n".join(lines)


static func _st(s: Dictionary) -> String:
	if s.is_empty():
		return "—"
	var stacks := StringName(String(s["target"])) in [P07TrialHunt.TEMPO, P07HuntSplit.EXPOSED]
	var a := str(int(s["from"])) if stacks else _n(int(s["from"]))
	var b := str(int(s["to"])) if stacks else _n(int(s["to"]))
	return "%.1fs %s %s %s→%s" % [StatMath.to_float(int(s["t"])), String(s["kind"]), String(s["target"]), a, b]


static func _n(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v
