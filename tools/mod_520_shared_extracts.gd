extends SceneTree
## MOD-520 独立对照：godot --headless --path . -s res://tools/mod_520_shared_extracts.gd -- --case=NAME [--seed=N] [--off]
## NAME = share / ring3 / one_side / one_link / gap3 / gap4 / tie / empty / bands2 / unlocked（手搭小环图，见 Mod520Bench.preset）。
## 打印一行 M520 {...}：宿主整段的出口、锁定、环间数与新增数，宿主逐步与独立账的每对明细、两者是否一致；坏参数退出 2。

const B := preload("res://core/run/mod_520/mod520_bench.gd")


func _init() -> void:
	var name := ""
	var seed_ := 1
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--case="):
			name = x.substr(7)
		elif x.begins_with("--seed=") and x.substr(7).is_valid_int():
			seed_ = int(x.substr(7))
		elif x == "--off":
			raw = {Mod520Keys.KEY: false}
		else:
			ok = false
	var p := B.preset(name, seed_)
	if not ok or p.is_empty():
		print("M520 bad_arg")
		quit(2)
		return
	var b := B.make(p, raw)
	var hs := b.host_steps()
	var o := b.own()
	print("M520 ", JSON.stringify({"host": b.host(), "steps": hs.steps, "own": o, "same": o.is_empty() or B.trim(o) == hs}))
	quit(0)
