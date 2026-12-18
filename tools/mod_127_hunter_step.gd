## MOD-127：猎手回合流水表（进阶十 + 真实猎手定义，free_mode 种子 7）：每一步的移动序号、出现、移动、随机数、感知、开打；
## 再列每步都补发一次重复通知时的对照（外壳只记重复、原系统多走一回合）。
##
##     godot --headless --path . --script res://tools/mod_127_hunter_step.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_127_hunter_step.gd")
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
	var g := T._gate(rs)
	var ctl := T._start(c)
	var lines: Array[String] = ["## hunter turns with the shell (each step notified twice) vs original (also notified twice)", "",
		"| # | action | seq | player | hunter (shell) | dist | senses | born | moved | rng +n | dups | hunter (original) | original rng |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for i in 12:
		var act := "wait 1" if i % 4 == 3 else "step"
		if act == "step":
			T._step(rs)
			T._step(ctl)
		else:
			T.wait(rs, 1)
			T.wait(ctl, 1)
		rs.hunters.on_player_step()
		ctl.hunters.on_player_step()
		var r := g.receipt(g.seq())
		var s := g.sense()
		var h: Dictionary = s["hunters"][0] if not s["hunters"].is_empty() else {"node": -1, "dist": -1, "senses": false}
		var ch: Hunter = ctl.hunters.hunters[0] if not ctl.hunters.hunters.is_empty() else null
		lines.append("| %d | %s | `%s` | %d | %d | %s | %s | %d | %s | %d | %d | %d | %d |" % [i + 1, act, g.seq().replace("|", "/"), rs.travel.current_id, h["node"], str(h["dist"]), str(h["senses"]),
			int(r.get("born", 0)), str(r.get("moved", {}).values()), int(r.get("rng", 0)), int(g.book["dups"]), ch.node_id if ch != null else -1, ctl.rng.index_of(HunterSystem.STREAM)])
	lines.append("")
	lines.append("shell rng index %d, original rng index %d; encounters on record %d" % [rs.rng.index_of(HunterSystem.STREAM), ctl.rng.index_of(HunterSystem.STREAM), g.book["encounters"].size()])
	return "\n".join(lines) + "\n"
