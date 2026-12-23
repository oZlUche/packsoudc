## MOD-04：导出 16 项模块开关的有效清单（Markdown 表）。可传一份 module_switches 的 JSON 当配置；会开一局（种子 1 起）读运行值。
## godot --headless --path . --script res://tools/mod_04_manifest.gd -- ['{"hunters": false, "belt": "off"}']
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/modules/module_manifest.gd")
const PREFIX := "mod_04_manifest_tool"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var raw: Variant = JSON.parse_string(args[0]) if args.size() > 0 else {}
	var c := TestSupport.load_content("free_mode", ["loadouts", "events", "characters", "hunter_defs", "buffs", "faiths"])
	var f := Support.flow(c, PREFIX)
	f.settings = GameSettings.from_dict({"version": GameSettings.SAVE_VERSION, "module_switches": raw if raw is Dictionary else {}})
	print("## 配置（v%d）\n" % M.VERSION)
	print(M.table(M.rows(f.settings)))
	var used := -1
	for seed_ in range(1, 60):
		if f.begin(c.chapter, null, seed_, [] as Array[int], null, []) != null:
			used = seed_
			break
	print("\n## 开局后（种子 %d）\n" % used)
	print(M.table(M.rows(f.settings, f.run)))
	Support.cleanup(PREFIX)
	quit(0)
