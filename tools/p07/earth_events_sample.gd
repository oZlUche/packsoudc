extends SceneTree
## P07-1D 给 1B 的可重放事件样例：1A 的四种摆法（7×7 无缺格草稿，两面钢圆盾，只有甲挂大地守护）各在奉大地的一局里
## 打一场真实战斗（地图上第一处普通战斗、free_mode），收结果，写出每种摆法的编译贡献、事件与重放核对。
##     godot --headless --path . --script res://tools/p07/earth_events_sample.gd -- <out.json>
## 重放：同一份 JSON 里的 `replay` 是把同一结果再收一遍的返回（键不变、账上条数不变）。
const T := preload("res://tests/run/test_p07_earth_events.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://p07_earth_events_sample.json"
	var cases := [["pillar_pair", Vector2i(1, 1), Vector2i(3, 1)], ["moved_apart", Vector2i(1, 1), Vector2i(4, 1)],
		["ground", Vector2i(0, 1), Vector2i(3, 1)], ["dome", Vector2i(2, 2), Vector2i(4, 0)]]
	var rows: Array = []
	for c in cases:
		var s: Dictionary = T._setup(81, c[1], c[2])
		if s.is_empty():
			rows.append({"case": c[0], "error": "setup"})
			continue
		var run: RunState = s["run"]
		var events: Array = T._fight(run)
		var spec := run.events.last_battle.get("player", null) as CombatantSpec
		var again := P07EarthEvents.receive(run, 1, run.events.last_battle, true)
		rows.append({"case": c[0], "a": [c[1].x, c[1].y], "b": [c[2].x, c[2].y], "a_uid": s["a"], "b_uid": s["b"],
			"grants": spec.earth_grants if spec != null else [], "events": events, "replay": again,
			"ledger_after_replay": run.earth_events.size(), "run_id": run.run_id, "seed": run.run_seed})
		run.dispose()
	var fa := FileAccess.open(out, FileAccess.WRITE)
	fa.store_string(JSON.stringify({"card": "P07-1D", "board": [7, 7], "shield": "steel_round_shield", "cases": rows}, "  ", false) + "\n")
	fa.close()
	for r in rows:
		print("CASE ", r.get("case"), " events=", (r.get("events", []) as Array).size(), " ledger=", r.get("ledger_after_replay"))
	quit(0)
