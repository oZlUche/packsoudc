## MOD-513：预设地图文件（MapPreset.save / load_graph）的真实文件边界。只在系统临时目录下的隔离目录里读写，
## 不碰 res://data/maps；会打引擎错误的样例放在独立子进程里跑（tools/mod_513_probe.gd），父进程收它的输出。
##
## 每个样例分四列：写入（错误码、文件在不在、旧文件是否原样）、解析、建图（节点数）、公共校验（规则名）。
## 期望由本卡按样例手写，不重复节点字段转换。
class_name Mod513PresetFile
extends RefCounted

const PROBE := "res://tools/mod_513_probe.gd"
const MARK := "MOD513:"
const CASES := ["mkdirs", "path_is_file", "path_is_dir", "null_graph", "empty_graph", "missing", "truncated", "array_root",
	"no_nodes", "empty_nodes", "overwrite"]


static func sandbox(tag: String) -> String:
	return OS.get_temp_dir().path_join("mod513_%s_%d_%d" % [tag, OS.get_process_id(), Time.get_ticks_usec()])


static func drop(root: String) -> void:
	var d := DirAccess.open(root)
	if d == null:
		return
	for sub in d.get_directories():
		drop(root.path_join(sub))
	for f in d.get_files():
		DirAccess.remove_absolute(root.path_join(f))
	DirAccess.remove_absolute(root)


## 三点合法小图；[param tag] 改终点类型好区分新旧
static func sample(tag: StringName = &"core") -> MapGraph:
	var g := MapGraph.new()
	for pair in [[1, &"spawn"], [2, &"battle"], [3, tag]]:
		var n := MapNode.new()
		n.id = pair[0]
		n.type = pair[1]
		g.add_node(n)
	g.connect_nodes(1, 2)
	g.connect_nodes(2, 3)
	g.entry_ids.assign([1])
	g.goal_ids.assign([3])
	return g


static func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## 子进程里跑一个样例，返回一行观察（不含引擎错误；那由父进程从输出里收）
static func probe(case_id: String, root: String) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(root)
	var path := root.path_join("preset.json")
	var r := {"case": case_id, "save": "", "exists": false, "old_kept": null, "loaded": false, "nodes": -1, "rules": [], "same_as": ""}
	var err := OK
	match case_id:
		"mkdirs":
			path = root.path_join("a/b/c/preset.json")
			err = MapPreset.save(sample(), path)
		"path_is_file":
			_write(root.path_join("blocker"), "keep")
			path = root.path_join("blocker/preset.json")
			err = MapPreset.save(sample(), path)
			r.old_kept = _read(root.path_join("blocker")) == "keep"
		"path_is_dir":
			DirAccess.make_dir_recursive_absolute(path)
			_write(path.path_join("inside.txt"), "keep")
			err = MapPreset.save(sample(), path)
			r.old_kept = _read(path.path_join("inside.txt")) == "keep"
		"null_graph":
			err = MapPreset.save(null, path)
		"empty_graph":
			err = MapPreset.save(MapGraph.new(), path)
		"missing":
			err = OK
		"truncated":
			var full := JSON.stringify(sample().to_dict(), "\t")
			_write(path, full.substr(0, floori(full.length() / 2.0)))
		"array_root":
			_write(path, "[1, 2, 3]")
		"no_nodes":
			_write(path, "{\"edges\": [], \"entry_ids\": [1]}")
		"empty_nodes":
			_write(path, "{\"nodes\": []}")
		"overwrite":
			MapPreset.save(sample(&"core"), path)
			err = MapPreset.save(sample(&"elite"), path)
	if case_id not in ["missing", "truncated", "array_root", "no_nodes", "empty_nodes"]:
		r.save = error_string(err)
	r.exists = FileAccess.file_exists(path)
	var g := MapPreset.load_graph(path)
	if g != null:
		r.loaded = true
		r.nodes = g.node_count()
		var v := MapValidation.new()
		MapGenerator.validate_common(g, v)
		r.rules = Array(v.rules()).map(func(x: StringName) -> String: return String(x))
		for tag in [&"core", &"elite"]:
			if JSON.stringify(g.to_dict()) == JSON.stringify(sample(tag).to_dict()):
				r.same_as = String(tag)
	drop(root)
	r["left"] = DirAccess.dir_exists_absolute(root)
	return r


## 父进程：每个样例一个子进程；收结果行与引擎错误行
static func run_case(case_id: String) -> Dictionary:
	var root := sandbox(case_id)
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", PROBE, "--", case_id, root], out, true)
	var res := {"case": case_id, "error": "no output"}
	var errors: Array = []
	for chunk in out:
		for line in String(chunk).split("\n"):
			if line.begins_with(MARK):
				var j := JSON.new()
				if j.parse(line.substr(MARK.length()).hex_decode().get_string_from_utf8()) == OK and j.data is Dictionary:
					res = j.data
			elif line.begins_with("ERROR:"):
				errors.append(line.substr(7).strip_edges())
	res["code"] = code
	res["errors"] = errors
	if DirAccess.dir_exists_absolute(root):
		drop(root)
		res["left_parent"] = true
	return res


## 本卡手写的期望：写入错误码、文件在不在、能否建图、节点数、公共校验规则、引擎错误里要出现的字样
const WANT := {
	"mkdirs": {"save": "OK", "exists": true, "loaded": true, "nodes": 3, "rules": [], "same_as": "core", "err": []},
	"path_is_file": {"save": "!OK", "exists": false, "loaded": false, "old_kept": true, "err": ["找不到预设地图"]},
	"path_is_dir": {"save": "!OK", "exists": false, "loaded": false, "old_kept": true, "err": ["找不到预设地图"]},
	"null_graph": {"save": "Invalid parameter", "exists": false, "loaded": false, "err": ["找不到预设地图"]},
	"empty_graph": {"save": "OK", "exists": true, "loaded": true, "nodes": 0, "rules": ["nodes"], "err": []},
	"missing": {"exists": false, "loaded": false, "err": ["找不到预设地图"]},
	"truncated": {"exists": true, "loaded": false, "err": ["不是一张地图"]},
	"array_root": {"exists": true, "loaded": false, "err": ["不是一张地图"]},
	"no_nodes": {"exists": true, "loaded": false, "err": ["不是一张地图"]},
	"empty_nodes": {"exists": true, "loaded": true, "nodes": 0, "rules": ["nodes"], "err": []},
	"overwrite": {"save": "OK", "exists": true, "loaded": true, "nodes": 3, "rules": [], "same_as": "elite", "err": []},
}


static func judge(r: Dictionary) -> Array:
	var w: Dictionary = WANT.get(r.get("case", ""), {})
	var bad: Array = []
	if r.has("error"):
		return ["no output"]
	if w.has("save"):
		var s := String(w.save)
		if (s == "!OK" and r.save == "OK") or (s != "!OK" and r.save != s):
			bad.append("save")
	for k in ["exists", "loaded", "nodes", "rules", "same_as", "old_kept"]:
		if w.has(k) and r.get(k) != w[k]:
			bad.append(k)
	for e in w.err:
		if not (r.errors as Array).any(func(line: String) -> bool: return line.contains(e)):
			bad.append("err:" + e)
	if bool(r.get("left", false)) or bool(r.get("left_parent", false)):
		bad.append("left")
	return bad


static func all_rows() -> Array:
	var out: Array = []
	for c in CASES:
		var r := run_case(c)
		r["bad"] = judge(r)
		out.append(r)
	return out
