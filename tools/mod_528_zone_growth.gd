extends SceneTree
## MOD-528 独立对照：godot --headless --path . -s res://tools/mod_528_zone_growth.gd -- --seed=N [--rings=N] [--soft=N] [--min=N] [--off]
## 真实生成器 RingMapConfig.sample(rings)（默认 5），第一次尝试的种子；--soft 设区块软上限，--min 设最小规模。
## 打印一行 M528 {...}：独立账每次生长（片、轮、成员数 / 上限、停因、占到的点）、抢占点、收尾、宿主区块表、是否一致、最终校验；坏参数退出 2。

const B := preload("res://core/run/mod_528/mod528_bench.gd")


func _init() -> void:
	var seed_ := -1
	var o := {}
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			raw = {Mod528Keys.KEY: false}
		elif kv.size() == 2 and kv[1].is_valid_int() and int(kv[1]) > 0 and ["--seed", "--rings", "--soft", "--min"].has(kv[0]):
			match kv[0]:
				"--seed":
					seed_ = int(kv[1])
				"--rings":
					o.rings = int(kv[1])
				"--soft":
					o.soft_cap = int(kv[1])
				"--min":
					o.min_size = int(kv[1])
		else:
			ok = false
	if not ok or seed_ < 0:
		print("M528 bad_arg")
		quit(2)
		return
	var b := B.make(seed_, o, raw)
	var h := b.host()
	var ow := b.own()
	var out := {"built": h.built, "zones": h.zones, "fails": h.fails}
	if ow.is_empty():
		out.own = "off"
	else:
		out.rows = ow.rows.map(func(r): return [r.head, r.from, r.size, r.cap, r.why, r.claimed])
		out.contested = ow.contested
		out.finalize = ow.finalize
		out.same = B.trim(ow.rows) == h.grows and ow.zones == h.zones and ow.mismatch.is_empty()
	print("M528 ", JSON.stringify(out))
	quit(0)
