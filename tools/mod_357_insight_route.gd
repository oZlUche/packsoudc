## MOD-357 对照表：同种子四种策略逐局列首次决定撤离（步数、操作数、估分、档位、体力、原因）与终局，再列汇总的原口径与另列分母。
## godot --headless --path . --script res://tools/mod_357_insight_route.gd -- [--seeds=5] [--out <文件>]
extends SceneTree

const IB := preload("res://core/run/calibration/insight_bench.gd")
const R := preload("res://core/run/mod_357/mod357_route.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ""
	var n := 5
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		elif String(args[i]).begins_with("--seeds="):
			n = int(String(args[i]).substr(8))
	var seeds: Array = []
	for i in n:
		seeds.append(i + 1)
	var ctx := IB.content()
	var pairs := R.pair(ctx, seeds, {"difficulty": "normal", "techs": []})
	var gate: Array = ScoreRules.load_rules().insight_ladder
	var lines: Array[String] = ["# MOD-357 撤离策略逐局对照", "",
		"free_mode · andreus · preset_offense · normal · 无科技；种子 1～%d；见识阶梯 %s。「同」= 复走那一行与原 play 逐字相同。" % [n, str(gate)], "",
		"| 种子 | 策略 | 同 | 决定撤离：步 / 操作 / 估分 / 档 / 体力 / 原因 | 终局 | 停因 | 步数 | 操作 | 分 | 档 |",
		"|---|---|---|---|---|---|---|---|---|---|"]
	var rows: Array = []
	for p in pairs:
		var m: Dictionary = p["mine"]
		var row: Dictionary = m["row"]
		rows.append(p["orig"])
		var f: Variant = m["first_leave"]
		var fl := "—" if f == null else "%d / %d / %d / %d / %s/%s / %s" % [int(f["step"]), int(f["actions"]), int(f["est"]), int(f["tier"]), str(f["vit"]), str(f["vit_max"]), String(f["why"])]
		lines.append("| %d | %s | %s | %s | %s | %s | %d | %d | %d | %d |" % [p["seed"], p["strategy"], "是" if bool(p["same"]) else "否", fl,
			row["outcome"], m["end_by"], int(row["steps"]), int(row["actions"]), int(row["score"]), int(row["insight"])])
	var cs := R.compare_summary(rows)
	lines.append_array(["", "## 汇总", "", "原公式差异：%s" % ("无" if (cs["diffs"] as Array).is_empty() else str(cs["diffs"])), "",
		"| 组 | 局数 | 开成 / 撤离 / 卡住 | 撤离率（原，全部局） | 撤离率（开局成功） | 平均分 | 平均档 | 每百次操作见识（分母 = 操作 + 步数） |",
		"|---|---|---|---|---|---|---|---|"])
	for g in cs["mine"]:
		lines.append("| %s | %d | %d / %d / %d | %.2f | %s | %.1f | %.2f | %.3f |" % [g["key"], g["n"], g["started"], g["extracted"], g["stuck"],
			g["extract_rate"], "—" if g["extract_rate_started"] == null else "%.2f" % float(g["extract_rate_started"]), g["score"], g["insight"], g["insight_per_100_actions"]])
	var text := "\n".join(PackedStringArray(lines)) + "\n"
	print(text)
	if out != "":
		var fa := FileAccess.open(out, FileAccess.WRITE)
		if fa != null:
			fa.store_string(text)
			fa.close()
	quit(0)
