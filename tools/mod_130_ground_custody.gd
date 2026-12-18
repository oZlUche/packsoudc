## MOD-130：两节点往返的实物去向表（free_mode）：开着存、先存再关、关时遗留、重开、取走后存读，每次离返每件去哪、从哪回来。
##
##     godot --headless --path . --script res://tools/mod_130_ground_custody.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_130_ground_custody.gd")
const M := preload("res://core/run/mod_130/mod130_custody.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func _fmt(list: Array, key: String) -> String:
	var parts: Array[String] = []
	for e in list:
		parts.append("#%d %s@%d" % [e["uid"], e[key], e["node"]])
	return ", ".join(parts) if not parts.is_empty() else "—"


static func table() -> String:
	var c := TestSupport.load_content("free_mode")
	var s := T._start(c)
	var k := M.new(s, "S1")
	var ab := T._ends(s)
	var a: int = ab[0]
	var b: int = ab[1]
	var lines: Array[String] = ["## ground custody over two points (A = %d, B = %d)" % [a, b], "",
		"| # | step | storing | left (uid where@node) | back (uid from@node) | landing replay | conflicts | occurrences max |", "|---|---|---|---|---|---|---|---|"]
	var x := T._sword(c)
	var y := T._sword(c)
	var plan := [["drop #%d at A, go B" % x.uid, b, func(): T._drop(s, x, Vector2(0.25, 0.5), 0.3)],
		["go A", a, func(): pass],
		["go B (store again)", b, func(): pass],
		["pause, drop #%d at B, go A" % y.uid, a, func():
			s.set_module_enabled(NodeStorageModule.ID, false)
			T._drop(s, y, Vector2(0.7, 0.4), -0.2)],
		["resume, go B", b, func(): s.set_module_enabled(NodeStorageModule.ID, true)],
		["take #%d into bag, go A" % y.uid, a, func():
			s.storage.remove(y.uid)
			s.board.try_add(y, true)],
	]
	var i := 0
	for p in plan:
		i += 1
		(p[2] as Callable).call()
		var r := T._go(k, int(p[1]))
		var replay := (r["back"] as Array).filter(func(e: Dictionary) -> bool: return e["replay_landing"]).size()
		lines.append("| %d | %s | %s | %s | %s | %d | %d | %d |" % [i, p[0], str(k.storing()), _fmt(r["left"], "where"), _fmt(r["back"], "from"), replay, r["conflicts"].size(), k.counts().values().max()])
	lines.append("")
	lines.append("final ledger:")
	lines.append("")
	for row in k.ledger():
		lines.append("- #%d %s %s@%d spot %s tilt %s" % [row["uid"], row["def"], row["where"], row["node"], str(row["spot"]), str(row["tilt"])])
	return "\n".join(lines) + "\n"
