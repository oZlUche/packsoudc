## MOD-352：真实战斗（毒刀长剑短剑对小刀药膏）按种子打出双方每种状态的分类、在场秒、面积，以及两个均值与 AssumptionStats 的对账。
## 用法：godot --headless --path . --script res://tools/mod_352_uptime_table.gd -- [种子…]（默认 117 352 4242）
extends SceneTree

const M := preload("res://core/run/calibration/mod_352/mod352_status_uptime.gd")
const TR := preload("res://tests/battle/test_battle_trace.gd")


func _initialize() -> void:
	var seeds := OS.get_cmdline_user_args()
	if seeds.is_empty():
		seeds = PackedStringArray(["117", "352", "4242"])
	var db := TR._items()
	for s in seeds:
		var pair := TR._pair(db)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(s)
		var res := BattleSim.run(pair[0], pair[1], rng, 60.0)
		var cmp := M.compare(res)
		var mine: Dictionary = cmp["mine"]
		print("## seed %s · %.2f s · assumed_stacks %s · persist_share %s · same %s %s" % [s, res.duration_sec(), mine["assumed_stacks"], mine["persist_share"],
			cmp["same"], ",".join(cmp["diffs"])])
		print("| side | buff | by | stackable | segments | present | area | peak |")
		print("|---|---|---|---|---|---|---|---|")
		for side in 2:
			var all := M.spans(res, side)
			for k in all:
				var r: Dictionary = all[k]
				print("| %d | %s | %s | %s | %d | %.2f | %.2f | %d |" % [side, k, r["by"], r["stackable"], (r["segments"] as Array).size(), r["present"], r["area"], r["peak"]])
		print("")
	quit()
