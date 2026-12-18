## MOD-145：猎手在进点前追上之后的续进流水：逃掉、击退、驱逐、回走过的点、停猎手。每行与同样操作的原 resume_arrival 对照。
## 真实：猎手定义、挂起、猎手屏结算；模拟：猎手不动且放在目标点（原 134 测试同法）。
##
##     godot --headless --path . --script res://tools/mod_145_held_arrival.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_145_held_arrival.gd")
const H := preload("res://tests/run/test_hunters.gd")
const L := preload("res://tests/run/test_hunter_loss_134.gd")
const M := preload("res://core/run/mod_145/mod145_arrival.gd")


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
	var c := H._content()
	var lines: Array[String] = ["## held arrival after a hunter", "",
		"| case | to | first | while screen open | after screen | resume | entered | clock | at | hunters unmoved | same as original |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	for spec in [["flee", 1.0, &"repel", 1, false, false], ["repel (lost)", 0.0, &"repel", 0, false, false], ["expel (lost)", 0.0, &"expel", 0, false, false],
			["flee, visited node", 1.0, &"repel", 1, true, false], ["flee, hunters paused", 1.0, &"repel", 1, false, true]]:
		var p := T._pair(c, float(spec[1]), spec[2])
		var ga: Array = p[0]
		var gb: Array = p[1]
		var a: RunState = ga[0]
		var b: RunState = gb[0]
		var d := M.new(b, "S1")
		d.watch()
		var to := L._fresh_neighbor(b)
		if bool(spec[4]):
			var from := b.travel.current_id
			for g in [ga, gb]:
				((g as Array)[1] as Hunter).cooldown = 99
				var s: RunState = (g as Array)[0]
				s.step_to(to)
				s.events.pending = {}
				s.step_to(from)
				s.events.pending = {}
		T._hold(ga, to)
		T._hold(gb, to)
		var first: bool = d.look()["hold"].get("first", false)
		var open_why := String(d.look()["why"])
		if int(spec[3]) == 0:
			a.board.clear()
			b.board.clear()
		a.events.choose(int(spec[3]))
		b.events.choose(int(spec[3]))
		if bool(spec[5]):
			a.set_module_enabled(&"hunters", false)
			b.set_module_enabled(&"hunters", false)
		var after_why := String(d.look()["why"])
		var r := d.resume("t")
		if bool(r["ok"]):
			a.resume_arrival()
			var rc: Dictionary = r["receipt"]
			lines.append("| %s | %d | %s | %s | %s | ok | %s | %d→%d | %d | %s | %s |" % [spec[0], to, first, open_why, after_why if after_why != "" else "ready",
				rc["entered"], rc["before"]["clock"], rc["after"]["clock"], rc["after"]["at"], rc["same_walk"], rc["after"] == M.new(a, "S1").facts()])
		else:
			lines.append("| %s | %d | %s | %s | %s | %s | — | %d | %d | — | %s |" % [spec[0], to, first, open_why, after_why, r["why"],
				b.travel.clock.total, b.travel.current_id, d.facts() == M.new(a, "S1").facts()])
	return "\n".join(lines) + "\n"
