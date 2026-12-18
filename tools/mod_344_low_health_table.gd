## MOD-344：真实对战（毒刀长剑短剑对小刀药膏）按种子打出双方低血分段、首个时刻，并和 BattleMetrics 对账。
## 用法：godot --headless --path . --script res://tools/mod_344_low_health_table.gd -- [种子…]（默认 117 344 4242）
extends SceneTree

const M := preload("res://core/run/calibration/mod_344/mod344_low_health.gd")
const TR := preload("res://tests/battle/test_battle_trace.gd")


func _initialize() -> void:
	var seeds := OS.get_cmdline_user_args()
	if seeds.is_empty():
		seeds = PackedStringArray(["117", "344", "4242"])
	var db := TR._items()
	print("| seed | side | segments | low_time | first_low | min_hp | first_damage | first_skip | first_short | hp_end | same |")
	print("|---|---|---|---|---|---|---|---|---|---|---|")
	for s in seeds:
		var pair := TR._pair(db)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(s)
		var res := BattleSim.run(pair[0], pair[1], rng, 60.0)
		var mine := M.rebuild(res)
		var cmp := M.compare(mine, BattleMetrics.of(res, 60.0))
		for side in 2:
			var me := mine[side]
			var segs := (me["segments"] as Array).map(func(g: Dictionary) -> String: return "%.2f-%.2f%s" % [g["from"], g["to"], "*" if g["open"] else ""])
			print("| %s | %d | %s | %s | %s | %s | %s | %s | %s %s | %s | %s |" % [s, side, " ".join(segs), _v(me["low_time"]), _v(me["first_low"]),
				_v(me["min_hp"]), _v(me["first_damage"]), _v(me["first_skip"]), _v(me["first_short"]), me["first_short_key"], _v(me["hp_end"]),
				"yes" if cmp["same"] else ",".join(cmp["diffs"])])
	quit()


func _v(x: Variant) -> String:
	return String(x) if x is String else "%.3f" % float(x)
