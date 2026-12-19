extends SceneTree
## MOD-495 独立对照：godot --headless --path . -s res://tools/mod_495_entrust_access.gd -- --type=T [--resolved=T] [--fee=N] [--close=D] [--step=N]
##   [--put=N] [--seal] [--pause=safe|countdown] [--off]
## --close=D：关门时刻 = 现在剩的步数 − D（0 = 恰好关门，1 = 前一步）。打印一行 M495 {...}：两项 option_state、钩子、独立账与查询前后快照；坏参数退出 2。

const B := preload("res://core/run/mod_495/mod495_bench.gd")


func _init() -> void:
	var type := ""
	var resolved := ""
	var nums := {"fee": "0", "close": "", "step": "0", "put": "0"}
	var do_seal := false
	var pauses: Array = []
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--type="):
			type = x.substr(7)
		elif x.begins_with("--resolved="):
			resolved = x.substr(11)
		elif x.begins_with("--pause="):
			var m := x.substr(8)
			ok = ok and (m == "safe" or m == "countdown")
			pauses.append(m)
		elif x == "--seal":
			do_seal = true
		elif x == "--off":
			raw = {Mod495Keys.KEY: false}
		elif x.begins_with("--") and x.contains("=") and nums.has(x.substr(2).split("=")[0]):
			var kv := x.substr(2).split("=")
			ok = ok and kv[1].is_valid_int() and int(kv[1]) >= 0
			nums[kv[0]] = kv[1]
		else:
			ok = false
	if not ok or type == "":
		print("M495 bad_arg")
		quit(2)
		return
	var b := B.make(raw)
	var closes := -1
	if nums.close != "":
		closes = b.left() - int(nums.close)
	b.shape(type, resolved, int(nums.fee), closes)
	b.put(int(nums.put))
	if do_seal:
		b.seal()
	for m in pauses:
		b.pause(m, true)
	if int(nums.step) > 0:
		b.step(int(nums.step))
	var before := b.snap()
	var h := b.host()
	print("M495 ", JSON.stringify({"host": h, "own": b.own(), "left": b.left(), "area": b.area(),
		"same": b.snap() == before, "snap": before}))
	b.dispose()
	quit(0)
