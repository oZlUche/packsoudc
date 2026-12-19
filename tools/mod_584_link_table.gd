## MOD-584：环图候选连边的局部查边表 / 按环分桶，large、medium 各种子逐行对照 + 耗时与额外空间。
##
##     godot --headless --path . --script res://tools/mod_584_link_table.gd -- [--from=5301] [--to=5380] [--out=路径.md]
##
## 每个种子：原版生成器、子类照抄（base）、local、ring、both 各跑一遍（含 MapGenerator.generate 的重试），
## 先报第一处不同；再关掉记录，预热后两轮交错（第一轮 base→local→ring→both，第二轮倒过来）量候选连边窗口的耗时（含建表、更新）。
extends CliTool

const Q := preload("res://core/run/mod_584/mod584_link_index.gd")
const T := preload("res://tests/map/test_mod_584_link_index.gd")
const SCALES: Array[StringName] = [&"large", &"medium"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lo := int(opts.get("from", "5301"))
	var hi := int(opts.get("to", "5380"))
	var md: Array[String] = ["## MOD-584 环图候选连边：局部查边表与分环交叉查询", ""]
	md.append("配置：自由模式环图，规模按开局屏套（MapSource._resolve_random 同路）；种子 %d–%d；每个种子走 MapGenerator.generate 的重试。" % [lo, hi])
	md.append("命令：`godot --headless --path . --script res://tools/mod_584_link_table.gd -- --from=%d --to=%d`" % [lo, hi])
	var time_rows: Array[String] = []
	for sc in SCALES:
		var cfg := T.config(sc)
		var rows: Array[String] = []
		var tot := {"lookups": 0, "crossers": 0, "joins_new": 0, "joins_dup": 0, "joins_rej": 0, "quads": 0, "detours": 0, "retries": 0, "table": 0, "index": 0, "updates": 0, "windows": 0}
		var reasons := {}
		var bad := 0
		var first := ""
		for s in range(lo, hi + 1):
			var orig := T.original(cfg, s)
			var base := Q.run(cfg, s, &"base")
			var diffs: Array[String] = []
			if int(base["used"]) != int(orig["used"]) or base["edges"] != orig["edges"]:
				diffs.append("照抄不同于原版")
			for m in [&"local", &"ring", &"both"]:
				var r := Q.run(cfg, s, m)
				var d := Q.first_diff(base, r)
				if d != "":
					diffs.append("%s：%s" % [m, d])
				for a in r["attempts"]:
					if not (a["stale"] as Array).is_empty():
						diffs.append("%s 表失效 %s" % [m, a["stale"]])
					if m == &"both" and bool(a["reached"]):
						tot["table"] += int(a["table"])
						tot["index"] += int(a["index"])
						tot["updates"] += int(a["updates"])
						tot["windows"] += 1
			var n_l := 0
			var n_c := 0
			var q := 0
			var dt := 0
			for a in base["attempts"]:
				n_l += (a["lookups"] as Array).size()
				n_c += (a["crossers"] as Array).size()
				q += int(a["quads"])
				dt += int(a["detours"])
				for j in a["joins"]:
					var js := String(j)
					if js.contains("新"):
						tot["joins_new"] += 1
					elif js.contains("重复"):
						tot["joins_dup"] += 1
					else:
						tot["joins_rej"] += 1
				for l in a["links"]:
					var why := String(l).split(" ")[1]
					reasons[why] = int(reasons.get(why, 0)) + 1
			tot["lookups"] += n_l
			tot["crossers"] += n_c
			tot["quads"] += q
			tot["detours"] += dt
			tot["retries"] += int(base["used"]) - 1
			if not diffs.is_empty():
				bad += 1
				if first == "":
					first = "%s %d：%s" % [sc, s, diffs[0]]
			if int(base["used"]) > 1 or not diffs.is_empty() or s == lo:
				rows.append("| %d | %d | %s | %d | %d | %d / %d | %s |" % [s, base["used"], "成" if bool(base["ok"]) else "败", n_l, n_c, q, dt,
					"一致" if diffs.is_empty() else "；".join(diffs)])
		md.append_array(["", "### %s" % sc, ""])
		md.append("种子 %d 个，不一致 %d 个%s。重试共 %d 次。查边 %d 次、查交叉 %d 次；连边 新 %d / 重复 %d / 被拒 %d；四岔 %d、借道 %d。" % [
			hi - lo + 1, bad, "" if first == "" else "，第一处：" + first, tot["retries"], tot["lookups"], tot["crossers"],
			tot["joins_new"], tot["joins_dup"], tot["joins_rej"], tot["quads"], tot["detours"]])
		md.append("连边结果：%s。" % [reasons])
		md.append("额外空间（both，%d 个窗口平均）：查边表 %.1f 项、分桶 %.1f 项；窗口内补表 %.1f 次。" % [tot["windows"],
			float(tot["table"]) / maxf(1.0, tot["windows"]), float(tot["index"]) / maxf(1.0, tot["windows"]), float(tot["updates"]) / maxf(1.0, tot["windows"])])
		md.append_array(["", "只列首个种子、有重试的和不一致的：", "", "| 种子 | 尝试 | 成图 | 查边 | 查交叉 | 四岔 / 借道 | 对照 |", "|---|---|---|---|---|---|---|"])
		md.append_array(rows)
		time_rows.append_array(_timing(sc, cfg, lo, hi))
	md.append_array(["", "### 耗时（关记录，预热 3 个种子后两轮交错；只计候选连边窗口，含建表与更新）", "",
		"| 规模 | 模式 | 第一轮 ms | 第二轮 ms | 合计 ms | 相对 base |", "|---|---|---|---|---|---|"])
	md.append_array(time_rows)
	md.append("")
	md.append("耗时是 headless 调试构建里量的窗口时间，只说明同一台机器上几种查法的相对快慢，不外推到发布帧率。")
	var text := "\n".join(md) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, text):
			return
		print("写好了 %s" % out)
	else:
		print(text)
	finish(0)


func _window_ms(cfg: Resource, s: int, m: StringName) -> float:
	var r := Q.run(cfg, s, m, false)
	var us := 0
	for a in r["attempts"]:
		us += int(a["usec"])
	return us / 1000.0


func _timing(sc: StringName, cfg: Resource, lo: int, hi: int) -> Array[String]:
	for s in range(lo, mini(lo + 3, hi + 1)):
		for m in Q.MODES:
			_window_ms(cfg, s, m)
	var r1 := {}
	var r2 := {}
	for m in Q.MODES:
		r1[m] = 0.0
		r2[m] = 0.0
	var rev: Array[StringName] = Q.MODES.duplicate()
	rev.reverse()
	for s in range(lo, hi + 1):
		for m in Q.MODES:
			r1[m] = float(r1[m]) + _window_ms(cfg, s, m)
	for s in range(hi, lo - 1, -1):
		for m in rev:
			r2[m] = float(r2[m]) + _window_ms(cfg, s, m)
	var out: Array[String] = []
	var base := float(r1[&"base"]) + float(r2[&"base"])
	for m in Q.MODES:
		var sum := float(r1[m]) + float(r2[m])
		out.append("| %s | %s | %.1f | %.1f | %.1f | %.2f |" % [sc, m, r1[m], r2[m], sum, sum / maxf(0.001, base)])
	return out
