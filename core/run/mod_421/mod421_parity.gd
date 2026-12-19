## MOD-421：作者 JSON 与运行资产（再导出）逐项对照。
## 原检查 ContentCheck.check_kind 只认正式目录、每份只报第一处差异；这里把真实样例复制进 user:// 下的临时副本目录，
## 按同样的步骤（清单 → 装资产 → ContentExporter.dump → 解析 JSON → 原 _diff_path）逐份核，
## 另列全部差异（原值、导出值、路径、种类），并与原检查的首差、结论对照。只写临时副本，不写正式资产，不跑全库生成。
class_name Mod421Parity
extends RefCounted

const ROOT := "user://mod421"

## 样例：小而有代表性的四种（纯文字 + 字典、字符串数组、对象数组、数字数组 + 字典）
const SAMPLES := {
	"damage_types": ["fire", "ice"],
	"loadouts": ["brawler"],
	"bag_pools": ["standard"],
	"drop_rules": ["prologue"],
}


# ---------------------------------------------------------------- 临时副本

static func sandbox(tag: String) -> String:
	var base := ROOT.path_join(tag)
	wipe(base)
	for kind: String in SAMPLES:
		DirAccess.make_dir_recursive_absolute(json_dir(base, kind))
		DirAccess.make_dir_recursive_absolute(asset_dir(base, kind))
	return base


static func wipe(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for f in dir.get_files():
		dir.remove(f)
	for d in dir.get_directories():
		wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


static func json_dir(base: String, kind: String) -> String:
	return base.path_join("authoring").path_join(kind)


static func asset_dir(base: String, kind: String) -> String:
	return base.path_join("data").path_join(kind)


## 真实样例复制一份：JSON 原文照抄，资产装进来深复制后存到副本目录（正式文件只读）
static func copy_sample(base: String, kind: String, id: String) -> bool:
	var text := FileAccess.get_file_as_string(ContentPaths.authoring_file(kind, id))
	var res := ContentPaths.load_asset(kind, id)
	if text == "" or res == null:
		return false
	write_json_text(base, kind, id, text)
	return save_asset(base, kind, id, res.duplicate(true))


static func copy_all(base: String) -> void:
	for kind: String in SAMPLES:
		for id: String in SAMPLES[kind]:
			copy_sample(base, kind, id)


static func write_json_text(base: String, kind: String, id: String, text: String) -> void:
	var f := FileAccess.open(json_dir(base, kind).path_join(id + ".json"), FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func save_asset(base: String, kind: String, id: String, res: Resource) -> bool:
	return ResourceSaver.save(res, asset_dir(base, kind).path_join(id + ".tres")) == OK


static func load_copy(base: String, kind: String, id: String) -> Resource:
	var path := asset_dir(base, kind).path_join(id + ".tres")
	if not FileAccess.file_exists(path):
		return null
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)


static func read_json(base: String, kind: String, id: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(json_dir(base, kind).path_join(id + ".json")))


# ---------------------------------------------------------------- 清单

## 按文件 ID 的双向清单：两边都有 / 只有 JSON / 只有资产
static func inventory(in_dir: String, out_dir: String) -> Array:
	var json_ids := ContentPaths.ids_in(in_dir)
	var asset_ids: Array = ContentPaths.resource_names(out_dir).map(func(f: String) -> String: return f.get_basename())
	var all: Array = []
	for id in json_ids:
		all.append(id)
	for id in asset_ids:
		if not all.has(id):
			all.append(id)
	all.sort()
	var rows: Array = []
	for id: String in all:
		var j := json_ids.has(id)
		var a := asset_ids.has(id)
		rows.append({"id": id, "json": j, "asset": a, "side": "both" if j and a else ("json_only" if j else "asset_only")})
	return rows


# ---------------------------------------------------------------- 全部差异

## 全部差异，键序照原检查（JSON 的键在前，只在资产里的键在后）。每条 {path, json, asset, kind}：
## kind = asset_only / json_only / size / type / value / approx（原检查按近似相等放过的数）
static func full_diff(a: Variant, b: Variant, prefix: String = "") -> Array:
	var out: Array = []
	_diff(a, b, prefix, out)
	return out


static func _diff(a: Variant, b: Variant, prefix: String, out: Array) -> void:
	if a is Dictionary and b is Dictionary:
		var da := a as Dictionary
		var db := b as Dictionary
		var keys: Array = da.keys()
		for k in db.keys():
			if not keys.has(k):
				keys.append(k)
		for k in keys:
			var here := "%s.%s" % [prefix, k] if prefix != "" else String(k)
			if not da.has(k):
				out.append({"path": here, "json": null, "asset": db[k], "kind": "asset_only"})
			elif not db.has(k):
				out.append({"path": here, "json": da[k], "asset": null, "kind": "json_only"})
			else:
				_diff(da[k], db[k], here, out)
		return
	if a is Array and b is Array:
		var aa := a as Array
		var ba := b as Array
		if aa.size() != ba.size():
			out.append({"path": prefix, "json": aa.size(), "asset": ba.size(), "kind": "size", "first_index": first_index(aa, ba)})
		for i in mini(aa.size(), ba.size()):
			_diff(aa[i], ba[i], "%s[%d]" % [prefix, i], out)
		return
	var na := a is float or a is int
	var nb := b is float or b is int
	if na and nb:
		if float(a) == float(b):
			return
		var kind := "value"
		if is_equal_approx(float(a), float(b)):
			kind = "int_approx" if _integral(a) and _integral(b) else "approx"
		out.append({"path": prefix, "json": a, "asset": b, "kind": kind})
		return
	if typeof(a) != typeof(b):
		out.append({"path": prefix, "json": a, "asset": b, "kind": "type"})
		return
	if a != b:
		out.append({"path": prefix, "json": a, "asset": b, "kind": "value"})


## 补件（dispatch425）：数组长度不同时，两边共有部分里第一处不同的下标；共有部分都一样就是较短一边的长度
static func first_index(aa: Array, ba: Array) -> int:
	for i in mini(aa.size(), ba.size()):
		if not full_diff(aa[i], ba[i]).is_empty():
			return i
	return mini(aa.size(), ba.size())


## 补件（dispatch425）：整数另核精确值。两边都是整数值（JSON 里写成 1000001 / 资产 1000000.0）却不相等，原检查按相对误差放过时记 int_approx
static func _integral(v: Variant) -> bool:
	return v is int or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))


## 原检查会报出来的差异（去掉 approx / int_approx）
static func strict(diffs: Array) -> Array:
	return diffs.filter(func(d: Dictionary) -> bool: return d["kind"] != "approx" and d["kind"] != "int_approx")


## 原 _diff_path 的文字里取路径（它把路径写在最前面）
static func host_path(where: String) -> String:
	if where == "":
		return ""
	for mark in [" 只在资产里有", " 只在 JSON 里有", " 件数不同", "："]:
		var at := where.find(mark)
		if at >= 0:
			return where.left(at)
	return where


# ---------------------------------------------------------------- 一份 / 一个目录

## 一份：原检查的首差与结论 + 全部差异
static func check_one(base: String, kind: String, id: String) -> Dictionary:
	var row := {"kind": kind, "id": id, "verdict": "", "host_first": "", "host_path": "", "diffs": [], "text_same": false}
	var res := load_copy(base, kind, id)
	if res == null:
		row["verdict"] = "load_fail"
		return row
	var dumped: Variant = ContentExporter.dump(res)
	if not (dumped is Dictionary):
		row["verdict"] = "not_dict"
		return row
	var text := FileAccess.get_file_as_string(json_dir(base, kind).path_join(id + ".json"))
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		row["verdict"] = "parse_fail"
		return row
	var where := ContentCheck._diff_path(parsed as Dictionary, dumped as Dictionary, "")
	row["host_first"] = where
	row["host_path"] = host_path(where)
	row["diffs"] = full_diff(parsed, dumped)
	row["verdict"] = "same" if where == "" else "differ"
	row["text_same"] = text == ContentExporter.to_json(dumped as Dictionary)
	row["dumped"] = dumped
	return row


## 一个种类的临时副本：清单 + 每份结论；problems 与原检查同口径（每份最多一条）
static func check_dir(base: String, kind: String) -> Dictionary:
	var inv := inventory(json_dir(base, kind), asset_dir(base, kind))
	var rows: Array = []
	var problems := 0
	for r: Dictionary in inv:
		if r["side"] != "both":
			problems += 1
			rows.append({"kind": kind, "id": r["id"], "verdict": "missing_asset" if r["side"] == "json_only" else "orphan", "host_first": "", "host_path": "", "diffs": []})
			continue
		var one := check_one(base, kind, String(r["id"]))
		if one["verdict"] != "same":
			problems += 1
		rows.append(one)
	return {"inventory": inv, "rows": rows, "problems": problems}


## 正式目录：原 check_kind 只读照调，与本模块同步骤（在正式目录上只读）的问题数对照
static func real_kind(kind: String) -> Dictionary:
	var host := ContentCheck.check_kind(kind)
	var dirs := ContentPaths.dirs_of(kind)
	var inv := inventory(String(dirs[0]), String(dirs[1]))
	var mine := 0
	var multi := 0
	var approx := 0
	var approx_paths: Array = []
	for r: Dictionary in inv:
		if r["side"] != "both":
			mine += 1
			continue
		var res := ResourceLoader.load(ContentPaths.asset_file(kind, r["id"]))
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file(kind, r["id"])))
		if res == null or not (parsed is Dictionary):
			mine += 1
			continue
		var all := full_diff(parsed, ContentExporter.dump(res))
		var s := strict(all)
		if not s.is_empty():
			mine += 1
		if s.size() > 1:
			multi += 1
		if s.size() != all.size():
			approx += 1
			for d: Dictionary in all:
				if d["kind"] == "approx":
					approx_paths.append("%s/%s %s：JSON %s，导出 %s" % [kind, r["id"], d["path"], String.num(float(d["json"]), 17), String.num(float(d["asset"]), 17)])
	return {"kind": kind, "files": inv.size(), "host": host.size(), "mine": mine, "multi": multi, "approx": approx, "approx_paths": approx_paths}


# ---------------------------------------------------------------- 场景

static func _json_of(base: String, kind: String, id: String) -> Dictionary:
	return read_json(base, kind, id) as Dictionary


static func _put_json(base: String, kind: String, id: String, d: Dictionary) -> void:
	write_json_text(base, kind, id, ContentExporter.to_json(d))


## 全部场景，各在自己的临时副本里做；返回 {name: {row, ...}}
static func cases(tag: String = "cases") -> Dictionary:
	var out := {}
	var base := sandbox(tag)
	copy_all(base)
	out["clean"] = check_dir(base, "damage_types")

	# 单边缺项：只有 JSON / 只有资产
	var b2 := sandbox(tag + "_sides")
	copy_all(b2)
	write_json_text(b2, "damage_types", "mod421_extra", FileAccess.get_file_as_string(json_dir(b2, "damage_types").path_join("fire.json")).replace("\"fire\"", "\"mod421_extra\""))
	var orphan := load_copy(b2, "damage_types", "ice").duplicate(true)
	save_asset(b2, "damage_types", "mod421_orphan", orphan)
	out["sides"] = check_dir(b2, "damage_types")

	# 键序变化：JSON 键倒过来写（文本变，内容不变）
	var d := _json_of(base, "damage_types", "fire")
	var rev := {}
	var ks := d.keys()
	ks.reverse()
	for k in ks:
		rev[k] = d[k]
	_put_json(base, "damage_types", "fire", rev)
	out["key_order"] = check_one(base, "damage_types", "fire")

	# 数组顺序变化（对象数组前两件对调）
	var bp := _json_of(base, "bag_pools", "standard")
	var en: Array = bp["entries"]
	var e0: Variant = en[0]
	en[0] = en[1]
	en[1] = e0
	_put_json(base, "bag_pools", "standard", bp)
	out["array_order"] = check_one(base, "bag_pools", "standard")
	copy_sample(base, "bag_pools", "standard")

	# 嵌套数组长度变化：对象数组中间删一件 / 字符串数组少一件 / 数字数组多一件
	bp = _json_of(base, "bag_pools", "standard")
	(bp["entries"] as Array).remove_at(2)
	_put_json(base, "bag_pools", "standard", bp)
	out["nested_len"] = check_one(base, "bag_pools", "standard")
	copy_sample(base, "bag_pools", "standard")
	var lo := _json_of(base, "loadouts", "brawler")
	(lo["items"] as Array).pop_back()
	_put_json(base, "loadouts", "brawler", lo)
	out["string_len"] = check_one(base, "loadouts", "brawler")
	copy_sample(base, "loadouts", "brawler")

	# 默认值：JSON 显式写了与默认相同的值（内容一样）；资产改回默认值（内容不一样）—— 两者都只剩「只在 JSON 里有」
	var dr := _json_of(base, "drop_rules", "prologue")
	var fresh := DropRule.new()
	dr["difficulty_bonus"] = fresh.difficulty_bonus
	_put_json(base, "drop_rules", "prologue", dr)
	out["default_in_json"] = check_one(base, "drop_rules", "prologue")
	copy_sample(base, "drop_rules", "prologue")
	var rs := load_copy(base, "drop_rules", "prologue") as DropRule
	out["default_old"] = rs.treasure_chance
	rs.treasure_chance = fresh.treasure_chance
	save_asset(base, "drop_rules", "prologue", rs)
	out["default_in_asset"] = check_one(base, "drop_rules", "prologue")
	copy_sample(base, "drop_rules", "prologue")

	# 多处差异：资产改名字、改一件权重、删一件，原检查只报第一处
	var pool := load_copy(base, "bag_pools", "standard")
	pool.set("display_name", "mod421")
	var entries: Array = pool.get("entries")
	entries[3].set("weight", 9.0)
	entries.remove_at(5)
	pool.set("entries", entries)
	save_asset(base, "bag_pools", "standard", pool)
	out["multi"] = check_one(base, "bag_pools", "standard")
	copy_sample(base, "bag_pools", "standard")

	# 类型不同：JSON 里数写成字符串
	bp = _json_of(base, "bag_pools", "standard")
	(bp["entries"] as Array)[0]["weight"] = "6.0"
	_put_json(base, "bag_pools", "standard", bp)
	out["type"] = check_one(base, "bag_pools", "standard")
	copy_sample(base, "bag_pools", "standard")

	# 近似相等：小差别（相对 1e-5 以内）原检查放过
	bp = _json_of(base, "bag_pools", "standard")
	(bp["entries"] as Array)[0]["weight"] = 6.00001
	_put_json(base, "bag_pools", "standard", bp)
	out["approx"] = check_one(base, "bag_pools", "standard")
	copy_sample(base, "bag_pools", "standard")

	# 补件：大整数差 1（资产 1000000，JSON 1000001），原检查按相对误差放过
	var big := load_copy(base, "bag_pools", "standard")
	var big_entries: Array = big.get("entries")
	big_entries[0].set("weight", 1000000.0)
	big.set("entries", big_entries)
	save_asset(base, "bag_pools", "standard", big)
	bp = _json_of(base, "bag_pools", "standard")
	(bp["entries"] as Array)[0]["weight"] = 1000001
	_put_json(base, "bag_pools", "standard", bp)
	out["int_approx"] = check_one(base, "bag_pools", "standard")
	copy_sample(base, "bag_pools", "standard")

	# 坏文件（测试里不造引擎报错）：JSON 是合法文本但不是对象 / 资产文件不在
	write_json_text(base, "loadouts", "brawler", "[]")
	out["parse_fail"] = check_one(base, "loadouts", "brawler")
	copy_sample(base, "loadouts", "brawler")
	DirAccess.remove_absolute(asset_dir(base, "loadouts").path_join("brawler.tres"))
	out["load_fail"] = check_one(base, "loadouts", "brawler")
	copy_sample(base, "loadouts", "brawler")

	out["base"] = base
	out["sides_base"] = b2
	return out


## 只给证据工具用（会让引擎打 ERROR）：JSON 语法坏、资产文本坏。原检查与本模块都只给出「解析不了 / 装不进」
static func broken_cases(tag: String = "broken") -> Dictionary:
	var base := sandbox(tag)
	copy_all(base)
	write_json_text(base, "loadouts", "brawler", "{ not json")
	var a := check_one(base, "loadouts", "brawler")
	copy_sample(base, "loadouts", "brawler")
	var f := FileAccess.open(asset_dir(base, "loadouts").path_join("brawler.tres"), FileAccess.WRITE)
	f.store_string("not a resource")
	f.close()
	var b := check_one(base, "loadouts", "brawler")
	wipe(base)
	return {"parse_fail": a, "load_fail": b}


## 对照：本模块全部差异的第一条（去掉 approx）与原检查的首差路径一致吗
static func agrees(row: Dictionary) -> bool:
	var s := strict(row.get("diffs", []))
	var mine := "" if s.is_empty() else String(s[0]["path"])
	return mine == String(row.get("host_path", ""))


static func look(cfg: Variant = {}) -> Dictionary:
	var why := Mod421Config.from(cfg).why()
	var host := ContentCheck.check_kind("damage_types")
	if why != "":
		return {"why": why, "host": host.size()}
	return {"why": "", "host": host.size(), "real": real_kind("damage_types")}


static func brief(v: Variant) -> String:
	if v == null:
		return "（无）"
	var s := JSON.stringify(v)
	return s if s.length() <= 60 else s.left(57) + "…"
