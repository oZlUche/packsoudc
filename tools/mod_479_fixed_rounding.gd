extends SceneTree
## MOD-479 独立对照：godot --headless --path . -s res://tools/mod_479_fixed_rounding.gd -- --op=mul|div|to_int|from_percent --a=N [--b=N] [--off]
## 或 --axis=stamina_cost：打印连乘轴逐层宿主值与末端取整精确值。打印一行 M479 {...}；参数不对退出 2。

const C := preload("res://core/run/mod_479/mod479_chain.gd")


func _init() -> void:
	var op := ""
	var a := ""
	var b := "0"
	var axis := ""
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--op="):
			op = x.substr(5)
		elif x.begins_with("--a="):
			a = x.substr(4)
		elif x.begins_with("--b="):
			b = x.substr(4)
		elif x.begins_with("--axis="):
			axis = x.substr(7)
		elif x == "--off":
			raw = {Mod479Keys.KEY: false}
		else:
			ok = false
	if ok and axis != "":
		if not StatAxes.is_compound(StringName(axis)):
			print("M479 bad_arg not_compound")
			quit(2)
			return
		print("M479 ", JSON.stringify({"axis": axis, "pos": C.compound_table(StringName(axis), 0, 9), "neg": C.compound_table(StringName(axis), -7, -1)}))
		quit(0)
		return
	if not ok or not (op in ["mul", "div", "to_int", "from_percent"]) or not a.is_valid_int() or not b.is_valid_int():
		print("M479 bad_arg")
		quit(2)
		return
	var c := C.new(raw)
	var host := c.ask(op, int(a), int(b))
	print("M479 ", JSON.stringify({"on": bool(c.cfg.on), "host": host, "row": c.rows[0] if not c.rows.is_empty() else {}}))
	quit(0)
