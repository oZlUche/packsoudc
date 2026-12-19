extends SceneTree
## MOD-545 独立对照：godot --headless --path . -s res://tools/mod_545_shared_exit_detour.gd -- (--hand=NAME | --seed=N [--rings=R] | --scan=A-B [--rings=R]) [--off] [--nav=res://缺失路径]
## NAME 见 Mod545Hand.NAMES。--seed：真实生成器原样 generate；--scan：逐个种子扫，汇总每对路线的标注缺口、实际可达与额外步数。
## 打印一行 M545 {...}；坏参数退出 2。

const D := preload("res://core/run/mod_545/mod545_detour.gd")
const H := preload("res://core/run/mod_545/mod545_hand.gd")


func _init() -> void:
	var hand := ""
	var seed_ := -1
	var scan := []
	var rings := 5
	var raw := {}
	var nav := D.NAV_PATH
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			raw = {Mod545Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--hand":
			hand = kv[1]
		elif kv.size() == 2 and kv[0] == "--nav":
			nav = kv[1]
		elif kv.size() == 2 and kv[0] == "--scan" and kv[1].split("-").size() == 2 and kv[1].split("-")[0].is_valid_int() and kv[1].split("-")[1].is_valid_int():
			scan = [int(kv[1].split("-")[0]), int(kv[1].split("-")[1])]
		elif kv.size() == 2 and kv[1].is_valid_int() and int(kv[1]) > 0 and ["--seed", "--rings"].has(kv[0]):
			if kv[0] == "--seed":
				seed_ = int(kv[1])
			else:
				rings = int(kv[1])
		else:
			ok = false
	var modes := int(hand != "") + int(seed_ > 0) + int(not scan.is_empty())
	if not ok or modes != 1 or (hand != "" and not H.NAMES.has(hand)) or (not scan.is_empty() and (scan[0] < 1 or scan[1] < scan[0])):
		print("M545 bad_arg")
		quit(2)
		return
	if not scan.is_empty():
		var rows: Array = []
		var sum := {"maps": 0, "pairs": 0, "label_gap": 0, "reach_gap": 0, "label_gap_reach_ok": 0, "bad": 0, "extra": {}}
		for s in range(scan[0], scan[1] + 1):
			var m := D.real_map(s, rings)
			if m.graph == null:
				rows.append({"seed": s, "built": false})
				continue
			var r := D.read(m.graph, m.band, raw, nav)
			if r.own != "on":
				print("M545 ", JSON.stringify(r))
				quit(0)
				return
			sum.maps += 1
			sum.bad += (r.check.get("bad", []) as Array).size()
			for p in r.pairs:
				sum.pairs += 1
				sum.label_gap += int(p.label_gap)
				sum.reach_gap += int(p.reach_gap)
				if p.label_gap and not p.reach_gap:
					sum.label_gap_reach_ok += 1
				var k := str(p.extra)
				sum.extra[k] = int(sum.extra.get(k, 0)) + 1
				if p.label_gap or p.reach_gap:
					rows.append({"seed": s, "pair": p.pair, "first": p.first, "near_a": p.near_a, "near_b": p.near_b, "best": p.best, "extra": p.extra, "label": p.label, "reason": p.reason})
		print("M545 ", JSON.stringify({"scan": scan, "rings": rings, "sum": sum, "rows": rows}))
		quit(0)
		return
	var m2 := H.build(hand) if hand != "" else D.real_map(seed_, rings)
	if m2.graph == null:
		print("M545 ", JSON.stringify({"seed": seed_, "built": false}))
		quit(0)
		return
	var out := D.read(m2.graph, m2.band, raw, nav)
	if m2.has("attempts"):
		out.attempts = m2.attempts
	print("M545 ", JSON.stringify(out))
	quit(0)
