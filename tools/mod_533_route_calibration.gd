extends SceneTree
## MOD-533 独立对照：godot --headless --path . -s res://tools/mod_533_route_calibration.gd -- (--small=NAME | --real=SEED [--rings=N] | --scan=A-B [--rings=N]) [--off]
## NAME = base / locked / zone / shared / no_elite / quota / adjacent / min_share / tie / tiny / rounds / one_route / danger（见 Mod533Bench.preset）。
## 打印一行 M533 {...}：每轮基准分、试换个数、胜出节点（含同分）、停止原因、校准后余下的违规量，宿主与独立账逐轮是否一致与首个差异，
## 以及校验；实图另有重跑 = 真实生成与整图校验。--scan 汇总停止原因与不一致；坏参数退出 2。

const B := preload("res://core/run/mod_533/mod533_bench.gd")


func _init() -> void:
	var small := ""
	var real := -1
	var scan := []
	var rings := 5
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			raw = {Mod533Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--small":
			small = kv[1]
		elif kv.size() == 2 and kv[0] == "--scan" and kv[1].split("-").size() == 2 and kv[1].split("-")[0].is_valid_int() and kv[1].split("-")[1].is_valid_int():
			scan = [int(kv[1].split("-")[0]), int(kv[1].split("-")[1])]
		elif kv.size() == 2 and kv[1].is_valid_int() and int(kv[1]) > 0 and ["--real", "--rings"].has(kv[0]):
			if kv[0] == "--real":
				real = int(kv[1])
			else:
				rings = int(kv[1])
		else:
			ok = false
	var modes := int(small != "") + int(real > 0) + int(not scan.is_empty())
	if not ok or modes != 1 or (small != "" and B.preset(small).is_empty()) or (not scan.is_empty() and (scan[0] < 1 or scan[1] < scan[0])):
		print("M533 bad_arg")
		quit(2)
		return
	if not scan.is_empty():
		var stops := {}
		var bad: Array = []
		var rounds_max := 0
		var resid_pass := 0
		var built := 0
		var drift := 0.0
		for s in range(scan[0], scan[1] + 1):
			var sb := B.real_map(s, rings, raw)
			var sh := sb.host()
			if not sh.built:
				continue
			built += 1
			var so := sb.own()
			if so.is_empty():
				continue
			var hr := sb.host_rounds()
			var cmp := sb.compare(so, hr)
			drift = maxf(drift, cmp.drift)
			stops[hr.stop] = int(stops.get(hr.stop, 0)) + 1
			rounds_max = maxi(rounds_max, hr.rounds.size())
			if float(so.residual) > B.EPS and sh.gen_fails.is_empty():
				resid_pass += 1
			if not cmp.same or not sh.same:
				bad.append({"seed": s, "first": cmp.first, "same": sh.same})
		print("M533 ", JSON.stringify({"scan": scan, "rings": rings, "built": built, "stops": stops, "rounds_max": rounds_max,
			"residual_but_pass": resid_pass, "bad": bad, "drift": drift}))
		quit(0)
		return
	var b: Mod533Bench = B.small(B.preset(small), raw) if small != "" else B.real_map(real, rings, raw)
	var h := b.host()
	if h.has("built") and not h.built:
		print("M533 ", JSON.stringify({"built": false, "note": h.note}))
		quit(0)
		return
	var out := {"fails": h.fails}
	if b.real:
		out.same_real = h.same
		out.gen_fails = h.gen_fails
	var o := b.own()
	if o.is_empty():
		out.own = "off"
	else:
		var hr := b.host_rounds()
		var cmp := b.compare(o, hr)
		out.stop = hr.stop
		out.rounds = o.rounds.map(func(r): return {"base": snappedf(r.base, 0.0001), "trials": r.trials.size(), "pick": r.pick, "ties": r.get("ties", []).size(), "below": r.below})
		out.residual = null
		if o.residual != null:
			out.residual = snappedf(o.residual, 0.0001)
		out.same = cmp.same
		out.first_diff = cmp.first
		out.drift = cmp.drift
	print("M533 ", JSON.stringify(out))
	quit(0)
