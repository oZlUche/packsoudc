## MOD-628 表：真实入口（game.tscn 自由模式种子 9，无牌 / NEAR 70 / 140）与【构造】修饰组合，逐段列生命上限链。
## 用法：godot --headless --path . --script res://tools/mod_628_max_hp_table.gd -- <out.md>
extends SceneTree

const M := preload("res://core/run/mod_628/mod628_max_hp_once.gd")
const T := preload("res://tests/battle/test_mod_628_max_hp_once.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := args[0] if not args.is_empty() else "user://mod_628_table.md"
	var lines: Array[String] = ["# MOD-628 生命上限链", ""]
	lines.append("## 真实入口（fight_content；牌与 NEAR 值为【直接置位】）")
	lines.append("")
	lines.append("| NEAR | 路径 | 链 | 首次偏差 | 多计 | 胜负 / 时长 / 终局生命 |")
	lines.append("|---|---|---|---|---|---|")
	var base_hp := -1
	for near in [-1.0, 70.0, 140.0]:
		var opened := T.open_game(root, near)
		var run: RunState = opened[2]
		var node := T.battle_node(run) if run != null else null
		if node == null:
			lines.append("| %s | 开局失败 |  |  |  |  |" % near)
			T.close_game(opened[0])
			continue
		var got := T.real_fight(run, node)
		var spec: CombatantSpec = got["spec"]
		if base_hp < 0:
			base_hp = StatMath.to_int(spec.max_hp)
		var mods := [StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.ADD, near)] if near > 0.0 else []
		var want := M.independent(float(base_hp), mods, 0.0)
		var rules := run.events.rules
		var p := M.pair(spec, got["enemy"], int(got["seed"]), want, rules.battle_time_limit if rules != null else BattleSim.DEFAULT_TIME_LIMIT, rules.overtime if rules != null else null)
		var res: BattleResult = got.get("result")
		var real_init: Array = (res.initial["sides"][0]["resources"] as Dictionary).get(BattleStats.RES_HP, [0, 0]) if res != null else [0, 0]
		lines.append("| %s | 真实入口 | initial %d/%d | | | 胜方 %d / %.2f s |" % ["无牌" if near < 0 else str(int(near)), int(real_init[0]), int(real_init[1]), res.winner if res != null else -9, StatMath.to_float(res.duration) if res != null else 0.0])
		for k in ["host", "once"]:
			var row: Dictionary = p[k]
			lines.append("| | %s | %s | %s | %s | 胜方 %d / %.2f s / %s |" % ["原路径（副本复现）" if k == "host" else "单次副本", M.row_text(row),
				p[k + "_split"] if p[k + "_split"] != "" else "无", str(p["extra"]) if k == "host" else "0", int(row["winner"]), StatMath.to_float(int(row["duration"])), str(row["final"])])
		T.close_game(opened[0])
	lines.append("")
	lines.append("## 【构造】同棋盘、同敌人、同随机流（基线 160）")
	lines.append("")
	lines.append("| 例 | 单次期望 | 路径 | 链 | 首次偏差 | 胜负 / 时长 / 终局生命 |")
	lines.append("|---|---|---|---|---|---|")
	var c := TestSupport.content()
	var run2 := T.make_run(c, -1.0)
	var node2 := T.battle_node(run2)
	var foe := EnemyKit.spec_of(node2.content, run2.events.enemies, run2.events.pool, run2.events.items)
	var rs := hash("%d:battle" % node2.content_seed)
	for cs in T.cases():
		var spec2 := T.build(run2, cs["mods"])
		var want2 := M.independent(160.0, cs["mods"], StatMath.to_float(M.baseline_part(spec2)["items"]))
		var p2 := M.pair(spec2, foe, rs, want2)
		for k in ["host", "once"]:
			var row2: Dictionary = p2[k]
			lines.append("| %s | %s | %s | %s | %s | 胜方 %d / %.2f s / %s |" % [cs["id"] if k == "host" else "", M._n(want2) if k == "host" else "", "原路径" if k == "host" else "单次副本",
				M.row_text(row2), p2[k + "_split"] if p2[k + "_split"] != "" else "无", int(row2["winner"]), StatMath.to_float(int(row2["duration"])), str(row2["final"])])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("mod_628: wrote ", out)
	quit(0)

