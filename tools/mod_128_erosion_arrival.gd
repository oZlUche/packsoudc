## MOD-128：侵蚀推进与落点结算流水表（进阶十，free_mode 种子 7，体力放宽到 40）：外壳收据与不装外壳的原侵蚀场逐行对照。
##
##     godot --headless --path . --script res://tools/mod_128_erosion_arrival.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_128_erosion_arrival.gd")
const T06 := preload("res://tests/run/test_mod_06_switches.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func table() -> String:
	var c := T06._content()
	var rs := T._start(c)
	var ctl := T._start(c)
	var g := T._gate(rs)
	var lines: Array[String] = ["## erosion receipts (shell) vs original field", "",
		"| # | action | clock | bands | crossed | next at | warned | node | entered | depth | vitality | items eroded | replay | same as original |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var plan := [["wait 12", 12], ["wait 6", 6], ["step", 0], ["wait 10", 10], ["jump to 41 + step", -1], ["wait 1", 1], ["step back", -2], ["replay settle", -3], ["wait 1", 1]]
	var i := 0
	for p in plan:
		i += 1
		var n: int = p[1]
		var reps := int(g.book["replays"])
		for r in [rs, ctl]:
			if n > 0:
				T.wait(r, n)
			elif n == 0:
				T._out_step(r)
			elif n == -1:
				r.travel.clock.total = 41
				T._out_step(r)
			elif n == -2:
				r.step_to(r.travel.history[r.travel.history.size() - 2])
			elif n == -3 and r == rs:
				r.travel.erosion.settle(r.current_node(), true)
		var a: Dictionary = g.book["acts"].get(str(rs.travel.clock.total), {})
		var k := g.settle_key(rs.current_node(), n != 1 and n != 6 and n != 10 and n != 12)
		var s: Dictionary = g.book["settles"].get(k, {})
		var rd := g.read()
		var eroded := []
		for h in s.get("items", []):
			eroded.append("%s %d→%d" % [h["id"], h["from"], h["to"]])
		lines.append("| %d | %s | %d | %d | %s | %d | %d | %d | %s | %s | %s | %s | %d | %s |" % [i, p[0], rd["clock"], rd["bands"], str(a.get("crossed", "—")), rd["next_at"], int(rd["warned_for"]),
			rs.travel.current_id, str(s.get("entered", "—")), str(s.get("depth", "—")), str(s.get("vitality", "—")), ", ".join(eroded) if not eroded.is_empty() else "—",
			int(g.book["replays"]) - reps, str(T._state(rs) == T._state(ctl))])
	lines.append("")
	lines.append("vitality shell %d / original %d; erosion rng shell %d / original %d; warnings on record %d" % [rs.vitality.current, ctl.vitality.current,
		rs.rng.index_of(ErosionField.STREAM), ctl.rng.index_of(ErosionField.STREAM), g.book["warnings"]])
	return "\n".join(lines) + "\n"
