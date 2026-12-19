extends SceneTree
## MOD-511 独立对照：godot --headless --path . -s res://tools/mod_511_route_blend.gd -- --node=ID [--off]  （台架图见测试 EDGES / ROUTES）
##   或 --real=SEED（真实环图上比 near_style）。打印一行 M511 {...}：宿主最近风格与权重、独立账、份额与总量；坏参数退出 2。

const B := preload("res://core/run/mod_511/mod511_bench.gd")
const T := preload("res://tests/run/test_mod_511_route_blend.gd")


func _init() -> void:
	var node := ""
	var real := ""
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--node="):
			node = x.substr(7)
		elif x.begins_with("--real="):
			real = x.substr(7)
		elif x == "--off":
			raw = {Mod511Keys.KEY: false}
		else:
			ok = false
	if ok and real.is_valid_int() and node == "":
		print("M511 ", JSON.stringify(B.real(int(real))))
		quit(0)
		return
	if not ok or not node.is_valid_int() or int(node) < 1 or int(node) > 22 or real != "":
		print("M511 bad_arg")
		quit(2)
		return
	var b := B.make(22, T.EDGES, T.ROUTES, T.STYLES, T.RING, raw)
	var h := b.host(int(node))
	print("M511 ", JSON.stringify({"host": h, "own": b.own_style(int(node)), "shares": B.shares(h.weights)}))
	quit(0)
