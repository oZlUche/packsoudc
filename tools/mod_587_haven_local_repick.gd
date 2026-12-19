## MOD-587 证据：覆盖失败的尝试在独立副本上局部重选。free_mode 原配置 large / medium，根 [--first, --first + --count)；另做小图遍举。
## 用法：godot --headless --path . --script res://tools/mod_587_haven_local_repick.gd -- --out <文件> [--first 5301] [--count 80] [--small 300]
extends SceneTree

var out_path := ""
var first := Mod587Repick.FIRST
var count := Mod587Repick.COUNT
var small := 300
var md: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--first" and i + 1 < args.size():
			first = int(args[i + 1])
		if args[i] == "--count" and i + 1 < args.size():
			count = int(args[i + 1])
		if args[i] == "--small" and i + 1 < args.size():
			small = int(args[i + 1])
	_go.call_deferred()


func w(s: String = "") -> void:
	md.append(s)


static func median(xs: Array) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	var m := floori(s.size() / 2.0)
	return float(s[m]) if s.size() % 2 == 1 else (float(s[m - 1]) + float(s[m])) / 2.0


static func tally(rows: Array, f: Callable) -> String:
	var c := {}
	for r in rows:
		var k := String(f.call(r))
		c[k] = int(c.get(k, 0)) + 1
	var ks: Array = c.keys()
	ks.sort()
	return "，".join(ks.map(func(k: String) -> String: return "%s %d" % [k, c[k]]))


func _go() -> void:
	w("# MOD-587 覆盖失败后的局部重选（工具 tools/mod_587_haven_local_repick.gd 生成）")
	w()
	w("free_mode 原配置，根 %d～%d。只对原校验覆盖被拒的尝试，从拓扑齐了的同一张图、同一随机状态在副本上重做类型分配：" % [first, first + count - 1])
	w("orig = 原贪心重放；mrv = 最少候选优先；undo@i = 撤回原第 i 个选点再选；dfs = 完整搜索（预算 %d 节点）；局部重选 = mrv，不行再按原选点先后逐个撤回（至多 %d 个），第一个救回即止。" % [Mod587Repick.DFS_BUDGET, Mod587Repick.UNDO_BUDGET])
	w("每种做法都接着跑原后续各步、加传送点、跑原生成器整套校验。结果：救回 / 转成其他拒因 / 仍失败 / 预算耗尽。选点写法 r12 = 第 12 号点改成 rest，s30 = shop。")
	for sc in ["large", "medium"]:
		var cfg := Mod587Repick.config(sc)
		var roots: Array = []
		var t0 := Time.get_ticks_msec()
		for sd in range(first, first + count):
			roots.append(Mod587Repick.run_root(cfg, sd))
		var rows: Array = []
		for r in roots:
			rows.append_array(r["rows"])
		w()
		w("## %s（%d 根，%.1f 秒）" % [sc, roots.size(), (Time.get_ticks_msec() - t0) / 1000.0])
		w()
		var bad := roots.filter(func(r: Dictionary) -> bool: return not bool(r["same"]))
		w("- 原版与带记录的生成器整次一致（最终图、尝试次数）：%d / %d 根" % [roots.size() - bad.size(), roots.size()])
		w("- 覆盖被拒的尝试 %d 次；原贪心重放与原图最终类型、拒因一致 %d 次" % [rows.size(), rows.filter(func(x: Dictionary) -> bool: return bool(x["aligned"])).size()])
		if rows.is_empty():
			continue
		w("- 原拒因：%s" % tally(rows, func(x: Dictionary) -> String: return "+".join(x["orig_rules"])))
		w("- mrv：%s" % tally(rows, func(x: Dictionary) -> String: return x["mrv"]["outcome"]))
		w("- 撤回一次（各选点里最好的）：%s" % tally(rows, func(x: Dictionary) -> String: return x["undo_best"]))
		w("- 局部重选（mrv → 撤回）：%s" % tally(rows, func(x: Dictionary) -> String: return x["local"]["outcome"]))
		w("- 完整搜索：%s；搜索结论 %s" % [tally(rows, func(x: Dictionary) -> String: return x["dfs"]["outcome"]), tally(rows, func(x: Dictionary) -> String: return x["dfs"]["dfs"])])
		var same_q := rows.filter(func(x: Dictionary) -> bool: return int(x["mrv"]["quota_state"]) == int(x["orig"]["quota_state"]) and int(x["dfs"]["quota_state"]) == int(x["orig"]["quota_state"]))
		var same_c := rows.filter(func(x: Dictionary) -> bool: return int(x["mrv"]["cov_state"]) == int(x["orig"]["cov_state"]))
		var diff_end := rows.filter(func(x: Dictionary) -> bool: return int(x["dfs"]["end_state"]) != int(x["orig"]["end_state"]))
		w("- 随机状态：覆盖补位前各做法相同 %d / %d；覆盖补位本身不取随机数（mrv 补位后 = 原补位后 %d / %d）；类型分配结束时 dfs 与原版不同 %d 次（后续各步按不同类型取随机数）" % [same_q.size(), rows.size(), same_c.size(), rows.size(), diff_end.size()])
		var ot: Array = rows.map(func(x: Dictionary) -> int: return int(x["orig"]["typing_us"]))
		var lt: Array = rows.map(func(x: Dictionary) -> int: return int(x["local"]["us"]))
		var dt: Array = rows.map(func(x: Dictionary) -> int: return int(x["dfs"]["typing_us"]))
		w("- 耗时（类型分配，微秒，中位）：原 %.0f；局部重选合计 %.0f（试 %s 种）；完整搜索 %.0f" % [median(ot), median(lt), tally(rows, func(x: Dictionary) -> String: return str(x["local"]["tried"])), median(dt)])
		var moved := roots.filter(func(r: Dictionary) -> bool: return int(r["local_at"]) != int(r["orig_at"]))
		var moved_d := roots.filter(func(r: Dictionary) -> bool: return int(r["dfs_at"]) != int(r["orig_at"]))
		w("- 同种子成图：接上局部重选后第几次成图变了 %d 根%s；若改用完整搜索变了 %d 根%s" % [moved.size(), "（" + "、".join(moved.map(func(r: Dictionary) -> String: return "%d：第 %d → %d 次" % [r["seed"], int(r["orig_at"]) + 1, int(r["local_at"]) + 1])) + "）" if not moved.is_empty() else "",
			moved_d.size(), "（" + "、".join(moved_d.map(func(r: Dictionary) -> String: return "%d：第 %d → %d 次" % [r["seed"], int(r["orig_at"]) + 1, int(r["dfs_at"]) + 1])) + "）" if not moved_d.is_empty() else ""])
		w()
		w("| 根 | 次 | 原拒因 | 原选点 | 配额后超距（rest/shop） | mrv 首个分歧 / 结果 | 撤回一次 | 完整搜索（节点）| dfs 选点 | 卡住的点 | 局部重选 |")
		w("|---|---|---|---|---|---|---|---|---|---|---|")
		for s: Dictionary in rows:
			var uq: Dictionary = s["orig"]["uncovered_at_quota"]
			var stuck: Array = s["dfs"]["stuck"]
			w("| %d | %d | %s | %s | %d / %d | %s / %s | %s | %s %s（%d） | %s | %s | %s |" % [s["seed"], int(s["i"]) + 1, "+".join(s["orig_rules"]), Mod587Repick.pick_text(s["orig"]["picks"]),
				(uq.get("rest", []) as Array).size(), (uq.get("shop", []) as Array).size(),
				str(s["mrv"]["diff"]) if int(s["mrv"]["diff"]) >= 0 else "无", "%s %s" % [s["mrv"]["outcome"], "+".join(s["mrv"]["rules"])],
				s["undo_best"], s["dfs"]["outcome"], s["dfs"]["dfs"], int(s["dfs"]["dfs_nodes"]),
				Mod587Repick.pick_text(s["dfs"]["picks"]) if String(s["dfs"]["dfs"]) == "found" else "—",
				" ".join(stuck.slice(0, 3).map(func(x: Dictionary) -> String: return "%s:%d" % [String(x["t"]).substr(0, 1), int(x["u"])])) if not stuck.is_empty() else "—",
				"%s %s" % [s["local"]["outcome"], s["local"]["by"]]])
	# 两轮隔离：焦点根再跑一次，逐次比对
	var cfg2 := Mod587Repick.config("large")
	var a := Mod587Repick.run_root(cfg2, 5377)
	var b := Mod587Repick.run_root(Mod587Repick.config("large"), 5377)
	var same := (a["rows"] as Array).size() == (b["rows"] as Array).size()
	for i in mini((a["rows"] as Array).size(), (b["rows"] as Array).size()):
		var x: Dictionary = a["rows"][i]
		var y: Dictionary = b["rows"][i]
		for m in ["orig", "mrv", "dfs"]:
			same = same and str(x[m]["picks"]) == str(y[m]["picks"]) and String(x[m]["outcome"]) == String(y[m]["outcome"]) and int(x[m]["end_state"]) == int(y[m]["end_state"])
	w()
	w("## 两轮隔离重放（large 5377，各自新建生成器与配置副本）")
	w()
	w("- 覆盖被拒 %d / %d 次；orig、mrv、dfs 的选点、结果与结束随机状态逐次相同：%s" % [(a["rows"] as Array).size(), (b["rows"] as Array).size(), "是" if same else "否"])
	w("- 正式配置的覆盖、禁止相邻在跑完后未变：%s" % ("是" if str(cfg2.coverage) == str(Mod587Repick.config("large").coverage) and str(cfg2.no_adjacent) == str(Mod587Repick.config("large").no_adjacent) else "否"))
	# 小图遍举
	var sb := Mod587Small.batch(Mod587Repick.config("small"), 1, small)
	var s: Dictionary = sb["sum"]
	w()
	w("## 小图遍举（%d 张，6～11 点；覆盖 rest 2 / shop 3，rest–rest、shop–shop 不许相邻，rest ≤ 3、shop ≤ 2，危险度 2 不放不算）" % s["n"])
	w()
	w("- 完整搜索与子集暴力结论一致：%d / %d（暴力跳过 %d，搜索预算耗尽 %d）" % [s["n"] - s["disagree"], s["n"], s["skipped"], s["budget"]])
	w("- 有解 %d 张，真无解 %d 张；有解里原贪心没找到 %d 张，最少候选优先没找到 %d 张" % [s["solvable"], s["none"], s["orig_miss"], s["mrv_miss"]])
	var miss: Array = (sb["rows"] as Array).filter(func(r: Dictionary) -> bool: return bool(r["dfs"]) and not bool(r["orig"]))
	w("- 原贪心漏掉的图（种子 / 点数 / 暴力项数 / mrv 找到）：%s" % "；".join(miss.slice(0, 30).map(func(r: Dictionary) -> String: return "%d/%d/%d/%s" % [r["seed"], r["n"], r["brute_items"], "是" if bool(r["mrv"]) else "否"])))
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	else:
		print(text)
	quit()
