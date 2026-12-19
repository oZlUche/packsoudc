extends SceneTree
## MOD-472 独立对照：godot --headless --path . -s res://tools/mod_472_recipe_choice.gd -- --a=ID --b=ID [--off]
## 读真实配方目录，问一次宿主与独立索引；打印一行 M472 {...}。缺参数或多余参数退出 2。

const P := preload("res://core/run/mod_472/mod472_probe.gd")


func _init() -> void:
	var a := ""
	var b := ""
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--a="):
			a = x.substr(4)
		elif x.begins_with("--b="):
			b = x.substr(4)
		elif x == "--off":
			raw = {Mod472Keys.KEY: false}
		else:
			ok = false
	if not ok or a == "" or b == "":
		print("M472 bad_arg")
		quit(2)
		return
	var p := P.new(RecipeDef.load_all(), raw)
	var got := p.ask(StringName(a), StringName(b))
	var out := {"on": bool(p.cfg.on), "total": p.recipes.size(), "host": got, "rows": p.rows.size()}
	if p.ix != null:
		out["own"] = p.ix.pick(StringName(a), StringName(b))
		out["shadowed"] = p.ix.shadowed()
		out["diff"] = p.first_diff()
	print("M472 ", JSON.stringify(out))
	quit(0)
