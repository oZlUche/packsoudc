extends SceneTree
## MOD-488 独立对照：godot --headless --path . -s res://tools/mod_488_event_owned_sources.gd -- --ids=m488_u1[,m488_u2] --put=ID@来源[,ID@来源] [--no-meta] [--off]
## 来源：warehouse / meta_board / pending / market / run_board / run_ground。打印一行 M488 {...}；坏参数退出 2。

const B := preload("res://core/run/mod_488/mod488_bench.gd")
const WHERE := ["warehouse", "meta_board", "pending", "market", "run_board", "run_ground"]


func _init() -> void:
	var ids: Array = []
	var puts: Array = []
	var raw := {}
	var with_meta := true
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--ids="):
			ids = Array(x.substr(6).split(",", false))
		elif x.begins_with("--put="):
			for p in x.substr(6).split(",", false):
				var kv := String(p).split("@")
				if kv.size() != 2 or not WHERE.has(kv[1]):
					ok = false
				else:
					puts.append([kv[0], kv[1]])
		elif x == "--no-meta":
			with_meta = false
		elif x == "--off":
			raw = {Mod488Keys.KEY: false}
		else:
			ok = false
	if not ok or ids.is_empty() or (not with_meta and puts.any(func(p: Array) -> bool: return B.META_SRC.has(p[1]))):
		print("M488 bad_arg")
		quit(2)
		return
	var b := B.make(ids, raw, with_meta)
	for p in puts:
		b.put(String(p[0]), String(p[1]))
	print("M488 ", JSON.stringify({"host": b.host(), "own": b.own(), "refused": b.refused}))
	b.dispose()
	quit(0)
