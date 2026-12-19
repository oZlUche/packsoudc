extends SceneTree
## MOD-552 独立对照：godot --headless --path . -s res://tools/mod_552_map_path_preview.gd -- --case=NAME [--off]
## NAME 见测试里的 cases()：pricey_neighbor / zero_cost / same_price / oneway_back / unvisited_mid / unreachable / here / heavy_free。
## 原地图界面脚本只读算路（不进场景树、无弹窗），独立枚举只穿走过的点的简单路径，副本实走；打印一行 M552 {...}；坏参数退出 2。

const T := preload("res://tests/ui/test_mod_552_map_path_preview.gd")


func _init() -> void:
	var name := ""
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			raw = {Mod552Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--case" and T.cases().has(kv[1]):
			name = kv[1]
		else:
			ok = false
	if not ok or name == "":
		print("M552 bad_arg")
		quit(2)
		return
	var r := T.probe(name, raw)
	r.case = name
	print("M552 ", JSON.stringify(r))
	quit(0)
