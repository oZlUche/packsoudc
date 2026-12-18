## MOD-116：委托交货场景表（真实委托与仓库）：每一步的预览、交出件、跳过原因、阶段前后、奖励与拒绝原因。
##
##     godot --headless --path . --script res://tools/mod_116_commission_report.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_116_commission_report.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const M := preload("res://core/run/mod_116/mod116_report.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func _row(lines: Array[String], f: GameFlow, label: String, r: Dictionary) -> void:
	var rc: Dictionary = r.get("receipt", {})
	lines.append("| %s | %s | %s | `%s` | `%s` | %s | `%s` | %d |" % [label, r["ok"], r["why"] if r["why"] != "" else "-", JSON.stringify(rc.get("take", [])),
		JSON.stringify(rc.get("skip", {})), JSON.stringify(T._e(f, T.HAND)), JSON.stringify(rc.get("got", {})), f.meta.funds])


static func table() -> String:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := T._flow(c, "tool")
	var u := T._metal(f, 5)
	var desk := M.new(f, K.snapshot({}), "S1")
	var lines: Array[String] = ["## hand-in `%s` (uids %s)" % [T.HAND, JSON.stringify(u)], "",
		"| case | ok | why | take | skip | entry after | got | funds |", "|---|---|---|---|---|---|---|---|"]
	var dup := desk.quote(T.HAND, [u[0], u[0]])
	lines.append("| duplicate uid (quote) | - | %s | - | - | %s | - | %d |" % [dup["why"], JSON.stringify(T._e(f, T.HAND)), f.meta.funds])
	_row(lines, f, "step 1: one piece", desk.confirm(desk.quote(T.HAND, [u[0]]), "q1"))
	_row(lines, f, "same req again", desk.confirm(desk.quote(T.HAND, [u[1]]), "q1"))
	var off := M.new(f, K.snapshot({K.COMMISSIONS: false}), "S1", desk.book)
	_row(lines, f, "commissions off", off.confirm(desk.quote(T.HAND, [u[1]]), "q2"))
	var w := M.new(f, K.snapshot({}), "S1", desk.book)
	w.writer = func() -> bool: return false
	_row(lines, f, "write failed", w.confirm(w.quote(T.HAND, [u[1], u[2]]), "q3"))
	desk.book = w.book
	_row(lines, f, "last step: closes", desk.confirm(desk.quote(T.HAND, [u[1], u[2], u[3], u[4]]), "q4"))
	var after := desk.quote(T.HAND, [u[4]])
	lines.append("| after close (quote) | - | %s | - | - | %s | - | %d |" % [after["why"], JSON.stringify(T._e(f, T.HAND)), f.meta.funds])
	var cq := desk.quote(T.CAMP)
	lines += ["", "## camp report `%s`" % T.CAMP, "", "| field | value |", "|---|---|", "| quote why | %s |" % (cq["why"] if cq["why"] != "" else "-"),
		"| goal | %s |" % cq["goal"]]
	var cr := desk.confirm(cq, "c1")
	lines += ["| ok / why | %s / %s |" % [cr["ok"], cr["why"] if cr["why"] != "" else "-"],
		"| state after | %s |" % f.meta.commissions.state_of(T.CAMP), "| grants | `%s` |" % JSON.stringify(cr["receipt"].get("grants", []))]
	T._clean("tool")
	return "\n".join(lines) + "\n"
