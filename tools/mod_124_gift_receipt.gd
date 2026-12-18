## MOD-124：赠礼领取场景表（真实阵营与仓库）：每份的序次、种子、金钱、入库与待入库去向，及各拒绝原因。
##
##     godot --headless --path . --script res://tools/mod_124_gift_receipt.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_124_gift_receipt.gd")
const M := preload("res://core/run/mod_124/mod124_gift.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func _row(label: String, r: Dictionary) -> String:
	var rc: Dictionary = r.get("receipt", {})
	return "| %s | %s | %s | %s | %s | %s | `%s` | %d | %s |" % [label, r["ok"], r["why"] if r["why"] != "" else "-", str(rc.get("n", "-")), str(rc.get("seed", "-")),
		str(rc.get("funds", "-")), JSON.stringify(rc.get("got", {})), (rc.get("stored", {}) as Dictionary).size(), JSON.stringify(rc.get("pending", []))]


static func table() -> String:
	var c := TestSupport.load_content("free_mode")
	ItemInstance.reset_uid_counter()
	var f := T._flow(c, "tool")
	f.meta.commissions.rep[String(T.FIXED)] = 25
	f.meta.commissions.rep["legion"] = 50
	var desk := T._desk(f)
	var lines: Array[String] = ["## claims (fixed: every 10, 30 coins + 2 iron_ore; legion: every 25, tag gift)", "",
		"| case | ok | why | n | seed | funds | got | stored | pending |", "|---|---|---|---|---|---|---|---|---|"]
	var q := desk.quote(T.FIXED)
	lines.append(_row("fixed #1", desk.claim(q, "a1")))
	lines.append(_row("same req again", desk.claim(q, "a1")))
	lines.append(_row("fixed #2", desk.claim(desk.quote(T.FIXED), "a2")))
	lines.append(_row("fixed #3 (none due)", desk.claim(desk.quote(T.FIXED), "a3")))
	var ql := desk.quote(&"legion")
	desk.writer = func() -> Variant: return false
	lines.append(_row("legion #1 write failed", desk.claim(ql, "b1")))
	desk.writer = func() -> Variant: return null
	lines.append(_row("legion #1 write unknown", desk.claim(ql, "b1")))
	lines.append(_row("legion while pending", desk.claim(desk.quote(&"legion"), "b2")))
	var disk := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
	var rec := desk.recover(&"legion", disk)
	lines.append("| recover (read back claimed) | - | %s | %s | %s | - | - | - | - |" % [rec["state"], str(rec["receipt"].get("n", "-")), str(rec["receipt"].get("seed", "-"))])
	desk.writer = Callable()
	lines.append(_row("legion #1 replay", desk.claim(ql, "b1")))
	lines.append(_row("pantheon", desk.claim(desk.quote(&"pantheon"), "c1")))
	T._clean("tool")
	return "\n".join(lines) + "\n"
