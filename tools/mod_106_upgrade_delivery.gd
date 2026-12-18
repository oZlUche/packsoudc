## MOD-106：每个阶段 × 待领接口开关，来源一笔机会的移交结果（L2-14 原账本）。
##
##     godot --headless --path . --script res://tools/mod_106_upgrade_delivery.gd -- --out [out.md]
extends CliTool

const P := preload("res://core/run/faith/p07_action_ledger_practice.gd")
const I := preload("res://core/run/mod_89/mod89_inbox.gd")
const T89 := preload("res://tests/run/test_mod_89_upgrade_inbox.gd")
const D := preload("res://core/run/mod_106/mod106_delivery.gd")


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
	var st := T89._stages()
	var lines: Array[String] = ["| phase | upgrade.inbox | ok | why | via | new draws | inbox waiting | source state |", "|---|---|---|---|---|---|---|---|"]
	var p := P.open()
	for ph in I.PHASES:
		for cfg in [Mod89Config.from({}), Mod89Config.from({"upgrade.inbox": false}), Mod89Config.from({"upgrade.inbox": "no"})]:
			var s: Dictionary = st[ph]
			var src: Dictionary = D.offer(D.fresh(), T89._ev("A", ph))["src"]
			var d := D.deliver(s, T89.all31(), src, I.fresh(), cfg, ph, p.ctx())
			var row := D.find(d["src"], I.id_of(T89._ev("A", "")))
			lines.append("| %s | %s | %s | %s | %s | %d | %d | %s |" % [ph, cfg.raw.get(Mod89Config.KEY, "(unset)"), d["ok"], d["why"] if d["why"] != "" else "-",
				row["via"] if row["via"] != "" else "-", int(d["state"]["ups_opened"]) - int(s["ups_opened"]), I.waiting(d["inbox"]), row["state"]])
	return "\n".join(lines) + "\n"
