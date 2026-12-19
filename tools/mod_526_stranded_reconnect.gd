extends SceneTree
## MOD-526 独立对照：godot --headless --path . -s res://tools/mod_526_stranded_reconnect.gd -- --kind=K --seed=N [--k=N] [--off]
## K = none / strand / full / join / pair / two / cut（见 Mod526Bench 开头）。真实生成器 sample(5)，第一次尝试的种子。
## 打印一行 M526 {...}：造出的情形、宿主每次连边尝试、独立账的起止孤点与岛、收留行、回接每轮、与宿主是否一致、最终校验；坏参数退出 2。

const B := preload("res://core/run/mod_526/mod526_bench.gd")


func _init() -> void:
	var kind := ""
	var seed_ := -1
	var k := 0
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--kind="):
			kind = x.substr(7)
		elif x.begins_with("--seed=") and x.substr(7).is_valid_int():
			seed_ = int(x.substr(7))
		elif x.begins_with("--k=") and x.substr(4).is_valid_int():
			k = int(x.substr(4))
		elif x == "--off":
			raw = {Mod526Keys.KEY: false}
		else:
			ok = false
	if not ok or not B.KINDS.has(kind) or seed_ < 0 or k < 0:
		print("M526 bad_arg")
		quit(2)
		return
	var b := B.make(kind, seed_, k, raw)
	var h := b.host()
	var o := b.own()
	var out := {"touched": h.touched, "attempts": h.attempts.map(func(a): return [a.phase, a.p, a.t, a.added]), "fails": h.fails}
	if o.is_empty():
		out.own = "off"
	elif o.has("start"):
		out.start = o.start
		out.rescue = o.rescue
		out.rounds = o.rounds.map(func(r): return [r.reached, r.lost, r.linked])
		out.end = o.end
		out.same = o.mismatch.is_empty() and o.left_attempts == 0 and o.edges == b.gen.post.edges and o.zone == b.gen.post.zone and o.reach_core == h.reach_core
	print("M526 ", JSON.stringify(out))
	quit(0)
