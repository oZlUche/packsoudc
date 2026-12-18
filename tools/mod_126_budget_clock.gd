## MOD-126：带入预算与倒计时场景表（free_mode 种子 7；预算用副本另配 500）：预览与开局实况，以及一局里的扣步流水。
##
##     godot --headless --path . --script res://tools/mod_126_budget_clock.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_126_budget_clock.gd")
const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_126/mod126_clock.gd")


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
	var ch := T.budget_chapter()
	var lines: Array[String] = ["## preview vs started run (budget %d, every %d over = 1 step)" % [T.BUDGET, ch.carry_over_cost], "",
		"| case | real | effective | over | penalty | preview limit | run limit | closes at (preview / run) | match |", "|---|---|---|---|---|---|---|---|---|"]
	for row in [["exact", 500, {}], ["49 over", 549, {}], ["one step over", 550, {}], ["far over", 900, {}], ["budget off", 900, {"map.budget": false}], ["countdown off", 900, {"map.countdown": false}]]:
		var p := M.preview(ch, &"", int(row[1]), Mod06Config.from(row[2]))
		var one := T._start(c, ch, int(row[1]), row[2])
		var kk := T._clock(one, row[2])
		kk.bind(int(row[1]), p)
		var chk := kk.check()
		var r: Dictionary = chk["read"]
		lines.append("| %s | %d | %d | %d | %d | %d | %d | %d / %d | %s |" % [row[0], p["real"], p["effective"], p["over"], p["penalty"], p["limit"], r["limit"],
			p["closes_at"], r["closes_at"], "yes" if chk["ok"] else JSON.stringify(chk["diffs"])])
	lines += ["", "## ledger (no carry, limit 60, closes at 30)", "", "| step | reason | clock | spent | left | closed | crossed | phase |", "|---|---|---|---|---|---|---|---|"]
	var rs := T._start(c, T06._ch("free_mode"), 0)
	var k := T._clock(rs)
	k.watch()
	rs.step_to(rs.travel.available_moves()[0])
	T.wait(rs, 2)
	rs.travel.clock.total = 27
	T.wait(rs, 1)
	T.wait(rs, 4)
	T.wait(rs, 40)
	T.wait(rs, 5)
	for i in k.rows.size():
		var row: Dictionary = k.rows[i]
		lines.append("| %d | %s | %d | %d | %d | %s | %s | %d |" % [i + 1, row["reason"], row["clock"], row["spent"], row["left"], row["closed"], row["crossed"], row["phase"]])
	lines += ["", "- notices: %d; ends: `%s`" % [k.notices, JSON.stringify(k.ends)]]
	k.unwatch()
	return "\n".join(lines) + "\n"
