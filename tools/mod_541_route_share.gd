extends SceneTree
## MOD-541 独立对照：godot --headless --path . -s res://tools/mod_541_route_share.gd -- (--small=NAME [--seed=N] | --real=SEED [--rings=N] | --scan=A-B [--rings=N]) [--off]
## NAME = base / remainder / zone_shared / share_absent / share_over / no_candidates / all_fixed / no_mix / dup（见 Mod541Bench.preset）。
## 打印一行 M541 {...}：逐路线候选与筛掉的点、保底、取整、余数补齐、分配袋、实落类型、挤掉的类型，这一步类型与随机数状态是否 = 宿主，
## 实图另有之后被哪一步改走与整图校验；--scan 汇总；坏参数退出 2。

const B := preload("res://core/run/mod_541/mod541_bench.gd")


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
			raw = {Mod541Keys.KEY: false}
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
		print("M541 bad_arg")
		quit(2)
		return
	if not scan.is_empty():
		var maps := 0
		var bad: Array = []
		var tot := {"put": 0, "lost": 0, "squeezed": 0, "skip": 0}
		var by_stage := {}
		for s in range(scan[0], scan[1] + 1):
			var sb := B.real_map(s, rings, raw)
			var sh := sb.host()
			if not sh.built:
				continue
			maps += 1
			var so := sb.own(sh)
			if so.is_empty():
				continue
			if not so.same_step or not sh.same:
				bad.append(s)
			tot.put += so.kept.total
			tot.lost += so.kept.lost.size()
			for r in so.rows:
				tot.squeezed += r.get("squeezed", []).size()
				if r.has("skip"):
					tot.skip += 1
			for k in so.kept.by_stage:
				by_stage[k] = int(by_stage.get(k, 0)) + int(so.kept.by_stage[k])
		print("M541 ", JSON.stringify({"scan": scan, "rings": rings, "maps": maps, "bad": bad, "tot": tot, "lost_by_stage": by_stage}))
		quit(0)
		return
	var b: Mod541Bench = B.small(B.preset(small, seed_), raw) if small != "" else B.real_map(real, rings, raw)
	var h := b.host()
	if h.has("built") and not h.built:
		print("M541 ", JSON.stringify({"built": false, "note": h.note}))
		quit(0)
		return
	var out := {}
	if b.real:
		out.same_real = h.same
		out.gen_fails = h.gen_fails
	var o := b.own(h)
	if o.is_empty():
		out.own = "off"
	else:
		out.rows = o.rows
		out.same_step = o.same_step
		out.draws = o.draws
		if b.real:
			out.kept = {"total": o.kept.total, "lost": o.kept.lost.size(), "by_stage": o.kept.by_stage}
	print("M541 ", JSON.stringify(out))
	quit(0)
