## MOD-335：真实对战（毒刀长剑短剑对小刀药膏，耐力见底）逐条打出时间轮弹出表，并和 BattleSim 原样跑比事件与胜方。
## 用法：godot --headless --path . --script res://tools/mod_335_schedule_table.gd -- [种子=117] [行数上限=60]
extends SceneTree

const M := preload("res://core/battle/mod_335/mod335_schedule_trace.gd")
const TR := preload("res://tests/battle/test_battle_trace.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_ := int(args[0]) if args.size() > 0 else 117
	var cap := int(args[1]) if args.size() > 1 else 60
	var db := TR._items()
	var pair := TR._pair(db)
	var out := M.run(pair[0], pair[1], _rng(seed_), 60.0)
	var rows: Array[Dictionary] = out["rows"]
	var cmp := M.compare(out["result"], BattleSim.run(pair[0], pair[1], _rng(seed_), 60.0))
	print("seed %d · rows %d · counts %s · same %s · winner %s · events %s" % [seed_, rows.size(), M.counts(rows), cmp["same"], cmp["winner"], cmp["events"]])
	print("| now | t | order | side | uid | buff | kind | reason | next | item_fired |")
	print("|---|---|---|---|---|---|---|---|---|---|")
	for i in mini(cap, rows.size()):
		var r := rows[i]
		print("| %.2f | %.2f | %d | %d | %d | %s | %s | %s | %s | %s |" % [StatMath.to_float(int(r["now"])), StatMath.to_float(int(r["t"])),
			r["order"], r["side"], r["uid"], r["buff"], r["kind"], r["reason"],
			"-" if int(r["next"]) < 0 else "%.2f" % StatMath.to_float(int(r["next"])), r["item_fired"]])
	quit()


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r
