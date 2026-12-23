## MOD-05：营地开关键表、动作入口表与几组关开对照（只读）。
##
##     godot --headless --path . --script res://tools/mod_05_camp.gd -- --table [out.md]
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const R := preload("res://core/meta/mod_05/mod05_camp_rules.gd")

const CASES := [
	["default", {}, {}],
	["market off", {K.MARKET: false}, {}],
	["eat off", {K.CANTEEN_EAT: false}, {}],
	["nursery off", {K.NURSERY: false}, {}],
	["commissions off", {K.COMMISSIONS: false}, {}],
	["research off", {K.TECH_RESEARCH: false}, {}],
	["legacy meal+commission off", {}, {"meal": false, "commission": false}],
	["all off", {K.MARKET: false, K.BARTER: false, K.ALCHEMY: false, K.SMITHY: false, K.FLETCHING: false,
		K.TECH_RESEARCH: false, K.TECH_EFFECTS: false, K.NURSERY: false, K.CANTEEN_COOK: false,
		K.CANTEEN_EAT: false, K.COMMISSIONS: false}, {}],
]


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
	var lines: Array[String] = ["## keys", "", "| key | default | deps | facility | owner |", "|---|---|---|---|---|"]
	for row in K.KEYS:
		lines.append("| %s | %s | %s | %s | %s |" % [row["key"], row["default"], ", ".join(row["deps"]), row["facility"], "; ".join(row["owner"])])
	lines += ["", "legacy: " + str(K.LEGACY), "", "## actions (for MOD-07)", "",
		"| action | key | phase | when off | check | submit | side writes |", "|---|---|---|---|---|---|---|"]
	for r in R.entry_points():
		lines.append("| %s | %s | %s | %s | %s | %s | %s |" % [r["action"], r["key"], r["phase"], r["off"], r["check"], r["submit"], r["side"]])
	var names := R.ACTIONS.keys()
	names.sort()
	lines += ["", "## cases (facts: facility open, taken)", ""]
	var head := "| action |"
	var bar := "|---|"
	for c in CASES:
		head += " %s |" % c[0]
		bar += "---|"
	lines += [head, bar]
	var snaps := []
	for c in CASES:
		snaps.append(K.snapshot(c[1], c[2]))
	for n in names:
		var line := "| %s |" % n
		for s in snaps:
			var a := R.allow(s, n, {"facility_open": true, "taken": true})
			line += " %s |" % ("ok" if a["ok"] else "%s:%s" % [a["effect"], a["why"]])
		lines.append(line)
	var meal := {"canteen_open": true, "tutorial": false, "has_meal": true, "cells_mode": true}
	lines += ["", "## depart meal / after run", ""]
	for i in CASES.size():
		var steps := R.after_run(snaps[i], {"formal": true, "visible": true, "nursery_open": true})
		lines.append("- %s: meal %s; after run %s" % [CASES[i][0], R.depart_meal(snaps[i], meal)["ops"],
			steps.filter(func(r): return r["run"]).map(func(r): return r["action"])])
	return "\n".join(lines) + "\n"
