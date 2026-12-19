extends SceneTree
## MOD-473 独立对照：godot --headless --path . -s res://tools/mod_473_variant_family.gd -- --id=ID [--off]
## 读真实道具库，按 id 问宿主家族与独立账；打印一行 M473 {...}。缺参数或多余参数退出 2。

const P := preload("res://core/run/mod_473/mod473_probe.gd")


func _init() -> void:
	var id := ""
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--id="):
			id = x.substr(5)
		elif x == "--off":
			raw = {Mod473Keys.KEY: false}
		else:
			ok = false
	if not ok or id == "":
		print("M473 bad_arg")
		quit(2)
		return
	var src := ItemDatabase.new()
	src.load_dir()
	var keys := src.all_ids()
	Ids.sort(keys)
	var p := P.new(raw)
	p.register_all(keys.map(func(k: StringName) -> ItemDef: return src.get_def(k)))
	var host := p.ask(id)
	var out := {"on": bool(p.cfg.on), "total": keys.size(), "host": host}
	if not p.rows.is_empty():
		var r: Dictionary = p.rows[0]
		out["root"] = r.root
		out["root_state"] = r.root_state
		out["not_in_ids"] = r.not_in_ids
		out["diff"] = p.first_diff()
	print("M473 ", JSON.stringify(out))
	quit(0)
