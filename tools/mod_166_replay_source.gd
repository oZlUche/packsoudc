## MOD-166：回放簿还原伤害统计的核对表（真实一局 + 构造的残缺 / 同点 / 跨档样本；只读输出）。
##
##     godot --headless --path . --script res://tools/mod_166_replay_source.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_166_replay_source.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_166/mod166_source.gd")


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


static func _line(name: String, res: Dictionary) -> String:
	var per: Array = []
	for b in res["battles"]:
		per.append("%d:%s%s" % [b["index"], "ok" if b["eligible"] else b["why"], "" if (b["diff"] as Array).is_empty() else "(" + ",".join(b["diff"]) + ")"])
	return "| %s | %s | %s | %d | %d | %s |" % [name, res["ok"], res["why"], res["replays"], res["stats"], " ".join(per)]


static func table() -> String:
	var lines: Array[String] = ["| 样本 | 可还原 | 原因 | 回放场数 | 统计场数 | 逐场 |", "|---|---|---|---|---|---|"]
	var c := GF._content()
	var t := TestCase.new()
	var f := T._fought(t, c, "tool")
	if f != null:
		RunReplays._live.clear()
		lines.append(_line("真实一局", M.check("%s/%d" % [f.slots.root, f.slot], f.run.run_id, f.buff_defs)))
		f.run.dispose()
	T._wipe(T.ROOT + "_tool")
	S.cleanup(T.PREFIX + "tool")
	var base := T.ROOT + "_tool2/1"
	T._wipe(T.ROOT + "_tool2")
	var r := T._battle_result(10.0)
	var dir := RunReplays.dir_of(base, "r")
	for step in [3, 5]:
		RunReplays.append(dir, r, {"step": step, "node": 7, "type": "battle", "won": true, "enemy_content": {"enemy": "rat"}}, null, null, null)
		DamageStatsLog.append_battle(DamageStatsLog.path_of(base, "r"), "r", r, {"node": "7", "type": "battle", "enemy": "rat", "won": true}, {})
	RunReplays._live.clear()
	lines.append(_line("同点两战（按序号）", M.check(base, "r")))
	var hit := M.find(base, "r", 7)
	lines.append("| 同点两战（按点找） | %s | %s | — | — | 候选 %d 份 |" % [hit["ok"], hit["why"], (hit["candidates"] as Array).size()])
	RunReplays.append(dir, r, {"step": 9, "node": 8, "type": "battle", "won": true, "enemy_content": {"enemy": "rat"}}, null, null, null)
	lines.append(_line("统计少一场", M.check(base, "r")))
	var p1 := RunReplays.path_of(dir, 1)
	var good := FileAccess.get_file_as_string(p1)
	var w := FileAccess.open(p1, FileAccess.WRITE)
	w.store_string(good.substr(0, good.length() >> 1))
	w.close()
	lines.append(_line("第一场残缺", M.check(base, "r")))
	RunReplays.keep_only(base, "other")
	lines.append(_line("旧局已清", M.check(base, "r")))
	T._wipe(T.ROOT + "_tool2")
	return "\n".join(lines) + "\n"
