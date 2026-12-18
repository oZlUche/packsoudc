## MOD-170：诊断与回放、统计许可和落点的对照表（临时目录里同种子实跑；只读输出）。
##
##     godot --headless --path . --script res://tools/mod_170_battle_trace.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_170_battle_trace.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://core/run/mod_170/mod170_trace.gd")
const FS := preload("res://tests/run/flow_support.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		var f := FileAccess.open(args[at + 1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish()


static func table() -> String:
	var c := GF._content()
	var tc := TestCase.new()
	T._wipe(T.ROOT)
	var was := BattleArchive.enabled
	var lines: Array[String] = ["| 场景 | 档案 | 校准 | 回放 | 统计 | 档案文件 | 校准行 | 回放场数 | 统计场数 | 胜 | 钱 | 件数 | 原 battle_id | 候选凭据 |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for sc in [["诊断开 回放开", true, true, true, true], ["诊断开 回放关", true, true, false, true], ["诊断关 回放开", true, false, true, true],
			["诊断关 回放关", true, false, false, true], ["存档关", false, true, true, true], ["缺记录器", true, true, true, false]]:
		BattleArchive.enabled = sc[1]
		var tag := "tool%d" % lines.size()
		var r := T._fight(tc, c, tag, sc[2], sc[3], sc[4])
		if r.is_empty():
			continue
		var f: GameFlow = r["flow"]
		var p: Dictionary = r["plan"]
		var slot_dir := "%s/%d" % [f.slots.root, f.slot]
		var cell := func(k: String) -> String: return "开" if p[k]["on"] else String(p[k]["why"])
		lines.append("| %s | %s | %s | %s | %s | %d | %d | %d | %d | %s | %d | %d | %s | %s |" % [sc[0], cell.call(S.ARCHIVE), cell.call(S.CALIBRATION), cell.call(S.REPLAY), cell.call(S.STATS),
			T._files(r["out"] + "/battle_logs"), T._lines(r["out"] + "/assumptions.jsonl"), RunReplays.count(RunReplays.dir_of(slot_dir, f.run.run_id)),
			(DamageStatsLog.read(DamageStatsLog.path_of(slot_dir, f.run.run_id)).get("battles", []) as Array).size(), r["won"], r["coins"], r["items"],
			"有" if String(r["battle_id"]) != "" else "空", "有" if String(r["key"]) != "" else "空"])
		f.run.dispose()
		FS.cleanup(T.PREFIX + tag)
	BattleArchive.enabled = was
	T._wipe(T.ROOT)
	return "\n".join(lines) + "\n"
