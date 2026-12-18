## MOD-134：地图增益流水表（free_mode，「虚弱」5 步 + 一条整局增益）：按来源授予、重放、走表、暂停、恢复、到期，与原模块逐行对照。
##
##     godot --headless --path . --script res://tools/mod_134_map_buff.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_134_map_buff.gd")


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
	var ctl := T._start(c)
	var k := T._k(s)
	var forever := T._forever(c)
	var lines: Array[String] = ["## map buffs by source (shell) vs original module", "",
		"| # | action | result | weakened left | %s left | state | effective | expired | original weakened left |" % forever, "|---|---|---|---|---|---|---|---|---|"]
	var plan := [
		["grant A weakened", func() -> String: return _r(k.grant("evt:a#1", T.WEAK)), func(): BuffModule.of(ctl).grant(T.WEAK)],
		["grant F permanent", func() -> String: return _r(k.grant("evt:f#1", forever)), func(): BuffModule.of(ctl).grant(forever)],
		["wait", func() -> String: T.wait(s); return "tick", func(): T.wait(ctl)],
		["grant B weakened", func() -> String: return _r(k.grant("evt:b#1", T.WEAK)), func(): BuffModule.of(ctl).grant(T.WEAK)],
		["replay A", func() -> String: return _r(k.grant("evt:a#1", T.WEAK)), func(): BuffModule.of(ctl).grant(T.WEAK)],
		["wait", func() -> String: T.wait(s); return "tick", func(): T.wait(ctl)],
		["pause", func() -> String: return str(s.set_module_enabled(BuffModule.ID, false)), func(): ctl.set_module_enabled(BuffModule.ID, false)],
		["wait x2", func() -> String: T.wait(s); T.wait(s); return "no tick", func(): T.wait(ctl); T.wait(ctl)],
		["grant C while paused", func() -> String: return _r(k.grant("evt:c#1", T.WEAK)), func(): pass],
		["resume", func() -> String: return str(s.set_module_enabled(BuffModule.ID, true)), func(): ctl.set_module_enabled(BuffModule.ID, true)],
		["wait x4", func() -> String:
			for i in 4:
				T.wait(s)
			return "tick x4", func():
			for i in 4:
				T.wait(ctl)],
		["wait", func() -> String: T.wait(s); return "tick", func(): T.wait(ctl)],
	]
	var i := 0
	for p in plan:
		i += 1
		var res: String = (p[1] as Callable).call()
		(p[2] as Callable).call()
		var rd := k.read()
		lines.append("| %d | %s | %s | %d | %d | %s | %s | %s | %d |" % [i, p[0], res, T._left(s, T.WEAK), T._left(s, forever), rd["state"], ", ".join(rd["effective"]),
			", ".join(rd["expired"].map(func(e: Dictionary) -> String: return e["id"])), T._left(ctl, T.WEAK)])
	lines.append("")
	lines.append("change events on record %d (rows %d)" % [k.changes, k.book["rows"].size()])
	return "\n".join(lines) + "\n"


static func _r(rec: Dictionary) -> String:
	if bool(rec.get("replay", false)):
		return "replay"
	return String(rec.get("kind", rec.get("why", ""))) if bool(rec.get("ok", false)) else "refused " + String(rec.get("why", ""))
