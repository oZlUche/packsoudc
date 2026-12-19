extends SceneTree
## MOD-497 独立对照：godot --headless --path . -s res://tools/mod_497_parallel_road.gd -- --nodes=N --edge=A,B,D,KIND,COST [--edge=...] --at=X --to=Y [--seen=Z] [--reload] [--off]
## D = 0 双向 / 1 单行（A → B）；KIND 空或 portal。打印一行 M497 {...}：宿主只读视图、新副本实走、独立账；坏参数退出 2。

const B := preload("res://core/run/mod_497/mod497_bench.gd")


func _init() -> void:
	var rows: Array = []
	var nums := {"nodes": "", "at": "", "to": ""}
	var seen: Array = []
	var reload := false
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--edge="):
			var p := x.substr(7).split(",")
			ok = ok and p.size() == 5 and p[0].is_valid_int() and p[1].is_valid_int() and (p[2] == "0" or p[2] == "1") \
				and (p[3] == "" or p[3] == "portal") and p[4].is_valid_int()
			if ok:
				rows.append([int(p[0]), int(p[1]), p[2] == "1", p[3], int(p[4])])
		elif x.begins_with("--seen="):
			ok = ok and x.substr(7).is_valid_int()
			seen.append(int(x.substr(7)))
		elif x == "--reload":
			reload = true
		elif x == "--off":
			raw = {Mod497Keys.KEY: false}
		elif x.begins_with("--") and x.contains("=") and nums.has(x.substr(2).split("=")[0]):
			var kv := x.substr(2).split("=")
			ok = ok and kv[1].is_valid_int()
			nums[kv[0]] = kv[1]
		else:
			ok = false
	if not ok or nums.values().has("") or int(nums.nodes) < 1:
		print("M497 bad_arg")
		quit(2)
		return
	var b := B.make(int(nums.nodes), rows, raw)
	var at := int(nums.at)
	var to := int(nums.to)
	var out := {"kept": b.rows.size(), "view": b.host_view(at, to), "walk": b.walk(at, to, seen), "own": b.own(at, to, seen)}
	if reload:
		out["reload"] = b.walk_reloaded(at, to)
	print("M497 ", JSON.stringify(out))
	quit(0)
