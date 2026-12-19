## MOD-588 证据：覆盖补位后提前结束当次尝试，与原 generate 整次对照。只在副本上跑，正式生成不动。
## 用法：godot --headless --path . --script res://tools/mod_588_haven_retry_equivalence.gd -- --out <文件> --what equiv|timing|exhaust
##   [--scales small,medium,large] [--first 5301] [--count 80] [--new 9101]（--new 0 不跑独立新样本）[--rounds 2]
## exhaust 会让原 generate 用尽重试，它自己会 push_error（原流程的报错，不是本卡的）。
extends SceneTree

var out_path := ""
var what := "equiv"
var scales: Array = Mod588Equiv.SCALES.duplicate()
var first := Mod588Equiv.FIRST
var count := Mod588Equiv.COUNT
var new_first := Mod588Equiv.NEW_FIRST
var rounds := 2
var md: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var v := args[i + 1] if i + 1 < args.size() else ""
		match args[i]:
			"--out": out_path = v
			"--what": what = v
			"--scales": scales = Array(v.split(","))
			"--first": first = int(v)
			"--count": count = int(v)
			"--new": new_first = int(v)
			"--rounds": rounds = int(v)
	_go.call_deferred()


func w(s: String = "") -> void:
	md.append(s)


static func pct(xs: Array, p: float) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	var at := clampi(ceili(p * s.size()) - 1, 0, s.size() - 1)
	return float(s[at])


static func median(xs: Array) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	var m := floori(s.size() / 2.0)
	return float(s[m]) if s.size() % 2 == 1 else (float(s[m - 1]) + float(s[m])) / 2.0


static func tally_text(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	var parts: Array[String] = []
	for k in ks:
		parts.append("%s %s" % [k, str(d[k])])
	return "，".join(parts) if not parts.is_empty() else "无"


static func rules_text(a: Array) -> String:
	return "+".join(a) if not a.is_empty() else "通过"


func _go() -> void:
	var t0 := Time.get_ticks_msec()
	match what:
		"equiv":
			_equiv()
		"timing":
			_timing()
		"exhaust":
			_exhaust()
	w()
	w("（本段用时 %.1f 秒）" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string("\n".join(md) + "\n")
	f.close()
	quit()


func _sets() -> Array:
	var s: Array = [["根 %d～%d" % [first, first + count - 1], range(first, first + count)]]
	if new_first > 0:
		s.append(["独立新样本 %d～%d" % [new_first, new_first + count - 1], range(new_first, new_first + count)])
	return s


func _equiv() -> void:
	w("## 整次对照（原重试上限 %d）" % MapGenerator.MAX_ATTEMPTS)
	w()
	w("replay = 副本照抄的完整流程；early = 补位后覆盖不达标即结束这次尝试；early_diag = 同样结束类型分配但照跑原整套校验。")
	for sc: String in scales:
		var cfg := Mod588Equiv.config(sc)
		for group: Array in _sets():
			var rows: Array = []
			for sd: int in group[1]:
				rows.append(Mod588Equiv.run_root(cfg, sd))
			_equiv_block(sc, String(group[0]), rows)


func _equiv_block(sc: String, label: String, rows: Array) -> void:
	w()
	w("### %s · %s" % [sc, label])
	w()
	var cls := {}
	var tc := {}
	var aligned := 0
	var same_g := 0
	var same_a := 0
	var tally_same := 0
	var lost := {}
	var dia_extra := {}
	var stopped := 0
	var seed_same := 0
	var state_same := 0
	var fill_same := 0
	var cov_text_same := 0
	var keep_n := 0
	var tries_n := 0
	var full_n := 0
	var add_n := 0
	var rem_n := 0
	for r: Dictionary in rows:
		cls[r["class"]] = int(cls.get(r["class"], 0)) + 1
		aligned += 1 if bool(r["orig_aligned"]) else 0
		same_g += 1 if bool(r["same_graph"]) else 0
		same_a += 1 if bool(r["same_attempts"]) else 0
		tally_same += 1 if (r["tally_diff"] as Dictionary).is_empty() else 0
		for k in r["tally_diff"]:
			lost[k] = int(lost.get(k, 0)) + int(r["tally_diff"][k][0]) - int(r["tally_diff"][k][1])
		for k in r["dia_tally_diff"]:
			dia_extra[k] = int(dia_extra.get(k, 0)) + int(r["dia_tally_diff"][k][1]) - int(r["dia_tally_diff"][k][0])
		for row: Dictionary in r["rows"]:
			tries_n += 1
			tc[row["cls"]] = int(tc.get(row["cls"], 0)) + 1
			if bool(row["stopped"]):
				stopped += 1
				state_same += 1 if bool(row["state_same"]) else 0
			seed_same += 1 if bool(row["seed_same"]) else 0
			add_n += 1 if int(row["added"]) > 0 else 0
			rem_n += 1 if int(row["removed"]) > 0 else 0
			if not (row["fill"] as Array).is_empty() and int(row["added"]) > 0:
				full_n += 1
			fill_same += 1 if bool(row["fill_types_same"]) else 0
			if String(row["cls"]) == Mod588Equiv.KEEP:
				keep_n += 1
				cov_text_same += 1 if bool(row["cov_text_same"]) else 0
	w("- 原 generate 与副本完整流程整次一致（成图、尝试次数、failure_tally）：%d / %d 根" % [aligned, rows.size()])
	w("- 根分类：%s" % tally_text(cls))
	w("- 尝试共 %d 次；补位与终判：%s" % [tries_n, tally_text(tc)])
	w("- 早停：成图相同 %d / %d 根，尝试次数相同 %d / %d 根，failure_tally 相同 %d / %d 根" % [same_g, rows.size(), same_a, rows.size(), tally_same, rows.size()])
	w("- 早停少记的拒因（次）：%s" % tally_text(lost))
	w("- 早停的尝试 %d 次：派生种子相同 %d / %d 次（全部尝试）；结束时随机状态与完整流程不同 %d / %d 次（后面没跑的步骤不再取随机数；下一次尝试重设种子，不受影响）" % [stopped, seed_same, tries_n, stopped - state_same, stopped])
	w("- 补位那一刻各点类型两边相同 %d / %d 次；「补位已缺 → 终判仍缺」%d 次里，覆盖诊断文字与终判相同 %d 次（后续步骤改了超距点数的，早停记的是补位时的数）" % [fill_same, tries_n, keep_n, cov_text_same])
	w("- 补位之后的各步（完整流程）：把某点改成 rest / shop 的 %d 次，把 rest / shop 改走的 %d 次；补位已缺、后续又加了 rest / shop 的 %d 次（都没补上覆盖）" % [add_n, rem_n, full_n])
	w("- early_diag 比完整流程多记的拒因（次）：%s" % tally_text(dia_extra))
	w()
	w("| 根 | 分类 | 次数 | 早停成图同 | 首个不同的尝试 | 那次完整流程拒因 | 那次早停拒因 | 那次 early_diag 拒因 | failure_tally 差（完整 / 早停） |")
	w("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in rows:
		var fd := int(r["first_diff"])
		var row: Dictionary = r["rows"][fd] if fd >= 0 else {}
		if fd < 0 and String(r["class"]) == Mod588Equiv.FIRST_OK:
			continue
		w("| %d | %s | %d | %s | %s | %s | %s | %s | %s |" % [r["seed"], r["class"], int(r["rep"]["attempts"]), "是" if bool(r["same_graph"]) else "否",
			"第 %d 次" % (fd + 1) if fd >= 0 else "无", rules_text(row.get("rep_rules", [])) if fd >= 0 else "—", rules_text(row.get("ear_rules", [])) if fd >= 0 else "—",
			rules_text(row.get("dia_rules", [])) if fd >= 0 else "—", tally_text(r["tally_diff"])])
	w()
	w("（首轮成功且无差的根不列。）")


func _exhaust() -> void:
	w("## 耗尽：把上限压到「原本成图的前一次」，让每根都在失败里结束")
	w()
	w("原 generate 用尽时自己 push_error，这一段日志里的 ERROR 来自原流程。")
	for sc: String in scales:
		var cfg := Mod588Equiv.config(sc)
		w()
		w("### %s · 根 %d～%d 里原本要试 2 次以上的" % [sc, first, first + count - 1])
		w()
		w("| 根 | 上限 | 原与副本一致 | 早停成图同（都没有） | 末次拒因（完整 / 早停 / early_diag） | 末次诊断文字同（早停 / early_diag） | failure_tally 差（完整 / 早停） |")
		w("|---|---|---|---|---|---|---|")
		var n := 0
		var same_last := 0
		var dsame_last := 0
		for sd in range(first, first + count):
			var probe := Mod588Equiv.copy_run(cfg, sd, "replay")
			var cap := int(probe["attempts"]) - 1
			if not bool(probe["ok"]) or cap < 1:
				continue
			var r := Mod588Equiv.run_root(cfg, sd, cap)
			n += 1
			same_last += 1 if bool(r["same_last"]) else 0
			dsame_last += 1 if bool(r["dia_same_last"]) else 0
			w("| %d | %d | %s | %s | %s / %s / %s | %s / %s | %s |" % [sd, cap, "是" if bool(r["orig_aligned"]) else "否", "是" if bool(r["same_graph"]) else "否",
				rules_text(r["rep"]["last_rules"]), rules_text(r["ear"]["last_rules"]), rules_text(r["dia"]["last_rules"]),
				"是" if bool(r["same_last"]) else "否", "是" if bool(r["dia_same_last"]) else "否", tally_text(r["tally_diff"])])
		w()
		w("- 共 %d 根；末次诊断文字与完整流程相同：早停 %d 根，early_diag %d 根" % [n, same_last, dsame_last])


## 整次耗时：预热后两轮配对，同一根种子四条路轮流跑（第二轮倒过来），只计 generate 本身
func _timing() -> void:
	w("## 整次耗时（预热后 %d 轮配对；毫秒）" % rounds)
	w()
	w("orig = 原 RingMapGenerator.generate；copy = 副本完整流程、不看覆盖（量照抄与记录本身的开销）；check = 副本完整流程、补位后看一眼覆盖（成功路径的额外工作）；early = 早停；early_diag = 早停但照跑整套校验。")
	for sc: String in scales:
		var cfg := Mod588Equiv.config(sc)
		var seeds: Array = range(first, first + count)
		for sd in seeds.slice(0, 5):
			_time_one(cfg, sd, "orig")
			_time_one(cfg, sd, "early")
		var modes := ["orig", "copy", "check", "early", "early_diag"]
		w()
		w("### %s · 根 %d～%d" % [sc, first, first + count - 1])
		w()
		w("| 轮 | 路 | 中位 | P95 | 合计 | 与 orig 配对比值中位 | 与 copy 配对比值中位 |")
		w("|---|---|---|---|---|---|---|")
		var cov_share: Array = []
		for rd in rounds:
			var ms := {}
			for m in modes:
				ms[m] = []
			for sd: int in seeds:
				var order: Array = modes.duplicate()
				if rd % 2 == 1:
					order.reverse()
				for m: String in order:
					var t := _time_one(cfg, sd, m)
					(ms[m] as Array).append(float(t["ms"]))
					if m == "check" and rd == 0:
						cov_share.append(float(t["cov_ok_us"]) / maxf(1.0, float(t["ok_build_us"])))
			for m: String in modes:
				var ro: Array = []
				var rc: Array = []
				for i in seeds.size():
					ro.append(float(ms[m][i]) / maxf(0.001, float(ms["orig"][i])))
					rc.append(float(ms[m][i]) / maxf(0.001, float(ms["copy"][i])))
				var sum := 0.0
				for x: float in ms[m]:
					sum += x
				w("| %d | %s | %.1f | %.1f | %.0f | %.3f | %.3f |" % [rd + 1, m, median(ms[m]), pct(ms[m], 0.95), sum, median(ro), median(rc)])
		w()
		w("- 成功那次尝试里「看一眼覆盖」占这次 build 的比例：中位 %.4f，P95 %.4f" % [median(cov_share), pct(cov_share, 0.95)])


func _time_one(cfg: RingMapConfig, sd: int, m: String) -> Dictionary:
	var out := {"ms": 0.0, "cov_ok_us": 0, "ok_build_us": 0}
	if m == "orig":
		var o := RingMapGenerator.new()
		var t0 := Time.get_ticks_usec()
		o.generate(cfg, sd)
		out["ms"] = (Time.get_ticks_usec() - t0) / 1000.0
		return out
	var g := Mod588Gen.new()
	g.mode = "replay" if m in ["copy", "check"] else m
	g.check = m != "copy"
	g.keep_types = false
	var t1 := Time.get_ticks_usec()
	var got := g.generate_copy(cfg, sd)
	out["ms"] = (Time.get_ticks_usec() - t1) / 1000.0
	if got != null and not g.tries.is_empty():
		out["cov_ok_us"] = int(g.tries[-1]["cov_us"])
		out["ok_build_us"] = int(g.tries[-1]["build_us"])
	return out
