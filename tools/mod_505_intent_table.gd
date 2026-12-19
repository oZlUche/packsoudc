## MOD-505：移动意图先解析再改图的对照表（[Mod505IntentRefusal]）。每例列：提交瞬间的意图（类型 / 出发 / 目标 / 旧价）、
## 图上现况（人在哪、目标在不在、路在不在、现价）、独立推断码、实际 refused、accepts、扣费、moved、对上。
##
##     godot --headless --path . --script res://tools/mod_505_intent_table.gd -- [--out=路径.md]
extends CliTool

const M := preload("res://core/run/mod_505/mod505_intent_refusal.gd")
const T := preload("res://tests/run/test_mod_505_intent_refusal.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-505 移动意图失效：拒绝码与扣费", "",
		"| 样例 | 类型 | 出发→目标 | 意图价 | 人在 | 目标在 | 路在 | 现价 | 推断码 | refused | accepts | 扣 | moved | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var n := 0
	var bad := 0
	for c in T.cases():
		var tv := M.small_graph()
		var intent: MoveIntent = (c[1] as Callable).call(tv)
		var res := M.submit(tv, intent)
		var s: Dictionary = res["snap"]
		n += 1
		var ok: bool = (res["diffs"] as Array).is_empty() and res["code"] == c[2]
		if not ok:
			bad += 1
		if bool(s["null"]):
			lines.append("| %s | — | — | — | %d | — | — | — | %s | %s | %s | %d | %d | %s |" % [c[0], s["here"], res["code"], str(res["refusals"]), res["accepted"], res["charged"], res["moves"].size(), "是" if ok else "否"])
			continue
		lines.append("| %s | %s | %d→%d | %d | %d | %s | %s | %s | %s | %s | %s | %d | %d | %s |" % [c[0], s["kind"], s["from"], s["to"], s["cost"], s["here"],
			"是" if s["to_exists"] else "否", "是" if s["edge"] else "否", str(s["edge_cost"]) if s["edge"] else "—",
			res["code"] if res["code"] != "" else "放行", str(res["refusals"]), res["accepted"], res["charged"], res["moves"].size(),
			"是" if ok else "否：" + "；".join(res["diffs"])])
	lines.insert(2, "共 %d 例；对不上 %d 例。扣 = 时钟实际增加；放行时扣的是意图里的价 × 负重倍数，不是路上现价。" % [n, bad])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 例，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)
