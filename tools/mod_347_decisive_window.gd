## MOD-347：短日志与实战多种子，逐例列原 decisive_window 与独立枚举的起止、占比、下数、并列段；再列观看记录逐段覆盖、屏上秒数与原 _shown。
##
##     godot --headless --path . --script res://tools/mod_347_decisive_window.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_347_window.gd")
const BE := preload("res://tests/battle/test_battle_experience.gd")


static func _w(w: Dictionary) -> String:
	if w.is_empty():
		return "—"
	return "%.2f～%.2f / %.2f" % [float(w["start"]), float(w["end"]), float(w["share"])]


static func _row(name: String, r: BattleResult, v: Dictionary, specs: Array = [], limit: float = 10.0) -> String:
	var l := Mod347Window.look(r, specs, limit, v, true)
	var c: Dictionary = l["compare"]
	var m: Dictionary = c["mine"]
	var pick: Dictionary = m["pick"]
	var cov: Dictionary = l["coverage"]
	var os: Variant = l["orig_shown"]
	var orig_txt := "—" if os == null else ("跳过 %s，%s 秒" % ["是" if bool(os["skipped"]) else "否", str(os["display_sec"])])
	var cov_txt := String(cov["status"])
	if cov_txt == "ok" and cov["shown_sim"] == null:
		cov_txt = "（没有时段）"
	elif cov_txt == "ok":
		cov_txt = "放过 %s，屏上 %s 秒，缺段 %d，没走到 %s" % [str(snappedf(float(cov["shown_sim"]), 0.001)), str(cov["display_sec"]), (cov["unknown"] as Array).size(), "是" if cov["not_reached"] != null else "否"]
	return "| %s | %s | %s | %s | %d | %s | %s | %s | %s |" % [name, _w(c["orig"]), _w(pick), str(pick.get("n", "—")), (m["ties"] as Array).size(),
		orig_txt, cov_txt, "；".join(l["unknowns"]) if not (l["unknowns"] as Array).is_empty() else "—", "无差" if bool(c["same"]) else "差：" + ",".join(c["diffs"])]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var lines: PackedStringArray = ["# MOD-347 集中受伤时段与回放实际观看范围", "",
		"原 = `BattleExperience.decisive_window` / `_shown`；枚举 = `Mod347Window`（逐对起止、按时刻范围收伤害；观看记录按事件流逐段）。只列可见证据，不写败因。工具：`tools/mod_347_decisive_window.gd`。", "",
		"| 例 | 原 起～止 / 占比 | 枚举 起～止 / 占比 | 下数 | 并列 | 原 屏上 | 枚举 覆盖 | 未知 | 对照 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var full := T._view([[ViewingSession.REVEAL, 10.0, 10000]])
	lines.append(_row("同刻连击", T._log([[1.0, 10.0], [5.0, 30.0], [5.0, 30.0], [5.0, 30.0]]), full))
	lines.append(_row("单击过半 + 取消", T._log([[1.0, 10.0], [4.0, 60.0], [8.0, 30.0], [6.0, 500.0, true]]), full))
	lines.append(_row("并列最短", T._log([[1.0, 30.0], [2.0, 30.0], [5.0, 30.0], [6.0, 30.0]]), full))
	lines.append(_row("无胜方", T._log([[1.0, 10.0]], -1), full))
	lines.append(_row("无伤", T._log([[1.0, 0.0], [2.0, 20.0, true]]), full))
	var base := [[4.0, 30.0], [6.0, 30.0], [1.0, 10.0], [9.0, 10.0]]
	lines.append(_row("时段内换倍速", T._log(base), T._view([[ViewingSession.SPEED, 5.0, 5000, {"speed": 2.0}], [ViewingSession.REVEAL, 10.0, 7500]])))
	lines.append(_row("拖动缺段", T._log(base), T._view([[ViewingSession.PAUSE, 3.0, 3000], [ViewingSession.SEEK, 7.0, 4000, {"to": 7.0}], [ViewingSession.PLAY, 7.0, 4500], [ViewingSession.REVEAL, 10.0, 7500]])))
	lines.append(_row("跳过（回放屏记法）", T._log(base), T._view([[ViewingSession.SKIP, 10.001, 2000], [ViewingSession.REVEAL, 10.001, 2000]])))
	lines.append(_row("没走到", T._log(base), T._view([[ViewingSession.LEAVE, 5.0, 5000]])))
	lines.append(_row("没有记录", T._log(base), {}))
	var db := BE._items()
	var me := FeelScenarios.player(["longsword", "shortsword"], 100.0, db)
	var foe := FeelScenarios.player(["knife", "salve"], 120.0, db)
	for sd in [3, 7, 11, 21, 33, 45]:
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var r := BattleSim.run(me, foe, rng, 30.0, null)
		var v := ViewingSession.new()
		v.start("real:%d" % sd, r.duration_sec(), 1.0, 0)
		v.note(ViewingSession.SPEED, r.duration_sec() * 0.5, 3000, {"speed": 2.0})
		v.note(ViewingSession.REVEAL, r.duration_sec(), 6000)
		lines.append(_row("实战 种子 %d（%.1f 秒，胜方 %d）" % [sd, r.duration_sec(), r.winner], r, v.to_dict(), [me, foe], 30.0))
	var text := "\n".join(lines) + "\n"
	print(text)
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_string(text)
	quit()
