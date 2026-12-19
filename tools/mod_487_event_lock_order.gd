extends SceneTree
## MOD-487 独立对照：godot --headless --path . -s res://tools/mod_487_event_lock_order.gd -- --spec=JSON [--off]
## JSON 形如 {"c": [["a", false, "need A"]], "o": [["x", "no X"]]}（null 为空槽）。打印一行 M487 {...}：option_state、独立判定、副本 choose。坏参数退出 2。

const B := preload("res://core/run/mod_487/mod487_bench.gd")


func _init() -> void:
	var spec: Variant = null
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--spec="):
			spec = JSON.parse_string(x.substr(7))
		elif x == "--off":
			raw = {Mod487Keys.KEY: false}
		else:
			ok = false
	if not ok or not (spec is Dictionary):
		print("M487 bad_arg")
		quit(2)
		return
	var b := B.make(spec, raw)
	print("M487 ", JSON.stringify({"state": b.state(0), "own": b.own(), "choose": b.choose_copy(0)}))
	b = null
	quit(0)
