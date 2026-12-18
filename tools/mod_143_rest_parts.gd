## MOD-143：休息点 19 号（free_mode 种子 7）各份机会的流水：没奉神、奉神两种先后、关休息、关神坛铸炉。每步与原 choose 对照。
## 奉神、神坛献祭、关神坛屏回营地为模拟（钩子 / 原 use_altar / 原 handle）。
##
##     godot --headless --path . --script res://tools/mod_143_rest_parts.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_143_rest_parts.gd")
const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_143/mod143_rest.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func _parts(f: Dictionary) -> String:
	var p: Dictionary = f["parts"]
	return "/".join(["rest" if p["rest"] else "-", "altar" if p["altar"] else "-", "forge" if p["forge"] else "-"])


static func _row(lines: Array[String], name: String, step: String, r: Dictionary, f: Dictionary, same: Variant) -> void:
	if not bool(r.get("ok", true)) or not r.has("receipt"):
		lines.append("| %s | %s | refused %s | %d | — | — | %s | %s | %s | %s |" % [name, step, r.get("why", ""), f["vit"], _parts(f), f["visited"], ",".join(f["remaining"]), same])
		return
	var rc: Dictionary = r["receipt"]
	lines.append("| %s | %s | %s | %d→%d | %d | %d | %s | %s | %s | %s |" % [name, step, rc["role"], rc["before"]["vit"], rc["after"]["vit"],
		rc["restored"], rc["rested"], _parts(rc["after"]), rc["after"]["visited"], ",".join(rc["after"]["remaining"]), same])


static func _sim(lines: Array[String], name: String, step: String, b: RunState, a: RunState) -> void:
	var f := T._facts(b)
	lines.append("| %s | %s (simulated) | — | %d | — | — | %s | %s | %s | %s |" % [name, step, f["vit"], _parts(f), f["visited"], ",".join(f["remaining"]), f == T._facts(a)])


static func table() -> String:
	var c := T06._content()
	var lines: Array[String] = ["## rest point 19, seed 7", "",
		"| case | step | role | vit | restored | rested | used (rest/altar/forge) | visited | remaining | same as original |",
		"|---|---|---|---|---|---|---|---|---|---|"]
	for vit in [2, 5]:
		var a := T._run(c, vit, false)
		var b := T._run(c, vit, false)
		var d := T._desk(b)
		var r := T._go(d, "rest", "x")
		a.events.choose(0)
		_row(lines, "no faith, vit %d" % vit, "rest", r, {}, r["receipt"]["after"] == T._facts(a))
	# 奉神：先休息，走开再回，再神坛
	var a1 := T._run(c, 2, true)
	var b1 := T._run(c, 2, true)
	var d1 := T._desk(b1)
	var r1 := T._go(d1, "rest", "y1")
	a1.events.choose(0)
	_row(lines, "faith, rest first", "rest", r1, {}, r1["receipt"]["after"] == T._facts(a1))
	b1.step_to(T.NEAR)
	a1.step_to(T.NEAR)
	b1.step_to(T.REST)
	a1.step_to(T.REST)
	var v1 := d1.view()
	var r2 := d1.go(d1.pick(v1, T._at(v1, "altar")), "y2")
	a1.events.choose(T._at(v1, "altar"))
	_row(lines, "faith, rest first", "revisit, altar", r2, {}, r2["receipt"]["after"] == T._facts(a1))
	b1.events.use_altar(b1.map.get_node(T.REST))
	a1.events.use_altar(a1.map.get_node(T.REST))
	_sim(lines, "faith, rest first", "offering", b1, a1)
	# 奉神：先神坛，再休息
	var a2 := T._run(c, 2, true)
	var b2 := T._run(c, 2, true)
	var d2 := T._desk(b2)
	var v2 := d2.view()
	var r3 := d2.go(d2.pick(v2, T._at(v2, "altar")), "z1")
	a2.events.choose(T._at(v2, "altar"))
	_row(lines, "faith, altar first", "altar", r3, {}, r3["receipt"]["after"] == T._facts(a2))
	b2.events.use_altar(b2.map.get_node(T.REST))
	a2.events.use_altar(a2.map.get_node(T.REST))
	b2.events.handle(b2.map.get_node(T.REST))
	a2.events.handle(a2.map.get_node(T.REST))
	_sim(lines, "faith, altar first", "offering, back to camp", b2, a2)
	var r4 := T._go(d2, "rest", "z2")
	a2.events.choose(0)
	_row(lines, "faith, altar first", "rest", r4, {}, r4["receipt"]["after"] == T._facts(a2))
	# 开关
	var b3 := T._run(c, 2, true)
	var d3 := T._desk(b3, {"rest.restore": false})
	_row(lines, "rest off", "rest", T._go(d3, "rest", "w1"), T._facts(b3), "—")
	var r5 := T._go(d3, "leave", "w2")
	_row(lines, "rest off", "leave", r5, {}, "—")
	var b4 := T._run(c, 2, true)
	var d4 := T._desk(b4, {"rest.altar": false, "rest.forge": false})
	_row(lines, "altar+forge off", "forge", T._go(d4, "forge", "u1"), T._facts(b4), "—")
	var r6 := T._go(d4, "rest", "u2")
	_row(lines, "altar+forge off", "rest", r6, {}, "—")
	lines.append("")
	lines.append("altar+forge off: player walks away after rest: %s" % b4.step_to(T.NEAR))
	return "\n".join(lines) + "\n"
