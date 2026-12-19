## MOD-355 校准样本准入对照表（一个自造目录里放齐：同局重复、同键冲突、坏行、跨局同种子、缺结局、同局跨构建、来源混杂、
## 战斗行三种归法、老格式、未知 schema）：
##     godot --headless --path . --script res://tools/mod_355_sample_admission.gd -- --table
## 只写 user://test_mod355/（跑完删掉）。退出 0 = 每个文件逐行结论与原审计计数一致、记录链一致、输入未改，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_355/mod355_sample_admission.gd")
const T := preload("res://tests/run/test_mod_355_sample_admission.gd")
const SEED := 20263550

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 与原审计 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _fixture(dir: String) -> Dictionary:
	var a := T.snap("run-a", 1)
	var b := T.snap("run-a", 1)
	b["layout"] = [{"id": "club", "origin": [0, 0], "rot": 0}]
	var old := T.snap("", 3)
	old.erase("schema")
	old.erase("run_id")
	var future := T.snap("run-a", 4)
	future["schema"] = 99
	var miss := T.result("run-c", 9)
	miss.erase("outcome")
	var snaps: Array = [a, a, "{bad", b, T.snap("run-a", 2, 7, "git:bbb"), T.snap("run-b", 1), T.snap("run-c", 1, 9), old, future,
		T.snap("run-d", 1, 8, "git:aaa", "human")]
	var runs: Array = [T.result("run-a"), miss, T.result("run-d", 8, "git:aaa", "human")]
	var battles: Array = [T.battle("run-a", "run-a:1"), T.battle("", "run-a:2"), T.battle("", "loose"), T.battle("run-z", "run-z:1"), T.battle("run-a", "run-a:1")]
	T.put(dir, "snapshots", snaps)
	T.put(dir, "runs", runs)
	T.put(dir, "assumptions", battles)
	return {"snapshots": ["run-a 第 1 步", "同第 1 行", "坏 JSON", "run-a 第 1 步换了内容", "run-a 第 2 步（git:bbb）", "run-b 第 1 步（同种子 7）",
		"run-c 第 1 步", "老格式、没局标识", "schema 99", "run-d（真人）"], "runs": ["run-a 结局", "run-c 结局缺 outcome", "run-d 结局（真人）"],
		"assumptions": ["run-a 第 1 场", "只写 battle_id run-a:2", "都没写", "run-z 第 1 场", "同第 1 行"]}


static func table() -> String:
	T.wipe()
	var dir := T.ROOT.path_join("all")
	var what := _fixture(dir)
	var lines: Array[String] = []
	for opts in [{}, {"strict": true}, {"strict": true, "allow_mixed": true}]:
		var res := Q.scan(dir, opts)
		all_ok = all_ok and bool(res["chains_same"]) and bool(res["unchanged"])
		for kind in res["files"]:
			all_ok = all_ok and bool(res["files"][kind]["same"])
		if opts.is_empty():
			lines.append_array(_detail(res, what))
			lines.append_array(["", "## 退出码", "", "| 参数 | 退出码 | 严重 | 警告 |", "|---|---:|---|---|"])
		lines.append("| `%s` | %d | %s | %s |" % [JSON.stringify(opts), res["exit_code"], ", ".join(res["severe"]), ", ".join(res["warnings"])])
	T.wipe()
	return "\n".join(lines)


static func _detail(res: Dictionary, what: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for kind in res["files"]:
		var f: Dictionary = res["files"][kind]
		out.append_array(["## %s.jsonl" % kind, "", "| 行 | 内容 | 结论 | 原因 | 同第几行 | 归局 |", "|---:|---|---|---|---:|---|"])
		var i := 0
		for l in f["lines"]:
			var at := Q.run_of(l["row"]) if not (l["row"] as Dictionary).is_empty() else {"run": "", "by": "—"}
			out.append("| %d | %s | %s | %s | %s | %s |" % [l["line"], what[kind][i], l["verdict"], l["reason"] if l["reason"] != "" else "—",
				str(l["same_as"]) if int(l["same_as"]) > 0 else "—", ("%s（%s）" % [at["run"], at["by"]]) if at["run"] != "" else String(at["by"])])
			i += 1
		var c: Dictionary = f["counts"]
		out.append("")
		out.append("计数：有效 %d · 坏行 %d · 重复 %d · 排除 %d %s · 筛掉 %d；与原审计 %s" % [c["kept"], c["bad_line"], c["duplicate"], c["excluded"],
			JSON.stringify(c["reasons"]), c["filtered"], "一致" if f["same"] else "不一致"])
		out.append("")
	out.append_array(["## 归局", "", "| 局 | 快照 | 结局 | 战斗 | 靠前缀 | 构建 | 种子 |", "|---|---:|---:|---:|---:|---|---|"])
	var ids: Array = res["runs"].keys()
	ids.sort()
	for id in ids:
		var r: Dictionary = res["runs"][id]
		out.append("| %s | %d | %d | %d | %d | %s | %s |" % [id, r["snapshots"], r["runs"], r["assumptions"], r["by_battle"], ", ".join(r["groups"].keys()), ", ".join(r["seeds"].keys())])
	out.append("")
	out.append("- 归不回局：%s" % JSON.stringify(res["orphans"]))
	out.append("- 同种子多局：%s" % JSON.stringify(res["seeds_shared"]))
	out.append("- 没结局：%s；有结局没快照：%s；只有战斗行：%s；同局跨构建：%s" % [JSON.stringify(res["no_outcome"]), JSON.stringify(res["no_snapshots"]),
		JSON.stringify(res["battles_unattached"]), JSON.stringify(res["mixed_runs"])])
	out.append("- 原记录链：%s（%s）" % [JSON.stringify(res["original_chains"]), "一致" if res["chains_same"] else "不一致"])
	out.append_array(["", "## 分母（按构建）", "", "| 构建 | 快照 | 结局 | 战斗 | 完整局 |", "|---|---:|---:|---:|---:|"])
	for g in res["groups"]:
		var c: Dictionary = res["groups"][g]
		out.append("| %s | %d | %d | %d | %d |" % [g, c["snapshots"], c["runs"], c["assumptions"], c["complete_runs"]])
	out.append_array(["", "## 分母（按来源）", "", "| 来源 | 快照 | 结局 | 战斗 |", "|---|---:|---:|---:|"])
	for s in res["sources"]:
		var c: Dictionary = res["sources"][s]
		out.append("| %s | %d | %d | %d |" % [s, c["snapshots"], c["runs"], c["assumptions"]])
	out.append("")
	out.append("输入文件未改：%s" % ("是" if res["unchanged"] else "否"))
	return out
