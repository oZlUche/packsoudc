## MOD-291：真实一局（free_mode 种子 4、奉蛮神）逐笔记行为经验：各 deed 原值、合计、系数、实际进账、跨级、两份历史各几行、changed 几次，与原 credit 对账。
##
##     godot --headless --path . --script res://tools/mod_291_deed_credit.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_291_credit.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var run := T._start("291tool")
	var lv := LevelModule.of(run)
	var lines: PackedStringArray = ["# MOD-291 行为经验与实际升级进账", "",
		"free_mode 种子 4，奉蛮神（两条战斗 deed 各 +2）。工具：`tools/mod_291_deed_credit.gd`。", "",
		"| 次 | 情形 | 神 | 事 | 各 deed 原值 | 合计 | 系数 | 实际经验 | 等级 前→后 | 信仰历史 | 经验历史 | changed | 对账 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var hard: DifficultyDef = null
	for d in GameFlow.load_difficulties():
		if d.id == &"ascension_12":
			hard = d
	var key0 := String(run.faith_defs[&"brute"].deeds[0].key)
	var steps := [
		["两条都中", func(): pass, &"battle", T._both(run), &"?"],
		["只中一条", func(): pass, &"battle", {"mechanic": {key0: 1}}, &"?"],
		["无收益", func(): pass, &"event_choice", {"tags": []}, &"?"],
		["进阶 12", func(): run.difficulty = hard, &"battle", T._both(run), &"?"],
		["跨级", func(): lv.xp = float(lv.rules().total_for(lv.level() + 1)) - 1.0, &"battle", T._both(run), &"?"],
		["成长暂停", func(): lv.paused = true, &"battle", T._both(run), &"?"],
		["改奉教会", func(): lv.paused = false; run.choose_starting_faith(&"church"), &"event_choice", {"tags": []}, &"?"],
		["开战快照蛮神", func(): pass, &"battle", T._both(run), &"brute"],
	]
	var n := 0
	for s in steps:
		n += 1
		(s[1] as Callable).call()
		var r := Mod291Credit.credit(run, s[2], s[3], s[4])
		var ex: Dictionary = r["explain"]
		var raws: PackedStringArray = []
		for d in ex.get("deeds", []):
			raws.append(str(d["raw"]))
		lines.append("| %d | %s | %s | %s | %s | %d | %s | %.2f | %s | +%d | +%d | %d | %s |" % [n, s[0], String(ex.get("faith", "")), String(s[2]), ",".join(raws), int(r["ret"]),
			"%.2f" % float(ex["mult"]) if ex.has("mult") else "—", float(r["xp_delta"]),
			"%d→%d" % [int(ex["level_before"]), int(ex["level_after"])] if ex.has("level_before") else "—",
			int(r["faith_rows"]), int(r["level_rows"]), int(r["changed"]), "无差" if bool(r["ok"]) else str(r["diff"])])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
