## P07-T16 trial "go around a fight, keep the first fight's shield" (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_star.gd -- --table
##                                                                                     <- the chances at the two points and the
##                                                                                        A1 rows (markdown) on stdout
## Every row starts a fresh copy of L2-07's FULL sample (04P3 held, both uses left), picks and confirms its changes in
## order with the practice's own confirm, ends the planning and walks 0 → 1 → 5 → 10 → 11 with the practice's own
## step; the first fight, the uses left and the shield are read from the practice record ([method P07TrialStar.judge]).
## Exit 0 = every row met what the card's table says.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_star.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		var rows := T.table_a1()
		var bad := 0
		for row in rows:
			if not bool(row["ok"]):
				bad += 1
				print("A1 MISMATCH ", row["key"], " want ", row["want"], " got ", row["got"])
		print(table(rows))
		print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", rows.size(), bad])
		finish(0 if bad == 0 else 1)
		return
	print("usage: --table")
	finish(2)


static func _cell(v: Variant) -> String:
	return str(v).replace("|", "/")


static func chances_md(seed_used: int) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| seed | node | from | chances (real denominator) | not in the table |")
	out.append("|---|---|---|---|---|")
	for c in T.chances_a1(seed_used):
		var parts: PackedStringArray = []
		for row in c["chances"]:
			parts.append("%s %d/%d" % [String(row[0]), int(row[1]), int(row[2])])
		var gone: PackedStringArray = []
		for o in c["out"]:
			gone.append("%s: %s%s" % [String(o["type"]), String(o["why"]), "" if int(o["by"]) < 0 else " (%d)" % int(o["by"])])
		out.append("| %d | %d | %s | %s | %s |" % [seed_used, int(c["id"]), String(c["from"]), ", ".join(parts), ", ".join(gone)])
	return out


static func table(rows: Array) -> String:
	var out: PackedStringArray = []
	out.append("## Chances from the start (FULL, standard weights)")
	out.append("")
	out.append_array(chances_md(P.SEED))
	out.append_array(chances_md(T.SEED_B).slice(2))
	out.append("")
	out.append("## A1 rows")
	out.append("")
	out.append("| row | seed | changes in order | drawn | want: first fight, uses left, shield, verdict | got | fight ref (base ref) | events |")
	out.append("|---|---|---|---|---|---|---|---|")
	for row in rows:
		var drawn: PackedStringArray = []
		var ids: Array = (row["types"] as Dictionary).keys()
		ids.sort()
		for id in ids:
			drawn.append("%d→%s" % [int(id), String(row["types"][id])])
		out.append("| %s | %d | %s | %s | %s | %s %s | %d (%d) | %s |" % [String(row["key"]), int(row["seed"]), _cell(row["changes"]),
			", ".join(drawn), _cell(row["want"]), _cell(row["got"]), "OK" if bool(row["ok"]) else "MISMATCH", int(row["ref"]),
			int(row["base_ref"]), "; ".join(PackedStringArray(row["events"]))])
	return "\n".join(out)
