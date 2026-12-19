## MOD-596：环图类型分配的局部复用，large、medium 各种子逐项对照 + 耗时。
##
##     godot --headless --path . --script res://tools/mod_596_reuse_table.gd -- [--from=5301] [--to=5380] [--new_from=9101] [--new_to=9120] [--out=路径.md]
##
## 每个种子：原版生成存下每次尝试类型分配前的状态；照抄（base）、share、nearest、pool、all 各重放一遍，先报第一处不同。
## 再关掉记录，预热后两轮交错（第一轮 base→share→nearest→pool→all，第二轮倒过来）量每次 assign 和各步的耗时。
extends CliTool

const Q := preload("res://core/run/mod_596/mod596_type_reuse.gd")
const T := preload("res://tests/map/test_mod_596_type_reuse.gd")
const SCALES: Array[StringName] = [&"large", &"medium"]
const MODE_ORDER: Array[String] = ["base", "share", "nearest", "pool", "all"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var seeds: Array[int] = []
	for s in range(int(opts.get("from", "5301")), int(opts.get("to", "5380")) + 1):
		seeds.append(s)
	var fresh: Array[int] = []
	for s in range(int(opts.get("new_from", "9101")), int(opts.get("new_to", "9120")) + 1):
		fresh.append(s)
	var md: Array[String] = ["## MOD-596 环图类型分配：同一状态的局部结果复用", ""]
	md.append("配置：自由模式环图，规模按开局屏套；种子 %d–%d，另加新种子 %d–%d；每个种子走 MapGenerator.generate 的重试，每次尝试类型分配前存一份状态重放。" % [seeds[0], seeds[-1], fresh[0], fresh[-1]])
	md.append("命令：`godot --headless --path . --script res://tools/mod_596_reuse_table.gd -- --from=%d --to=%d --new_from=%d --new_to=%d`" % [seeds[0], seeds[-1], fresh[0], fresh[-1]])
	var all_seeds: Array[int] = seeds.duplicate()
	all_seeds.append_array(fresh)
	var time_md: Array[String] = []
	for sc in SCALES:
		var cfg := T.config(sc)
		var shots: Array = []
		var bad: Array[String] = []
		var anchor_bad := 0
		var tot := {"attempts": 0, "seeds_ok": 0}
		var hits := {}
		var misses := {}
		var sit := {"shared_exit": 0, "same_ring": 0, "quota_full": 0, "adj_flip": 0}
		var reasons := {}
		for s in all_seeds:
			var cap := Q.capture(cfg, s)
			if bool(cap["ok"]):
				tot["seeds_ok"] += 1
			for k in (cap["shots"] as Array).size():
				var shot: Dictionary = cap["shots"][k]
				shots.append(shot)
				tot["attempts"] += 1
				var base := Q.replay(shot, "base")
				if shot.has("types") and (base["types"] != shot["types"] or int(base["rng"]) != int(shot["rng_after"])):
					anchor_bad += 1
					bad.append("%d 第 %d 次：照抄与原版不同" % [s, k + 1])
				var g := MapGraph.from_dict(shot["graph"])
				var st := Q.situations(base, g)
				for key in sit:
					sit[key] += int(st[key])
				for row in base["can"]:
					var why := String(row).split("|")[3]
					reasons[why if why != "" else "答应"] = int(reasons.get(why if why != "" else "答应", 0)) + 1
				for m in ["share", "nearest", "pool", "all"]:
					var r := Q.replay(shot, m)
					var d := Q.first_diff(base, r)
					if d != "":
						bad.append("%d 第 %d 次 %s：%s" % [s, k + 1, m, d])
					var hk: Dictionary = hits.get_or_add(m, {})
					var mk: Dictionary = misses.get_or_add(m, {})
					for key in r["hits"]:
						hk[key] = int(hk.get(key, 0)) + int(r["hits"][key])
						mk[key] = int(mk.get(key, 0)) + int(r["misses"][key])
		md.append("")
		md.append("### %s" % sc)
		md.append("")
		md.append("种子 %d 个（成图 %d），类型分配 %d 次；照抄与原版不同 %d 次；各模式与照抄不同 %d 处。" % [all_seeds.size(), tot["seeds_ok"], tot["attempts"], anchor_bad, bad.size()])
		md.append("局面（照抄的记录里数）：共享出口查询 %d 次、同环异路 %d 处、配额刚满被拒 %d 次、禁邻结论改变 %d 次。" % [sit["shared_exit"], sit["same_ring"], sit["quota_full"], sit["adj_flip"]])
		md.append("拒因：%s。" % str(reasons))
		md.append("")
		md.append("| 模式 | share 命中 / 现算 | nearest 命中 / 现算 | pool 命中 / 现算 |")
		md.append("|---|---|---|---|")
		for m in ["share", "nearest", "pool", "all"]:
			var hk: Dictionary = hits.get(m, {})
			var mk: Dictionary = misses.get(m, {})
			md.append("| %s | %d / %d | %d / %d | %d / %d |" % [m, hk.get("share", 0), mk.get("share", 0), hk.get("nearest", 0), mk.get("nearest", 0), hk.get("pool", 0), mk.get("pool", 0)])
		for line in bad.slice(0, 10):
			md.append("- 不同：%s" % line)
		time_md.append_array(_timing(sc, shots))
	md.append("")
	md.append("### 耗时（关记录，预热 3 次后两轮交错；单位 ms；中位数 / P95 按每次 assign 算）")
	md.append("")
	md.append_array(time_md)
	md.append("")
	md.append("耗时是 headless 调试构建里量的，只说明同一台机器上几种做法的相对快慢；base 自己也比原版多一层计时包装。")
	var text := "\n".join(md) + "\n"
	print(text)
	if opts.has("out"):
		var f := FileAccess.open(String(opts["out"]), FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写好了 ", opts["out"])


func _timing(sc: StringName, shots: Array) -> Array[String]:
	for k in mini(3, shots.size()):
		for m in MODE_ORDER:
			Q.replay(shots[k], m, false)
	var whole := {}
	var phase := {}
	for round_ in 2:
		var order := MODE_ORDER.duplicate()
		if round_ == 1:
			order.reverse()
		for shot in shots:
			for m in order:
				var r := Q.replay(shot, m, false)
				(whole.get_or_add(m, []) as Array).append(float(r["usec"]) / 1000.0)
				var per: Dictionary = phase.get_or_add(m, {})
				for name in r["phases"]:
					(per.get_or_add(name, []) as Array).append(float(r["phases"][name]) / 1000.0)
	var out: Array[String] = []
	out.append("**%s**（%d 次 × 2 轮）" % [sc, shots.size()])
	out.append("")
	out.append("| 模式 | 整次中位数 | 整次 P95 | 合计 | 相对 base |")
	out.append("|---|---|---|---|---|")
	var base_sum := _sum(whole["base"])
	for m in MODE_ORDER:
		out.append("| %s | %.3f | %.3f | %.1f | %.2f |" % [m, _pct(whole[m], 0.5), _pct(whole[m], 0.95), _sum(whole[m]), _sum(whole[m]) / maxf(0.001, base_sum)])
	out.append("")
	out.append("| 步骤 | " + " | ".join(MODE_ORDER.map(func(m: String) -> String: return m + " 中位 / P95")) + " |")
	out.append("|---|" + "---|".repeat(MODE_ORDER.size()))
	for name in Q.PHASES:
		var cells: Array[String] = []
		for m in MODE_ORDER:
			var xs: Array = (phase[m] as Dictionary).get(name, [])
			cells.append("%.3f / %.3f" % [_pct(xs, 0.5), _pct(xs, 0.95)])
		out.append("| %s%s | %s |" % [name, "（窗口）" if Q.WINDOWS.has(name) else "", " | ".join(cells)])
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
