## MOD-125：普通事件选项场景表（free_mode 种子 7，真实事件表）：每个场景的预览、凭据、结果与前后对照。
##
##     godot --headless --path . --script res://tools/mod_125_event_choice.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_125_event_choice.gd")
const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_125/mod125_choice.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func _row(label: String, desk: Mod125Choice, r: Dictionary) -> String:
	var rc: Dictionary = r.get("receipt", {})
	var f := desk._facts()
	return "| %s | %s | %s | %s | %s | %d | %d | %s |" % [label, r["ok"], r["why"] if r["why"] != "" else "-", str(rc.get("event", "-")), str(rc.get("state", "-")),
		int(f["wallet"]), int(f["clock"]), JSON.stringify(T._strip(f)["items"])]


static func table() -> String:
	var c := T06._content()
	var lines: Array[String] = ["## options (free_mode seed %d)" % T.SEED, "", "| case | ok | why | event | state | wallet | clock | items |", "|---|---|---|---|---|---|---|---|"]
	var rs := T._run(c)
	var desk := T._desk(rs)
	T._enter(rs, T.BUNDLE)
	var v := desk.look()
	lines.append("| preview %s | - | - | %s | - | %d | %d | %s |" % [JSON.stringify((v["options"] as Array).map(func(o: Dictionary) -> String: return "%d:%s" % [o["i"], "ok" if o["ok"] else "locked"])),
		v["event"], rs.wallet.balance, rs.travel.clock.total, "[]"])
	var tk := desk.pick(v, 1)
	lines.append(_row("bundle option 1", desk, desk.go(tk, "a1")))
	lines.append(_row("same req again", desk, desk.go(tk, "a1")))
	lines.append(_row("old ticket, new req", desk, desk.go(tk, "a2")))
	T._enter(rs, T.STRANGER)
	lines.append(_row("stranger give, no money", desk, desk.go(desk.pick(desk.look(), 0), "b1")))
	rs.wallet.balance = 100
	var tg := desk.pick(desk.look(), 0)
	rs.wallet.balance = 0
	lines.append(_row("stranger give, money gone after preview", desk, desk.go(tg, "b2")))
	rs.wallet.balance = 100
	lines.append(_row("stranger give, with money", desk, desk.go(desk.pick(desk.look(), 0), "b3")))
	T._enter(rs, T.FOUNDRY)
	rs.events.waited.connect(func(_n: MapNode, _k: int) -> void:
		rs.events.pending = {"node": T.FOUNDRY, "event": "event_cracked_foundry", "type": "event", "hunter": 1})
	lines.append(_row("foundry option 0, hunter catches up", desk, desk.go(desk.pick(desk.look(), 0), "c1")))
	rs.events.pending = {}
	lines.append(_row("resume after hunter", desk, desk.resume("c1")))
	lines.append(_row("resume again", desk, desk.resume("c1")))
	return "\n".join(lines) + "\n"
