extends SceneTree
## MOD-534 独立对照：godot --headless --path . -s res://tools/mod_534_tangential_breaks.gd -- (--small=NAME [--seed=N] | --real=SEED [--rings=N] | --scan=A-B [--rings=N]) [--off]
## NAME = half / p0 / p1 / protected / radial_only / bridge / pair_one / pair_two / oneway（见 Mod534Bench.preset）。
## 打印一行 M534 {...}：抽了几次、抽中清单、受保护跳过的边、逐条断边或接回（接回的位置）、边序与随机数状态是否 = 宿主、各入口前后可达；
## 实图另有整图校验；--scan 汇总一致性、接回数与入口可达变化；坏参数退出 2。

const B := preload("res://core/run/mod_534/mod534_bench.gd")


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
			raw = {Mod534Keys.KEY: false}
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
		print("M534 bad_arg")
		quit(2)
		return
	if not scan.is_empty():
		var n := 0
		var bad: Array = []
		var back_seeds: Array = []
		var reach_seeds: Array = []
		var tot := {"draws": 0, "doomed": 0, "cut": 0, "back": 0, "entry_shrink": 0, "one_way": 0, "gen_reachable": 0}
		for s in range(scan[0], scan[1] + 1):
			var sb := B.real_map(s, rings, raw)
			var sh := sb.host()
			if not sh.has("before"):
				continue
			n += 1
			var so := sb.own(sh)
			if so.is_empty():
				continue
			if so.after != sh.after or so.state != sh.s1:
				bad.append(s)
			tot.draws += so.draws
			tot.doomed += so.doomed.size()
			for l in so.log:
				tot[l[2]] += 1
			if so.log.any(func(l): return l[2] == "back") and back_seeds.size() < 5:
				back_seeds.append(s)
			tot.one_way += so.one_way.size()
			if so.entries.any(func(x): return x.after < x.before or (x.goals_before and not x.goals_after)):
				tot.entry_shrink += 1
			if sh.get("gen_fails", {}).has(&"reachable"):
				tot.gen_reachable += 1
				reach_seeds.append(s)
		print("M534 ", JSON.stringify({"scan": scan, "rings": rings, "maps": n, "bad": bad, "tot": tot, "back_seeds": back_seeds, "reach_seeds": reach_seeds}))
		quit(0)
		return
	var b: Mod534Bench = B.small(B.preset(small, seed_), raw) if small != "" else B.real_map(real, rings, raw)
	var h := b.host()
	if not h.has("before"):
		print("M534 ", JSON.stringify({"built": false, "note": h.note}))
		quit(0)
		return
	var out := {}
	if b.real:
		out.gen_fails = h.get("gen_fails", {})
	var o := b.own(h)
	if o.is_empty():
		out.own = "off"
		out.after_size = h.after.size()
	else:
		out.draws = o.draws
		out.doomed = o.doomed
		out.protected = o.protected
		out.log = o.log
		out.same_edges = o.after == h.after
		out.same_state = o.state == h.s1
		out.entries = o.entries
		out.one_way = o.one_way
		out.edges = [h.before.size(), h.after.size()]
	print("M534 ", JSON.stringify(out))
	quit(0)
