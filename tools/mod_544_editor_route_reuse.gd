extends SceneTree
## MOD-544 独立对照：godot --headless --path . -s res://tools/mod_544_editor_route_reuse.gd -- --map=(hand|gen) --kind=(entry|middle|shared|gate) [--slot=(same|other)] [--link] [--clear] [--seed=N] [--off]
## 在临时场景里打开编辑器（只在这个工具与测试里加载），删点、在原槽位或别的槽位添点、可选接回原邻居与清路线，
## 打印一行 M544 {...}：删掉的点与新点号、选择状态、每步的路线引用（原点 / 已删 / 同号新点）、逐段合法性、上色段、出生点、区门与两类校验；坏参数退出 2。

const T := preload("res://tests/authoring/test_mod_544_editor_route.gd")
const A := preload("res://core/run/mod_544/mod544_audit.gd")

var _args := {}
var _ok := true


func _init() -> void:
	_args = {"map": "", "kind": "", "slot": "same", "link": false, "clear": false, "seed": 0, "off": false}
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--link" or x == "--clear" or x == "--off":
			_args[x.substr(2)] = true
		elif kv.size() == 2 and kv[0] == "--map" and ["hand", "gen"].has(kv[1]):
			_args.map = kv[1]
		elif kv.size() == 2 and kv[0] == "--kind" and ["entry", "middle", "shared", "gate"].has(kv[1]):
			_args.kind = kv[1]
		elif kv.size() == 2 and kv[0] == "--slot" and ["same", "other"].has(kv[1]):
			_args.slot = kv[1]
		elif kv.size() == 2 and kv[0] == "--seed" and kv[1].is_valid_int() and int(kv[1]) > 0:
			_args.seed = int(kv[1])
		else:
			_ok = false
	if _args.map == "" or _args.kind == "":
		_ok = false


func _process(_delta: float) -> bool:
	if not _ok:
		print("M544 bad_arg")
		quit(2)
		return true
	if bool(_args.off) and not bool(Mod544Keys.resolve({Mod544Keys.KEY: false}).on):
		print("M544 ", JSON.stringify({"own": "off"}))
		quit(0)
		return true
	var r: Dictionary = T.scenario(root, "hand" if _args.map == "hand" else "gen", _args.kind, _args.slot, _args.link, _args.clear, _args.seed)
	print("M544 ", JSON.stringify(_brief(r)))
	quit(0)
	return true


func _brief(r: Dictionary) -> Dictionary:
	if r.has("none"):
		return {"none": true}
	var out := {"x": r.x, "new_id": r.new_id, "slot": r.slot, "sel": [r.sel_before, r.sel_after_delete, r.sel_after_add]}
	for k in ["before", "deleted", "cleared", "added", "linked"]:
		if r.has(k):
			var a: Dictionary = r[k]
			out[k] = {"routes": a.routes.map(func(x): return {"stale": x.stale, "legs": x.legs.filter(func(l): return l[2] != "ok" or l[3]), "legal": x.legal, "entry": x.entry, "through_new": x.through_new}),
				"zones": a.zones, "blocking": a.blocking, "advisory": a.advisory}
	return out
