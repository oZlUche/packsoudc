extends SceneTree
## MOD-508 独立对照：godot --headless --path . -s res://tools/mod_508_spread_frontier.gd -- --nodes=N --edge=A,B,D [--edge=...] --start=ID:DIST [--start=...]
##   [--pre=ID:DIST] [--inside=ID,ID] [--limit=K] [--real=SEED] [--off]
## --start 依次入队并写初值；--pre 只写初值不入队。--real 改测真实环图上的四处调用。
## 打印一行 M508 {...}：宿主距离、入参队列、独立账、差异、单列的预填点；坏参数退出 2。

const B := preload("res://core/run/mod_508/mod508_bench.gd")


func _init() -> void:
	var rows: Array = []
	var nodes := ""
	var d0 := {}
	var q0: Array = []
	var inside := {}
	var limit := -1
	var real := ""
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--edge="):
			var p := x.substr(7).split(",")
			ok = ok and p.size() == 3 and p[0].is_valid_int() and p[1].is_valid_int() and (p[2] == "0" or p[2] == "1")
			if ok:
				rows.append([int(p[0]), int(p[1]), p[2] == "1"])
		elif x.begins_with("--start=") or x.begins_with("--pre="):
			var kv := x.substr(x.find("=") + 1).split(":")
			ok = ok and kv.size() == 2 and kv[0].is_valid_int() and kv[1].is_valid_int()
			if ok:
				d0[int(kv[0])] = int(kv[1])
				if x.begins_with("--start="):
					q0.append(int(kv[0]))
		elif x.begins_with("--inside="):
			for v in x.substr(9).split(","):
				ok = ok and v.is_valid_int()
				inside[int(v)] = true
		elif x.begins_with("--limit="):
			ok = ok and x.substr(8).is_valid_int() and int(x.substr(8)) >= 0
			limit = int(x.substr(8))
		elif x.begins_with("--real="):
			real = x.substr(7)
			ok = ok and real.is_valid_int()
		elif x.begins_with("--nodes="):
			nodes = x.substr(8)
		elif x == "--off":
			raw = {Mod508Keys.KEY: false}
		else:
			ok = false
	if ok and real != "":
		print("M508 ", JSON.stringify(B.real(int(real))))
		quit(0)
		return
	if not ok or not nodes.is_valid_int() or int(nodes) < 1 or q0.is_empty():
		print("M508 bad_arg")
		quit(2)
		return
	var b := B.make(int(nodes), rows, raw)
	var h := b.host(d0, q0, inside, limit)
	var o := b.own(d0, q0, inside, limit)
	var gap: Variant = null
	if not o.is_empty():
		gap = B.gap(h.dist, o.dist)
	print("M508 ", JSON.stringify({"host": h.dist, "queue": h.queue, "same_obj": h.same_obj, "own": o.get("dist", null),
		"frozen": o.get("frozen", null), "gap": gap}))
	quit(0)
