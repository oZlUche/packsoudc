extends SceneTree
## MOD-530 独立对照：godot --headless --path . -s res://tools/mod_530_zone_content.gd -- (--small=NAME [--seed=N] | --real=SEED [--rings=N]) [--off]
## NAME = normal / gate_route / gate_dup / gate_out / fixed / overflow / empty / adjacent（见 Mod530Bench.preset）；--real 用真实生成器拓扑完整跑类型分配。
## 打印一行 M530 {...}：逐区候选顺序、滤掉原因、实际锁定、缺额，类型与锁定是否 = 独立账，实图的后续改型与每区最终数，最终校验；坏参数退出 2。

const B := preload("res://core/run/mod_530/mod530_bench.gd")


func _init() -> void:
	var small := ""
	var real := -1
	var seed_ := 3
	var rings := 5
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			raw = {Mod530Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--small":
			small = kv[1]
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
	var b: Mod530Bench = null
	if ok and small != "" and real < 0 and not B.preset(small, seed_).is_empty():
		b = B.small(B.preset(small, seed_), raw)
	elif ok and small == "" and real > 0:
		b = B.real_map(real, rings, raw)
	if b == null:
		print("M530 bad_arg")
		quit(2)
		return
	var h := b.host()
	if h.has("built") and not h.built:
		print("M530 ", JSON.stringify({"built": false, "note": h.note}))
		quit(0)
		return
	var o := b.own()
	var out := {"fails": h.fails}
	if o.is_empty():
		out.own = "off"
	else:
		out.rows = o.rows.map(func(r):
			var keep := {}
			for k in ["zone", "members", "gates", "skip", "elite_pool", "elite_dropped", "elites", "search_pool", "search", "short", "outside"]:
				if r.has(k):
					keep[k] = r[k]
			return keep)
		out.same = o.types == h.types and o.fixed == h.fixed
		if b.real:
			out.after = b.after(o, h)
			out.gen_fails = h.gen_fails
	print("M530 ", JSON.stringify(out))
	quit(0)
