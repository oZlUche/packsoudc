extends SceneTree
## MOD-480 独立对照：godot --headless --path . -s res://tools/mod_480_event_ranges.gd -- --kind=steps|bracket|depth --min=N --max=N
##   [--steps=N] [--bracket=N]（不给 = 没接段位）[--band=N] [--eroded=N] [--off]
## 打印一行 M480 {...}：宿主 check / option_state、独立判定、副本 choose。参数不对退出 2。

const B := preload("res://core/run/mod_480/mod480_bench.gd")


func _init() -> void:
	var facts := {"steps": 0, "band": 0, "eroded": -1}
	var spec := {"kind": "", "min": 0, "max": -1}
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.trim_prefix("--").split("=", true, 1)
		var k: String = kv[0]
		if k == "off" and kv.size() == 1:
			raw = {Mod480Keys.KEY: false}
		elif kv.size() == 2 and k == "kind" and kv[1] in ["steps", "bracket", "depth"]:
			spec.kind = kv[1]
		elif kv.size() == 2 and k in ["min", "max"] and kv[1].is_valid_int():
			spec[k] = int(kv[1])
		elif kv.size() == 2 and k in ["steps", "bracket", "band", "eroded"] and kv[1].is_valid_int():
			facts[k] = int(kv[1])
		else:
			ok = false
	if not ok or spec.kind == "":
		print("M480 bad_arg")
		quit(2)
		return
	var b := B.make(facts, [spec], raw)
	print("M480 ", JSON.stringify({"host": b.host(), "own": b.own(), "choose": b.choose_copy(0)}))
	b = null
	quit(0)
