## MOD-69 证据表：同一种子、同一路线，发现开 / 关（本层回执）逐步列出资格、上限、闸门、是否调了判定、成功次数、用时、返程盾。
## 用法：godot --headless --path . --script res://tools/mod_69_return_gate.gd [-- --out 路径]
extends SceneTree

const T := preload("res://tests/run/test_p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	var out_path := args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var s := T.seed_where({4: true, 1: true, 5: true})
	var route := [1, 4, 5, 4, 1, 0, 4, 5, 9, 8, 9]
	var lines: Array[String] = ["种子 %d，路线 %s，持 07P4" % [s, str(route)], "",
		"| 发现 | 步 | 到 | 资格 | 原规则 | 闸门 | 显示 | 调判定 | 成功 前→后 | 用时 | 返程盾 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	for on in [true, false]:
		var cfg := Mod19Config.from({}) if on else Mod19Config.without([Mod19Keys.JUDGE])
		var p := P.open(M.LOOP, [K.P4], {"seed": s})
		var n := 0
		for id in route:
			n += 1
			var r := Mod69Gate.step(p, cfg, int(id))
			lines.append("| %s | %d | %d | %s | %s | %s | %s | %s | %d→%d | %d | %d |" % ["开" if on else "关", n, int(id), String(r["eligible"]) if String(r["eligible"]) != "" else "有",
				String(r["rule"]) if String(r["rule"]) != "" else "判", String(r["gate"]), String(r["judge"]) if String(r["judge"]) != "" else "判",
				"是" if bool(r["judged"]) else "否", int(r["hits_before"]), int(r["hits_after"]), int(r["time"]), int(r["shield"])])
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		if fa != null:
			fa.store_string(text + "\n")
	quit(0)
