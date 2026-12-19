extends SceneTree
## MOD-489 独立对照：godot --headless --path . -s res://tools/mod_489_event_recipe_stock.gd -- --recipe=ID [--put=ID@board|ground[!],...] [--off]
## 放置项末尾带 ! 表示放后锁定。打印一行 M489 {...}：正支 / 退路资格与独立账；坏参数退出 2。

const B := preload("res://core/run/mod_489/mod489_bench.gd")


func _init() -> void:
	var recipe := ""
	var puts: Array = []
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--recipe="):
			recipe = x.substr(9)
		elif x.begins_with("--put="):
			for p in x.substr(6).split(",", false):
				var lock := String(p).ends_with("!")
				var kv := String(p).trim_suffix("!").split("@")
				if kv.size() != 2 or not (kv[1] in ["board", "ground"]):
					ok = false
				else:
					puts.append([kv[0], kv[1], lock])
		elif x == "--off":
			raw = {Mod489Keys.KEY: false}
		else:
			ok = false
	if not ok or recipe == "":
		print("M489 bad_arg")
		quit(2)
		return
	var b := B.make(StringName(recipe), raw)
	var refused: Array = []
	for p in puts:
		if b.run.items.get_def(StringName(p[0])) == null:
			refused.append(p[0])
			continue
		var inst := b.put(String(p[0]), String(p[1]))
		if inst == null:
			refused.append(p[0])
		elif bool(p[2]):
			inst.set_locked(true)
	print("M489 ", JSON.stringify({"host": b.host(), "own": b.own(), "refused": refused}))
	b.dispose()
	quit(0)
