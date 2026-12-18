## MOD-111：四类配方 × 开关组合的资格表（真实配方与科技；staffcraft 2、smithy 1，mithril_smelting 未学）。
##
##     godot --headless --path . --script res://tools/mod_111_recipe_access.gd -- --out [out.md]
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const A := preload("res://core/run/mod_111/mod111_access.gd")
const T := preload("res://tests/run/test_mod_111_recipe_access.gd")
const Support := preload("res://tests/run/flow_support.gd")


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
	var c := TestSupport.load_content("free_mode")
	var f := T._flow(c, "tool")
	var ids := [T.BASIC, T.LEARNED, T.HIGH, T.UNLEARNED]
	var lines: Array[String] = ["| case | " + " | ".join(ids.map(func(i: StringName) -> String: return String(i))) + " |", "|---|---|---|---|---|"]
	var cases := [["all on", {}], ["research off", {K.TECH_RESEARCH: false}], ["staffcraft effect off", {K.TECH_EFFECTS_OFF: ["staffcraft"]}],
		["smithy effect off", {K.TECH_EFFECTS_OFF: ["smithy"]}], ["all effects off", {K.TECH_EFFECTS: false}], ["forge off", {K.SMITHY: false}]]
	for row in cases:
		var snap := K.snapshot(row[1])
		var cells: Array = []
		for id in ids:
			var r := A.check(f, snap, id)
			cells.append("%s (real %d / effect %d, smithy %d/%d)" % [r["state"], r["real"], r["effect"], r["smithy"], r["smithy_need"]])
		lines.append("| %s | %s |" % [row[0], " | ".join(cells)])
	Support.cleanup(T.PREFIX + "tool")
	return "\n".join(lines) + "\n"
