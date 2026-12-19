extends SceneTree
## MOD-507 独立对照：godot --headless --path . -s res://tools/mod_507_portal_restore.gd -- --nodes=N --edge=A,B,D,KIND,COST [--edge=...] [--times=K] [--warm] [--off]
## D = 0 双向 / 1 单行；KIND 空或 portal。在同一张图上跑 K 次（默认 1）run_without_portals，回调只读。
## 打印一行 M507 {...}：前后边次序、回调里的边次序与可达、旁路可达、版本差、序列化是否一致与首处走法变化；坏参数退出 2。

const B := preload("res://core/run/mod_507/mod507_bench.gd")


func _init() -> void:
	var rows: Array = []
	var nodes := ""
	var times := "1"
	var warm := false
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--edge="):
			var p := x.substr(7).split(",")
			ok = ok and p.size() == 5 and p[0].is_valid_int() and p[1].is_valid_int() and (p[2] == "0" or p[2] == "1") \
				and (p[3] == "" or p[3] == "portal") and p[4].is_valid_int()
			if ok:
				rows.append([int(p[0]), int(p[1]), p[2] == "1", p[3], int(p[4])])
		elif x.begins_with("--nodes="):
			nodes = x.substr(8)
		elif x.begins_with("--times="):
			times = x.substr(8)
		elif x == "--warm":
			warm = true
		elif x == "--off":
			raw = {Mod507Keys.KEY: false}
		else:
			ok = false
	if not ok or not nodes.is_valid_int() or int(nodes) < 1 or not times.is_valid_int() or int(times) < 1:
		print("M507 bad_arg")
		quit(2)
		return
	var b := B.make(int(nodes), rows, raw)
	if warm:
		b.graph.neighbors(1)
	var mv := b.moves()
	var first := {}
	var last := {}
	for i in int(times):
		last = b.validate()
		if i == 0:
			first = last
	print("M507 ", JSON.stringify({"before": first.before.order, "inside": first.inside.order, "inside_reach": first.inside.reach,
		"side_reach": b.side().reach, "after": last.after.order, "own_restored": b.own().get("restored", null),
		"version_delta": last.after.version - first.before.version, "same_json": last.after.json == first.before.json,
		"first_change": B.first_change(mv, b.moves())}))
	quit(0)
