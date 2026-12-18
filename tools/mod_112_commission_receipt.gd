## MOD-112：委托领取场景表（真实委托与告示栏）：奖励明细、仓库差异、告示栏前后与各拒绝原因。
##
##     godot --headless --path . --script res://tools/mod_112_commission_receipt.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_112_commission_receipt.gd")
const T100 := preload("res://tests/run/test_mod_100_board_cycle.gd")
const M := preload("res://core/run/mod_112/mod112_claim.gd")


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
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := T._flow(c, "tool")
	var ids := T._ready_two(f)
	var lines: Array[String] = []
	if ids.size() < 2:
		T._clean("tool")
		return "no taken commissions\n"
	var desk := M.new(f, T100.off(), "S1")
	var qa := desk.quote(ids[0])
	var qb := desk.quote(ids[1])
	var r := desk.claim(qa, "q1")
	var rc: Dictionary = r["receipt"]
	lines += ["## receipt (commissions off, old done one in hand)", "", "| field | value |", "|---|---|",
		"| inst | %s |" % rc["inst"], "| got | `%s` |" % JSON.stringify(rc["got"]), "| funds | %d |" % int(rc["funds"]),
		"| items | `%s` |" % JSON.stringify(rc["items"]), "| board before | `%s` |" % JSON.stringify(rc["board_before"]),
		"| board after | `%s` |" % JSON.stringify(rc["board_after"]), "", "## requests", "", "| case | ok | why | funds after |", "|---|---|---|---|"]
	var rows := [["same req, same inst", qa, "q1", desk], ["same req, other commission", qb, "q1", desk], ["other req, same inst", qa, "q2", desk],
		["other save", qb, "q3", M.new(f, T100.off(), "S2", desk.book)]]
	for row in rows:
		var res: Dictionary = (row[3] as Mod112Claim).claim(row[1], row[2])
		lines.append("| %s | %s | %s | %d |" % [row[0], res["ok"], res["why"], f.meta.funds])
	var w := M.new(f, T100.off(), "S1", desk.book)
	w.writer = func() -> bool: return false
	var x := w.claim(qb, "q4")
	lines.append("| write failed | %s | %s | %d |" % [x["ok"], x["why"], f.meta.funds])
	var y := M.new(f, T100.off(), "S1", desk.book).claim(qb, "q4")
	lines.append("| retry after write fail | %s | %s | %d |" % [y["ok"], y["why"] if y["why"] != "" else "-", f.meta.funds])
	T._clean("tool")
	return "\n".join(lines) + "\n"
