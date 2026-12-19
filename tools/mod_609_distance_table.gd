## MOD-609：环图补覆盖步数表的局部更新，large、medium 各种子逐轮对照 + 访问量 + 耗时。
##
##     godot --headless --path . --script res://tools/mod_609_distance_table.gd -- [--from=5301] [--to=5380] [--new_from=9101] [--new_to=9120] [--out=路径.md]
##
## 每个种子：原版生成存下每次尝试类型分配前的状态；原版（orig）、照抄（base，每轮整张重算）、局部（local）各重放一遍，先报第一处不同。
## 再关掉记录，预热 3 次后两轮交错（第一轮 orig→base→local，第二轮倒过来）量补覆盖这一步和整次 assign 的耗时。
extends CliTool

const Q := preload("res://core/run/mod_609/mod609_coverage_distance.gd")
const T := preload("res://tests/map/test_mod_609_coverage_distance.gd")
const SCALES: Array[StringName] = [&"large", &"medium"]
const ORDER: Array[String] = ["orig", "base", "local"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var seeds: Array[int] = []
	for s in range(int(opts.get("from", "5301")), int(opts.get("to", "5380")) + 1):
		seeds.append(s)
	for s in range(int(opts.get("new_from", "9101")), int(opts.get("new_to", "9120")) + 1):
		seeds.append(s)
	var md: Array[String] = ["## MOD-609 环图补覆盖：步数表按新增同类点局部更新", ""]
	md.append("配置：自由模式环图，规模按开局屏套；种子 %s。每个种子走生成器的重试，每次尝试类型分配前存一份状态重放。" % _ranges(opts))
	md.append("命令：`godot --headless --path . --script res://tools/mod_609_distance_table.gd -- %s`" % " ".join(OS.get_cmdline_user_args()))
	var time_md: Array[String] = []
	for sc in SCALES:
		var cfg := T.config(sc)
		var shots: Array = []
		var st := {"seeds": seeds.size(), "seeds_ok": 0, "attempts": 0, "rejected": 0, "orig_bad": 0, "base_bad": 0, "diff": 0,
			"rounds": 0, "no_fill": 0, "cover_fail": 0, "full_b": 0, "full_l": 0, "local": 0, "visits_b": 0, "visits_l": 0, "multi": 0}
		var fallbacks := {}
		var diffs: Array[String] = []
		for s in seeds:
			var cap := Q.capture(cfg, s)
			if bool(cap["ok"]):
				st["seeds_ok"] += 1
			if (cap["shots"] as Array).size() > 1:
				st["multi"] += 1
			for k in (cap["shots"] as Array).size():
				var shot: Dictionary = cap["shots"][k]
				shots.append(shot)
				st["attempts"] += 1
				if k < (cap["shots"] as Array).size() - 1 or not bool(cap["ok"]):
					st["rejected"] += 1
				var orig := Q.replay(shot, "orig")
				var base := Q.replay(shot, "base")
				var local := Q.replay(shot, "local")
				if shot.has("types") and (orig["types"] != shot["types"] or int(orig["rng"]) != int(shot["rng_after"])):
					st["orig_bad"] += 1
				if base["types"] != orig["types"] or int(base["rng"]) != int(orig["rng"]):
					st["base_bad"] += 1
				var d := Q.first_diff(base, local)
				if d != "":
					st["diff"] += 1
					diffs.append("%d 第 %d 次：%s" % [s, k + 1, d])
				st["rounds"] += int(base["rounds"])
				var rows: Array = base["rows"]
				for t in (base["left"] as Dictionary):
					if int(base["left"][t]) > 0:
						st["cover_fail"] += 1
				if _no_fill(rows):
					st["no_fill"] += 1
				st["full_b"] += int(base["full"])
				st["full_l"] += int(local["full"])
				st["local"] += int(local["local"])
				st["visits_b"] += int(base["visits"])
				st["visits_l"] += int(local["visits"])
				for why in (local["fallbacks"] as Dictionary):
					fallbacks[why] = int(fallbacks.get(why, 0)) + int(local["fallbacks"][why])
		md.append("")
		md.append("### %s" % sc)
		md.append("")
		md.append("种子 %d 个（成图 %d，要重试的 %d 个），类型分配 %d 次（其中被拒图 %d 次）。原版重放与生成不同 %d 次；照抄与原版不同 %d 次；**局部与照抄不同 %d 次**。" % [st["seeds"], st["seeds_ok"], st["multi"], st["attempts"], st["rejected"], st["orig_bad"], st["base_bad"], st["diff"]])
		md.append("补覆盖共 %d 轮；两类都无需补位的尝试 %d 次；补到没有候选、留给校验的（某类收尾时仍有超标点）%d 次。" % [st["rounds"], st["no_fill"], st["cover_fail"]])
		md.append("整张重算：照抄 %d 次，局部 %d 次（+ 局部更新 %d 次）；回退原因 %s。访问量（广搜出队的点）：照抄 %d，局部 %d（%.2f）。" % [st["full_b"], st["full_l"], st["local"], str(fallbacks), st["visits_b"], st["visits_l"], float(st["visits_l"]) / maxf(1.0, float(st["visits_b"]))])
		for line in diffs.slice(0, 10):
			md.append("- 首个差异：%s" % line)
		time_md.append_array(_timing(sc, shots))
	md.append("")
	md.append("### 耗时（关记录，预热 3 次后两轮交错；单位 ms；按每次 assign 算）")
	md.append("")
	md.append_array(time_md)
	md.append("耗时是 headless 调试构建里量的，只说明同一台机器上几种做法的相对快慢。")
	var text := "\n".join(md) + "\n"
	print(text)
	if opts.has("out"):
		var f := FileAccess.open(String(opts["out"]), FileAccess.WRITE)
		f.store_string(text)
		f.close()
	finish(0)


static func _ranges(opts: Dictionary) -> String:
	return "%s–%s、%s–%s" % [opts.get("from", "5301"), opts.get("to", "5380"), opts.get("new_from", "9101"), opts.get("new_to", "9120")]


## 每类第一轮就没有超标点 = 无需补位
static func _no_fill(rows: Array) -> bool:
	var seen := {}
	for row in rows:
		var parts := String(row).split("|")
		if seen.has(parts[0]):
			continue
		seen[parts[0]] = true
		if parts[3] != "[]":
			return false
	return true


func _timing(sc: StringName, shots: Array) -> Array[String]:
	for k in mini(3, shots.size()):
		for m in ORDER:
			Q.replay(shots[k], m, false)
	var whole := {}
	var cover := {}
	for round_ in 2:
		var order := ORDER.duplicate()
		if round_ == 1:
			order.reverse()
		for shot in shots:
			for m in order:
				var r := Q.replay(shot, m, false)
				(whole.get_or_add(m, []) as Array).append(float(r["usec"]) / 1000.0)
				(cover.get_or_add(m, []) as Array).append(float(r["cover"]) / 1000.0)
	var out: Array[String] = ["**%s**（%d 次 × 2 轮）" % [sc, shots.size()], "", "| 做法 | 补覆盖 中位数 | 补覆盖 P95 | 补覆盖 合计 | 整次 中位数 | 整次 P95 | 整次 合计 |", "|---|---|---|---|---|---|---|"]
	for m in ORDER:
		out.append("| %s | %.3f | %.3f | %.1f | %.3f | %.3f | %.1f |" % [m, _pct(cover[m], 0.5), _pct(cover[m], 0.95), _sum(cover[m]), _pct(whole[m], 0.5), _pct(whole[m], 0.95), _sum(whole[m])])
	out.append("")
	return out


static func _pct(xs: Array, q: float) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	return float(s[clampi(int(ceil(q * s.size())) - 1, 0, s.size() - 1)])


static func _sum(xs: Array) -> float:
	var t := 0.0
	for x in xs:
		t += float(x)
	return t
