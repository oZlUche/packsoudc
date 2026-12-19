extends SceneTree
## MOD-521 独立对照：godot --headless --path . -s res://tools/mod_521_route_havens.gd -- --case=NAME [--off]
## NAME = basic / single / overlap / adjacent / exit_shop / exit_has / exit_full / quota / reuse_free / shared / blocked / no_shop（见 Mod521Bench.preset）。
## 打印一行 M521 {...}：宿主逐步（首选格、挪位、查找顺序、占位或跳过）、各路线可用的休息与购物点、锁定，宿主整段与逐步、独立账是否一致；坏参数退出 2。

const B := preload("res://core/run/mod_521/mod521_bench.gd")


func _init() -> void:
	var name := ""
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--case="):
			name = x.substr(7)
		elif x == "--off":
			raw = {Mod521Keys.KEY: false}
		else:
			ok = false
	var p := B.preset(name)
	if not ok or p.is_empty():
		print("M521 bad_arg")
		quit(2)
		return
	var b := B.make(p, raw)
	var hs := b.host_steps()
	var o := b.own()
	print("M521 ", JSON.stringify({"steps": hs.steps, "final": hs.final, "whole_same": b.host() == hs.final, "own": "off" if o.is_empty() else str(o == hs)}))
	quit(0)
