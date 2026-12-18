## MOD-142：随机点首次揭晓与再访（free_mode 种子 7）：全开三处、关项两处、离返、揭晓后单关。每行与原 step_to（关项用规则副本）对照。
##
##     godot --headless --path . --script res://tools/mod_142_random_reveal.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_142_random_reveal.gd")
const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_142/mod142_reveal.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func _row(lines: Array[String], name: String, p: Dictionary, rc: Dictionary, same: Variant) -> void:
	lines.append("| %s | %d | %s | %s | %s | %s | %d | %s | %s | %s |" % [name, rc["to"], p["state"],
		",".join(p.get("candidates", [])) if p.has("candidates") else "—", rc["kind"], rc["type"], rc["reveals"],
		",".join(rc["added"]) if not (rc["added"] as Array).is_empty() else "—", rc["dropped"] if String(rc["dropped"]) != "" else "—", same])


static func table() -> String:
	var c := T06._content()
	var lines: Array[String] = ["## random points, seed 7", "",
		"| case | node | peek | candidates | kind | type | reveals | init keys | dropped | same as original |",
		"|---|---|---|---|---|---|---|---|---|---|"]
	for spec in [["all on", T.SPAWN, 5, {}], ["all on", 19, 20, {}], ["all on", 37, 43, {}],
			["search off", T.SPAWN, 5, {"map.search": false}], ["chest off", 19, 20, {"map.chest": false}]]:
		var a := T._ctl(c, spec[3])
		var b := T._run(c)
		a.travel.current_id = int(spec[1])
		b.travel.current_id = int(spec[1])
		var d := T._desk(b, spec[3])
		var p := d.peek(int(spec[2]))
		var r := d.go(int(spec[2]), "x")
		a.step_to(int(spec[2]))
		_row(lines, spec[0], p, r["receipt"], T._state(b, int(spec[2])) == T._state(a, int(spec[2])) and T._map(b) == T._map(a))
	# 离返与揭晓后单关（5 号：全开揭成搜索，没选就走开）
	var a2 := T._run(c)
	var b2 := T._run(c)
	var d0 := T._desk(b2)
	d0.go(5, "y1")
	a2.step_to(5)
	d0.go(T.SPAWN, "y2")
	a2.step_to(T.SPAWN)
	var p2 := d0.peek(5)
	var r2 := d0.go(5, "y3")
	a2.step_to(5)
	_row(lines, "revisit", p2, r2["receipt"], T._state(b2, 5) == T._state(a2, 5))
	d0.go(T.SPAWN, "y4")
	a2.step_to(T.SPAWN)
	var d1 := T._desk(b2, {"map.search": false}, d0.book)
	var p3 := d1.peek(5)
	var r3 := d1.go(5, "y5")
	a2.step_to(5)
	_row(lines, "search off after reveal", p3, r3["receipt"], "— (control stays on)")
	lines.append("")
	lines.append("last row: original (search on) pops the search event again; closed pass opens nothing (pending empty %s, session %s)" % [
		b2.events.pending.is_empty(), b2.events.current_search != null])
	return "\n".join(lines) + "\n"
