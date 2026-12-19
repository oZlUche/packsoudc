extends SceneTree
## MOD-481 独立对照：godot --headless --path . -s res://tools/mod_481_event_buff_match.gd -- --tag=T --map=ID [--meta] [--grant=a,b] [--remove=a] [--off]
## 通用样本：局外 m481_m1（t_a，--meta 时带入）；地图 m481_p1（t_a）、m481_p2（无标签）、m481_p3（t_b）。打印一行 M481 {...}；参数不对退出 2。

const B := preload("res://core/run/mod_481/mod481_bench.gd")


static func _def(id: String, meta: bool, tags: Array) -> RunBuffDef:
	var d := RunBuffDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.scope = RunBuffDef.Scope.META if meta else RunBuffDef.Scope.MAP
	var t: Array[StringName] = []
	for x in tags:
		t.append(StringName(x))
	d.tags = t
	return d


func _init() -> void:
	var tag := ""
	var buff := ""
	var meta: Array = []
	var grants: Array = []
	var removes: Array = []
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--tag="):
			tag = x.substr(6)
		elif x.begins_with("--map="):
			buff = x.substr(6)
		elif x == "--meta":
			meta = ["m481_m1"]
		elif x.begins_with("--grant="):
			grants = Array(x.substr(8).split(",", false))
		elif x.begins_with("--remove="):
			removes = Array(x.substr(9).split(",", false))
		elif x == "--off":
			raw = {Mod481Keys.KEY: false}
		else:
			ok = false
	if not ok or tag == "" or buff == "":
		print("M481 bad_arg")
		quit(2)
		return
	var defs := {}
	for d in [_def("m481_m1", true, ["t_a"]), _def("m481_p1", false, ["t_a"]), _def("m481_p2", false, []), _def("m481_p3", false, ["t_b"])]:
		defs[(d as RunBuffDef).id] = d
	var b := B.make(defs, meta, StringName(tag), StringName(buff), raw)
	for g in grants:
		b.grant(String(g))
	for r in removes:
		b.remove(String(r))
	print("M481 ", JSON.stringify({"host": b.host(), "own": b.own()}))
	b.dispose()
	quit(0)
