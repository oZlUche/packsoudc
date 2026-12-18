## MOD-137：营地餐食饱腹流水（free_mode，酸麦 + 蜜瓜：饱腹 5、负重 +1、回血 +5）：每次到达 / 耗时的饱腹、状态、实际负重加成与回血编译。
##
##     godot --headless --path . --script res://tools/mod_137_meal_expiry.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_137_meal_expiry.gd")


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
	var c := T._content()
	var s := T._start(c)
	var bare := T._start(c, {}, false)
	var k := T._k(s)
	var base := bare.buff_context().carry_capacity_bonus
	var lines: Array[String] = ["## camp meal fullness by arrival", "",
		"| # | action | node | first | satiety | state | carry bonus | regen axis | warns | ends |", "|---|---|---|---|---|---|---|---|---|---|"]
	var plan := [["spawn", 0], ["wait 2", 1], ["new", 2], ["new", 2], ["new", 2], ["back", 3], ["new", 2], ["new", 2], ["back", 3], ["new", 2], ["new", 2]]
	var i := 0
	for p in plan:
		i += 1
		match int(p[1]):
			1:
				T.wait(s, 2)
			2:
				T.fresh(s)
			3:
				T.back(s)
		var r := k.read()
		var row: Dictionary = k.book["rows"][-1] if not k.book["rows"].is_empty() and int(p[1]) > 0 else {}
		lines.append("| %d | %s | %d | %s | %d | %s | %+d | %d | %d | %d |" % [i, p[0], s.travel.current_id, str(row.get("first", "—")), r["satiety"], r["state"],
			r["carry_bonus"] - base, T._regen(s) - T._regen(bare), k.book["warns"], k.book["ends"]])
	lines.append("")
	lines.append("spent %d of %d; duplicate arrivals %d" % [k.spent(), int(k.book["start"]["satiety"]), k.book["dups"]])
	return "\n".join(lines) + "\n"
