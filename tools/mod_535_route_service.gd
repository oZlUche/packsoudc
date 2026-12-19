extends SceneTree
## MOD-535 独立对照：godot --headless --path . -s res://tools/mod_535_route_service.gd -- (--small=NAME [--seed=N] | --real=SEED [--rings=N] | --scan=A-B [--rings=N]) [--off]
## NAME = shared_ok / shared_missing / retype_ok / retype_fail / danger_hi / danger_lo / danger_rest / no_supply / off_route（见 Mod535Bench.preset）。
## --real：真实生成器原样生成，再以同一图与随机数状态重跑记录版 assign；--scan：逐个种子扫，只列有反例或拒图的种子。
## 打印一行 M535 {...}：放下的出口与喘气处的去留、结论逐步变化、偏好未满足项、独立账推出的校验项与宿主校验；坏参数退出 2。

const B := preload("res://core/run/mod_535/mod535_bench.gd")


func _init() -> void:
	var small := ""
	var real := -1
	var scan := []
	var seed_ := 1
	var rings := 5
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			raw = {Mod535Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--small":
			small = kv[1]
		elif kv.size() == 2 and kv[0] == "--scan" and kv[1].split("-").size() == 2 and kv[1].split("-")[0].is_valid_int() and kv[1].split("-")[1].is_valid_int():
			scan = [int(kv[1].split("-")[0]), int(kv[1].split("-")[1])]
		elif kv.size() == 2 and kv[1].is_valid_int() and int(kv[1]) > 0 and ["--real", "--seed", "--rings"].has(kv[0]):
			match kv[0]:
				"--real":
					real = int(kv[1])
				"--seed":
					seed_ = int(kv[1])
				"--rings":
					rings = int(kv[1])
		else:
			ok = false
	var modes := int(small != "") + int(real > 0) + int(not scan.is_empty())
	if not ok or modes != 1 or (small != "" and B.preset(small, seed_).is_empty()) or (not scan.is_empty() and (scan[0] < 1 or scan[1] < scan[0])):
		print("M535 bad_arg")
		quit(2)
		return
	if not scan.is_empty():
		var hits: Array = []
		var n := 0
		for s in range(scan[0], scan[1] + 1):
			var sb := B.real_map(s, rings, raw)
			var sh := sb.host()
			if not sh.built:
				hits.append({"seed": s, "built": false})
				continue
			n += 1
			var so := sb.own(sh)
			if so.is_empty():
				continue
			var row := {"seed": s, "same": sh.same, "gen": sh.gen_fails, "pref": so.pref, "pass": so.pass, "match": so.final.expect == B.host_codes(sh.fails)}
			if not so.pref.is_empty() or not sh.gen_fails.is_empty() or not sh.same or not row.match:
				hits.append(row)
		print("M535 ", JSON.stringify({"scan": scan, "rings": rings, "built": n, "hits": hits}))
		quit(0)
		return
	var b: Mod535Bench = B.small(B.preset(small, seed_), raw) if small != "" else B.real_map(real, rings, raw)
	var h := b.host()
	if h.has("built") and not h.built:
		print("M535 ", JSON.stringify({"built": false, "note": h.note}))
		quit(0)
		return
	var o := b.own(h)
	var out := {"fails": h.fails}
	if b.real:
		out.same = h.same
		out.gen_fails = h.gen_fails
	if o.is_empty():
		out.own = "off"
	else:
		out.placed = o.placed
		out.turns = o.turns
		out.pref = o.pref
		out.expect = o.final.expect
		out.match = o.final.expect == B.host_codes(h.fails)
		out.routes = o.final.routes
		out.pairs = o.final.pairs
	print("M535 ", JSON.stringify(out))
	quit(0)
