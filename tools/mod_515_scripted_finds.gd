extends SceneTree
## MOD-515 独立对照：godot --headless --path . -s res://tools/mod_515_scripted_finds.gd -- --rows=SPEC --seed=N [--times=K] [--fixed] [--detached] [--off]
## SPEC 用 | 分行、, 分件；P0 P1 P2 指台架挑的三件普通道具，别的字样原样当编号（认不得的会被丢）；行写 _ 表示空行，写 ~ 表示不是数组的一行。
## 打印一行 M515 {...}：每次的独立账判定、宿主收获、对照会话收获、新入盒、节点次数、随机数是否只耗遭遇一下；坏参数退出 2。

const B := preload("res://core/run/mod_515/mod515_bench.gd")


func _init() -> void:
	var spec := ""
	var seed_s := ""
	var times := "4"
	var fixed := false
	var det := false
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--rows="):
			spec = x.substr(7)
		elif x.begins_with("--seed="):
			seed_s = x.substr(7)
		elif x.begins_with("--times="):
			times = x.substr(8)
		elif x == "--fixed":
			fixed = true
		elif x == "--detached":
			det = true
		elif x == "--off":
			raw = {Mod515Keys.KEY: false}
		else:
			ok = false
	if not ok or spec == "" or not seed_s.is_valid_int() or not times.is_valid_int() or int(times) < 1:
		print("M515 bad_arg")
		quit(2)
		return
	var p := B.make(null, 1).pick
	var rows: Array = []
	for line in spec.split("|"):
		if line == "~":
			rows.append(String(p[0]))
		elif line == "_":
			rows.append([])
		else:
			rows.append(Array(line.split(",")).map(func(w: String) -> String: return String(p[int(w.substr(1))]) if w in ["P0", "P1", "P2"] else w))
	var b := B.make(rows, int(seed_s), det, [String(p[2])] if fixed else [], raw)
	var out: Array = []
	for i in int(times):
		var o := b.own(b.s.searches_done)
		var want := b.ref_after_roll()
		var h := b.step()
		b.sync_ref()
		out.append({"k": h.k, "own": o.get("mode", "-"), "ret": h.ret, "plain": h.plain_ret, "new": h.last_new, "node": h.node_searches,
			"only_roll": h.state == want, "empty": h.empty})
	print("M515 ", JSON.stringify({"pick": p, "steps": out}))
	quit(0)
