extends SceneTree
## MOD-494 独立对照：godot --headless --path . -s res://tools/mod_494_facility_threshold.gd -- --facility=ID --level=N [--market=K] [--smithy=K] [--no-meta] [--off]
## 打印一行 M494 {...}：option_state、两间铺子的派生级与独立账；坏参数退出 2。

const B := preload("res://core/run/mod_494/mod494_bench.gd")


func _init() -> void:
	var fac := "?"
	var lv := ""
	var techs := {}
	var raw := {}
	var with_meta := true
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--facility="):
			fac = x.substr(11)
		elif x.begins_with("--level="):
			lv = x.substr(8)
		elif x.begins_with("--market=") or x.begins_with("--smithy="):
			var kv := x.substr(2).split("=")
			ok = ok and kv[1].is_valid_int()
			techs[kv[0]] = int(kv[1])
		elif x == "--no-meta":
			with_meta = false
		elif x == "--off":
			raw = {Mod494Keys.KEY: false}
		else:
			ok = false
	if not ok or fac == "?" or not lv.is_valid_int() or (not with_meta and not techs.is_empty()):
		print("M494 bad_arg")
		quit(2)
		return
	var b := B.make(StringName(fac), int(lv), raw, with_meta)
	for k in techs:
		b.set_tech(k, techs[k])
	print("M494 ", JSON.stringify({"host": b.host(), "own": b.own(), "max": [(b.defs[0] as TechDef).max_level(), (b.defs[1] as TechDef).max_level()]}))
	quit(0)
