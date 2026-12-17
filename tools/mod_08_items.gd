## MOD-08：物品构筑键表、唯一写点、编译层与几组关开对照（只读）。
##
##     godot --headless --path . --script res://tools/mod_08_items.gd -- --table [out.md]
extends CliTool

const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const R := preload("res://core/inventory/mod_08/mod08_item_rules.gd")

## 每个键的唯一写点（交 MOD-10）
const WRITE := {
	"items.extra_bags": "RunState search_opened: SearchSession.extra_ids = ItemAffixes.search_bags()",
	"items.affix_new": "RunState._stamp_new -> ItemAffixes.stamp",
	"items.affix_effects": "BattleCompiler 3b: BuildLayers.apply_affixes",
	"items.solo_bags": "BattleCompiler 3b: BuildLayers.apply_solo_bags (+ tooltip / layout trial)",
	"items.affix_lock": "AffixRefresh.submit (P05 360af4397): data[LOCK_KEY] = slot on first paid refresh (MOD-11 / MOD-13)",
	"items.sets": "RunState.compile_player: tracker.combat_mods / combat_rules",
	"items.growth": "GrowthModule._on_advanced / _sync (on_leave reset)",
	"items.honor": "HonorModule._on_battle_finished",
	"items.growth_effects": "BattleCompiler 4b' + GridInventory.growth_locks",
	"items.wear": "WearModule._on_battle_finished (spend_charge, shatter)",
}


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
	var lines: Array[String] = ["## keys / write points (for MOD-10)", "", "| key | write point | owner | compile layers |", "|---|---|---|---|"]
	for r in R.key_layers():
		lines.append("| %s | %s | %s | %s |" % [r["key"], WRITE.get(r["key"], ""), "; ".join(r["owner"]), ", ".join(r["layers"])])
	lines += ["", "legacy modules: " + str(K.LEGACY_MODULES) + "; build_sample=false -> " + str(K.LEGACY_BUILD_SAMPLE), ""]
	var rows := [{"uid": 1, "fuel": "steps"}, {"uid": 2, "fuel": "honor", "honor_pts": 3}, {"uid": 3, "wear": true, "fed": true}]
	lines += ["## cases (uid 1 steps growth, 2 honor plate, 3 fed crystal)", "",
		"| case | extra bags | resume rng | stamp | layers off | steps grow | honor | wear | first paid lock |", "|---|---|---|---|---|---|---|---|---|"]
	var cases := [["default", {}]]
	for k in K.keys():
		cases.append([k + " off", {k: false}])
	for c in cases:
		var s: Dictionary = K.snapshot(c[1])
		var d: Dictionary = R.search_drop(s, {"build_sample": true, "kind_search": true})
		var v: Dictionary = R.compile_view(s)
		var off: Array = v.keys().filter(func(x): return not v[x])
		var b: Dictionary = R.on_battle(s, {"event": "e", "won": true}, rows)
		lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [c[0], d["extra_ids"], d["resume_rng"],
			R.may_stamp(s, {"build_sample": true})["ok"], ",".join(off), R.on_steps(s, 1, rows)["grow"], b["honor"], b["wear"],
			R.quote(s, {"slot": 0, "lock_slot": -1, "fee": 10})["ok"]])
	return "\n".join(lines) + "\n"
