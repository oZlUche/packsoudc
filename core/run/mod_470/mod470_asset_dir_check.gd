## MOD-470：资产目录枚举与按类型装载。在系统临时目录里建隔离样本（乱序 .tres / .res、混合类型、多点文件名、子目录、空目录、缺目录、
## .remap 与同名共存、作者 .json），独立列出「应认的文件名、顺序、重数、各自的实际类型」，与 [method ContentPaths.resource_names] /
## [method ContentPaths.load_resources] / [method ContentPaths.load_typed] / [method ContentPaths.ids_in] 对照；真实资产目录只读、逐项比。
## 本进程是编辑器式运行（res:// 直接读源文件），导出后的情形（只剩 .remap、源文件不在）没有跑，单列
class_name Mod470AssetDirCheck
extends RefCounted

## 真实资产目录与它的调用方按什么类型装（null = load_resources 不筛）
const REAL := [
	["res://data/forge", null], ["res://data/recipes", "RecipeDef"], ["res://data/smith_recipes", "SmithRecipeDef"],
	["res://data/market_stalls", "StallDef"], ["res://data/factions", "FactionDef"], ["res://data/items", null],
]
## 真实作者目录
const REAL_IDS := ["res://data/authoring/items", "res://data/authoring/events", "res://data/authoring/buffs", "res://data/authoring/chapters"]
## 只读核对的导出配置
const EXPORT_CFG := "res://export_presets.cfg"


#region 隔离样本
## 新建一个隔离目录（系统临时目录下，带进程号），返回绝对路径
static func sandbox(tag: String) -> String:
	var root := OS.get_temp_dir().path_join("mod470_%s_%d" % [tag, OS.get_process_id()])
	DirAccess.make_dir_recursive_absolute(root)
	return root


## 递归删掉隔离目录
static func drop(root: String) -> void:
	if root == "" or not root.contains("mod470_"):
		return
	var d := DirAccess.open(root)
	if d == null:
		return
	for sub in d.get_directories():
		drop(root.path_join(sub))
	for f in d.get_files():
		DirAccess.remove_absolute(root.path_join(f))
	DirAccess.remove_absolute(root)


static func _buff(id: String) -> BuffDef:
	var b := BuffDef.new()
	b.id = StringName(id)
	b.display_name = id
	return b


static func _recipe(id: String) -> RecipeDef:
	var r := RecipeDef.new()
	r.id = StringName(id)
	return r


static func _text(path: String, body: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(body)
		f.close()


## 在 [param root] 里建一套样本，返回 {文件名: 种类}（种类：buff / recipe / plain / json / other / remap）
static func build(root: String) -> Dictionary:
	var made := {}
	# 乱序写入：先写 z、再写 a、再写大写开头与数字
	for pair in [["z_last.tres", _buff("z_last")], ["a_first.res", _buff("a_first")], ["B_upper.tres", _recipe("B_upper")],
			["item10.tres", _buff("item10")], ["item2.tres", _buff("item2")], ["m.v2.tres", _recipe("m_v2")],
			["plain.tres", Resource.new()], ["mid.res", _recipe("mid")]]:
		ResourceSaver.save(pair[1], root.path_join(pair[0]))
		made[pair[0]] = "buff" if pair[1] is BuffDef else ("recipe" if pair[1] is RecipeDef else "plain")
	# 不该认的：大写后缀、备份后缀、别的类型、作者数据
	for pair in [["UPPER.TRES", "[gd_resource format=3]\n"], ["old.tres.bak", "x"], ["notes.txt", "x"], ["icon.png.import", "x"],
			["a_first.json", "{}"], ["two.dots.json", "{}"], ["Cap.JSON", "{}"], ["skip.json.bak", "{}"]]:
		_text(root.path_join(pair[0]), pair[1])
		made[pair[0]] = "json" if String(pair[0]).ends_with(".json") else "other"
	# 子目录：里面的文件不在枚举里
	DirAccess.make_dir_recursive_absolute(root.path_join("sub"))
	ResourceSaver.save(_buff("inner"), root.path_join("sub/inner.tres"))
	DirAccess.make_dir_recursive_absolute(root.path_join("folder.tres"))     # 目录名长得像资源
	return made


## 只做枚举的 .remap 样本：同名共存（a.tres + a.tres.remap）、只有 .remap（b.res.remap）、remap 的 json（c.json.remap）
static func build_remap(root: String) -> void:
	ResourceSaver.save(_buff("a"), root.path_join("a.tres"))
	_text(root.path_join("a.tres.remap"), "[remap]\npath=\"res://.godot/exported/a.tres\"\n")
	_text(root.path_join("b.res.remap"), "[remap]\npath=\"res://.godot/exported/b.res\"\n")
	_text(root.path_join("c.json.remap"), "[remap]\npath=\"res://.godot/exported/c.json\"\n")
	_text(root.path_join("d.tres.remap.remap"), "x")
#endregion


#region 独立对照
## 独立列：目录里的文件（不进子目录），去掉一个 .remap 尾巴后按原样大小写以 .tres / .res 结尾的认下；保留重数；按字节序
static func own_names(dir_path: String) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir_path):
		return out
	for f in DirAccess.get_files_at(dir_path):
		var name: String = f.substr(0, f.length() - 6) if f.ends_with(".remap") else f
		var ext := name.get_extension()
		if ext == "tres" or ext == "res":
			out.append(name)
	out.sort_custom(func(x: String, y: String) -> bool: return x.to_utf8_buffer().hex_encode() < y.to_utf8_buffer().hex_encode())
	return out


## 独立列作者 id：.json 结尾（区分大小写）的文件名去掉最后一个后缀，按字节序
static func own_ids(dir_path: String) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir_path):
		return out
	var files := Array(DirAccess.get_files_at(dir_path))
	files.sort_custom(func(x: String, y: String) -> bool: return x.to_utf8_buffer().hex_encode() < y.to_utf8_buffer().hex_encode())
	for f in files:
		if f.get_extension() == "json":
			out.append(f.get_basename())
	return out


## 一个资源的脚本类名（沿脚本继承链第一个有全局名的）；没有脚本 = 引擎类名
static func type_of(res: Resource) -> String:
	var s: Script = res.get_script()
	while s != null:
		if s.get_global_name() != &"":
			return String(s.get_global_name())
		s = s.get_base_script()
	return res.get_class()


## 一个资源算不算 [param type_name]（沿脚本继承链找）
static func is_type(res: Resource, type_name: String) -> bool:
	var s: Script = res.get_script()
	while s != null:
		if String(s.get_global_name()) == type_name:
			return true
		s = s.get_base_script()
	return false


## 全局类名 → 脚本
static func script_of(type_name: String) -> Script:
	for c in ProjectSettings.get_global_class_list():
		if String(c["class"]) == type_name:
			return load(String(c["path"]))
	return null


## 对照一个目录：枚举、装载顺序（按资源路径）、各自类型、按类型筛的结果
static func compare(dir_path: String, type_name: Variant = null) -> Dictionary:
	var got: Array = Array(ContentPaths.resource_names(dir_path))
	var want := own_names(dir_path)
	var loaded := ContentPaths.load_resources(dir_path)
	var want_paths: Array = want.map(func(n: String) -> String: return dir_path.path_join(n))
	var got_paths: Array = loaded.map(func(r: Resource) -> String: return r.resource_path)
	var types: Array = loaded.map(func(r: Resource) -> String: return type_of(r))
	var res := {"dir": dir_path, "names": got, "own_names": want, "same_names": got == want, "loaded": got_paths, "same_order": got_paths == want_paths,
		"types": types, "dups": _dups(got)}
	if type_name != null:
		var typed := ContentPaths.load_typed(dir_path, script_of(type_name))
		var own: Array = loaded.filter(func(r: Resource) -> bool: return is_type(r, type_name)).map(func(r: Resource) -> String: return r.resource_path)
		res.typed = typed.map(func(r: Resource) -> String: return r.resource_path)
		res.own_typed = own
		res.same_typed = res.typed == own
		res.dropped = got_paths.size() - (res.typed as Array).size()
	return res


static func _dups(names: Array) -> Array:
	var seen := {}
	var out: Array = []
	for n in names:
		if seen.has(n) and not out.has(n):
			out.append(n)
		seen[n] = true
	return out


## 作者 id 对照
static func compare_ids(dir_path: String) -> Dictionary:
	var got := Array(ContentPaths.ids_in(dir_path))
	var want := own_ids(dir_path)
	return {"dir": dir_path, "ids": got, "own": want, "same": got == want}


## 真实目录全部只读核对：每个目录前后文件清单与修改时间不变，导出配置 md5 不变
static func real() -> Dictionary:
	var cfg := FileAccess.get_md5(EXPORT_CFG)
	var before := {}
	for pair in REAL:
		before[pair[0]] = _stamp(pair[0])
	var rows: Array = []
	for pair in REAL:
		rows.append(compare(pair[0], pair[1]))
	var ids: Array = []
	for d in REAL_IDS:
		ids.append(compare_ids(d))
	var untouched := FileAccess.get_md5(EXPORT_CFG) == cfg and cfg != ""
	for pair in REAL:
		untouched = untouched and _stamp(pair[0]) == before[pair[0]]
	return {"rows": rows, "ids": ids, "untouched": untouched, "export_cfg": cfg}


static func _stamp(dir_path: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir_path):
		out.append([f, FileAccess.get_modified_time(dir_path.path_join(f))])
	return out
#endregion


## 只核枚举与重数（.remap 样本里有不存在的源文件，不去装）
static func names_only(dir_path: String) -> Dictionary:
	var got: Array = Array(ContentPaths.resource_names(dir_path))
	var want := own_names(dir_path)
	return {"names": got, "own_names": want, "same_names": got == want, "dups": _dups(got), "ids": Array(ContentPaths.ids_in(dir_path)), "own_ids": own_ids(dir_path)}
