## MOD-514 表：各样例 v1 副本 / v2 对照升级后加载的结果，逐项比。
## 用法：godot --headless --path . --script res://tools/mod_514_move_table.gd -- <out.md>
extends SceneTree

const M := preload("res://core/run/mod_514/mod514_legacy_move.gd")
const T := preload("res://tests/run/test_mod_514_legacy_move.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if not args.is_empty() else "user://mod_514_table.md"
	var x := T.ctx()
	var cur := T.base(x)
	var other := T.base(x, false)
	var samples := []
	samples.append(["全量", M.to_v1(cur), true])
	var a := M.to_v1(cur)
	a.erase("safe")
	samples.append(["只给锁定", a, true])
	var b := M.to_v1(cur)
	b.erase("safe_locked")
	samples.append(["只给库存", b, true])
	var e := M.to_v1(cur, [])
	e["modules"] = {}
	samples.append(["空模块", e, true])
	var u := M.to_v1(cur)
	u["x_unknown"] = {"deep": [1]}
	samples.append(["未知字段", u, true])
	var co := M.to_v1(cur)
	co["modules"]["safe"] = (other["modules"]["safe"] as Dictionary).duplicate(true)
	co["modules"]["countdown"] = {"carry_value": 999}
	samples.append(["【冲突】新旧键并存", co, false])
	var lines: Array[String] = ["# MOD-514 旧键迁入模块对照", "", "底档：自由模式种子 5 真实开局；箱内物、暂存、携入、地图增益为【构造】。v2 对照为手工造（不走迁移代码）。", "",
		"| 样例 | v1 旧键 | 升完旧键 | 保险箱 | 封存 | 各点暂存 | 携入 | 地图增益 | 迁移 vs 对照 | 再升一次 | 另存读回 |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	for s in samples:
		var v1: Dictionary = s[1]
		var r := T.load_of(x, v1)
		var c := T.load_of(x, M.to_v2(v1))
		var l: Dictionary = r["look"]
		var again := JSON.stringify(RunMigrations.upgrade(r["up"])) == JSON.stringify(r["up"])
		var back := "—"
		if r["run"] != null:
			back = "一致" if M.diff(T.load_of(x, (r["run"] as RunState).to_dict())["look"], l).is_empty() else "不同"
		lines.append("| %s | %s | %s | %s | %s | %s | %d | %s | %s | %s | %s |" % [s[0], ", ".join(M.old_left(v1)), ", ".join(M.old_left(r["up"])) if not M.old_left(r["up"]).is_empty() else "无",
			str(l.get("safe")), str(l.get("sealed")), str(l.get("nodes")), int(l.get("carry", -1)), str(l.get("map")),
			"一致" if M.diff(l, c["look"]).is_empty() else "不同：" + str(M.diff(l, c["look"])), "不变" if again else "变了", back])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("mod_514: wrote ", out)
	quit(0)
