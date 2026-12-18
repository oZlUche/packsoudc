## MOD-11：加工开关解析表（真实规则表 + 几组开发覆盖）与交 MOD-13 的入口清单（只读）。
##
##     godot --headless --path . --script res://tools/mod_11_workshop.gd -- --table [out.md]
extends CliTool

const S := preload("res://core/meta/mod_11/mod11_workshop_switches.gd")
const R := preload("res://core/meta/mod_11/mod11_workshop_rules.gd")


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
	var lines: Array[String] = []
	var cases := [["real rules, no dev", {}], ["dev: refresh off", {S.REFRESH: false}], ["dev: first lock off", {S.FIRST_LOCK: false}],
		["dev: tier 4 off + fill on", {S.tier_key(4): false, S.FILL: true}]]
	for c in cases:
		var cfg: Dictionary = S.resolve(ItemAffixes.rules(), StandardCraft.rules(), c[1])
		lines += ["## " + c[0], "", "| key | rule | rule source | dev | final | why |", "|---|---|---|---|---|---|"]
		for k in S.keys():
			var r: Dictionary = cfg["keys"][k]
			lines.append("| %s | %s | %s | %s | %s | %s |" % [k, r["rule"], r["rule_src"], "-" if r["dev"] == null else str(r["dev"]), r["final"], r["why"]])
		lines.append("")
	lines += ["## entries (for MOD-13)", "", "| entry | key | have | missing |", "|---|---|---|---|"]
	for e in R.ENTRIES:
		lines.append("| %s | %s | %s | %s |" % [e["entry"], e["key"], e["have"], e["missing"]])
	return "\n".join(lines) + "\n"
