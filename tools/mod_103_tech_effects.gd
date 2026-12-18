## MOD-103：科技效果开关矩阵（独立副本推导 vs 原等级），另给旧宿主临时零级的对照。
##
##     godot --headless --path . --script res://tools/mod_103_tech_effects.gd -- --out [out.md]
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const E := preload("res://core/run/mod_103/mod103_effects.gd")
const Run := preload("res://core/run/mod_103/mod103_run.gd")
const T := preload("res://tests/run/test_mod_103_tech.gd")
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
	var lines: Array[String] = ["## levels", "", "`%s`" % JSON.stringify(T.LEVELS), "",
		"## matrix", "", "| case | levels kept | buffs | safe | board | pages | market | staffcraft recipe lv | stamp |",
		"|---|---|---|---|---|---|---|---|---|"]
	for row in T._cases():
		var keep: Dictionary = f.meta.tech_levels.duplicate()
		var desk := Run.open(f, row[1])
		desk.refresh()
		var v := E.view(f.meta)
		lines.append("| %s | %s | %d | %s | %s | %d | %d | %d | `%s` |" % [row[0], f.meta.tech_levels == keep, (v["tech_buffs"] as Array).size(),
			v["safe_bonus"], v["board_bonus"], v["warehouse_pages"], f.meta.facility_level(Market.ID), desk.recipe_level(&"staffcraft"),
			String(desk.last["stamp"]).md5_text().substr(0, 8)])
	Run.open(f, {}).refresh()
	var probe := T.Probe.new()
	probe.real = f.meta
	probe.watch = &"safe_box"
	var def := TechDef.new()
	def.id = &"probe"
	def.effect = probe
	f.tech_defs.append(def)
	Run.open(f, {K.TECH_EFFECTS: false}).refresh()
	var new_seen := str(probe.seen)
	probe.seen.clear()
	H.new(f, K.snapshot({K.TECH_EFFECTS: false})).derive_effects()
	lines += ["", "## read during derive (effects off, safe_box real level 2)", "", "| host | level seen |", "|---|---|",
		"| Mod103 copy | %s |" % new_seen, "| Mod05CampHost.derive_effects (old) | %s |" % str(probe.seen)]
	f.tech_defs.pop_back()
	Support.cleanup(T.PREFIX + "tool")
	return "\n".join(lines) + "\n"
