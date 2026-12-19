## MOD-429：伤害类型的内置回退与内容覆盖。
## 原 DamageTypes：第一次查表时先建内置八种，再装 data/damage_types 下的资源同 id 覆盖；没登记的类型名给一份共用的「常规」默认值并告警。
## 这里逐 ID 列原入口的查表结果（家族、性质、中英名称与说明、护甲 / 反应 / 真实），与独立读的资源清单（忽略缓存重新装）对照；
## 同 id 覆盖、仅内置、仅内容、未知键、重置后再装都在临时目录与内存里做，前后取原表快照并原样恢复，不改正式类型表与伤害公式。
class_name Mod429Catalog
extends RefCounted

const ROOT := "user://mod429"
const UNKNOWN := [&"mod429_none", &"Fire", &""]


# ---------------------------------------------------------------- 原表快照

static func snapshot() -> Dictionary:
	DamageTypes.has(&"physical")     # 让原表先建好
	return {"defs": DamageTypes._defs.duplicate(), "loaded": DamageTypes._content_loaded, "fallback": DamageTypes._fallback}


static func restore(s: Dictionary) -> void:
	DamageTypes._defs = (s["defs"] as Dictionary).duplicate()
	DamageTypes._content_loaded = bool(s["loaded"])
	DamageTypes._fallback = s["fallback"]


# ---------------------------------------------------------------- 一行

static func fields(d: DamageTypeDef) -> Dictionary:
	if d == null:
		return {}
	return {"id": String(d.id), "zh": Names.of(d, "zh"), "en": Names.of(d, "en"), "desc_zh": Names.description_of(d, "zh"),
		"desc_en": Names.description_of(d, "en"), "armor": d.armor_absorbable, "provokes": d.provokes, "pure": d.pure,
		"family": String(d.family_of())}


## 原入口逐项查一个 id；source = 当前表里这份是 content（从资源装的）/ builtin（内置建的）/ runtime / fallback
static func row(id: StringName) -> Dictionary:
	var has := DamageTypes.has(id)
	var d: DamageTypeDef = DamageTypes._defs.get(id, null)
	var got: DamageTypeDef = DamageTypes.get_def(id) if has else null
	var packet := DamagePacket.new()
	packet.type = id
	var src := "fallback"
	if d != null:
		src = "content" if d.resource_path.begins_with("res://data/") else ("temp" if d.resource_path.begins_with(ROOT) else ("builtin" if d.resource_path == "" else "other"))
	return {"id": String(id), "has": has, "source": src, "family_of": String(DamageTypes.family_of(id)),
		"name_zh": DamageTypes.name_of(id, "zh"), "name_en": DamageTypes.name_of(id, "en"),
		"describe_zh": DamageTypes.describe(id, "zh"), "describe_en": DamageTypes.describe(id, "en"),
		"nature_zh": DamageTypes.nature(id, "zh"), "def": fields(got), "packet_same": has and packet.def() == d,
		"would_warn": not has}


## 未知键：原入口给共用回退（会告警），这里不触发告警只看回退本身
static func unknown_row(id: StringName) -> Dictionary:
	var fb_before: DamageTypeDef = DamageTypes._fallback
	var got := DamageTypes.get_def(id)
	var r := row(id)
	r["fallback"] = fields(got)
	r["fallback_family_of"] = String(got.family_of())
	r["fallback_shared"] = fb_before == null or fb_before == got
	return r


# ---------------------------------------------------------------- 独立清单

## 资源目录逐个文件忽略缓存重装（与原表的对象无关）
static func resource_list(dir_path: String = ContentPaths.DAMAGE_TYPES) -> Array:
	var out: Array = []
	for name in ContentPaths.resource_names(dir_path):
		var res := ResourceLoader.load(dir_path.path_join(name), "", ResourceLoader.CACHE_MODE_IGNORE)
		if res is DamageTypeDef:
			var f := fields(res as DamageTypeDef)
			f["file"] = name
			out.append(f)
	return out


## 内置表单独建一份（临时清空原表、建完取出、原样恢复）
static func builtin_list() -> Array:
	var s := snapshot()
	DamageTypes._defs.clear()
	DamageTypes._define_builtins()
	var out: Array = []
	var keys := DamageTypes._defs.keys()
	Ids.sort(keys)
	for k in keys:
		out.append(fields(DamageTypes._defs[k]))
	restore(s)
	return out


## 实际查表 vs 独立清单：内容里的每一份逐字段比；只在内置里的（内容没有）比内置值
static func compare() -> Dictionary:
	var rows: Array = []
	var by_content := {}
	for f: Dictionary in resource_list():
		by_content[f["id"]] = f
	var built := {}
	for f: Dictionary in builtin_list():
		built[f["id"]] = f
	var ids: Array = by_content.keys()
	for k in built:
		if not ids.has(k):
			ids.append(k)
	ids.sort()
	for id: String in ids:
		var want: Dictionary = by_content.get(id, built.get(id, {}))
		var got := fields(DamageTypes._defs.get(StringName(id), null))
		var diff: Array = []
		for k in want:
			if k != "file" and got.get(k) != want[k]:
				diff.append(k)
		var bdiff: Array = []
		if built.has(id) and by_content.has(id):
			for k in built[id]:
				if built[id][k] != by_content[id][k]:
					bdiff.append(k)
		rows.append({"id": id, "in_builtin": built.has(id), "in_content": by_content.has(id), "diff": diff, "content_vs_builtin": bdiff})
	return {"rows": rows, "same": rows.all(func(r: Dictionary) -> bool: return (r["diff"] as Array).is_empty())}


# ---------------------------------------------------------------- 场景（临时目录 + 内存，前后恢复）

static func _temp(tag: String) -> String:
	var dir := ROOT.path_join(tag)
	var d := DirAccess.open(dir)
	if d != null:
		for f in d.get_files():
			d.remove(f)
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


static func _def(id: StringName, zh: String, armor: bool, provokes: bool) -> DamageTypeDef:
	var d := DamageTypeDef.new()
	d.id = id
	d.display_name = zh
	d.display_names = {"en": "Mod429 " + String(id)}
	d.armor_absorbable = armor
	d.provokes = provokes
	return d


static func cases() -> Dictionary:
	var out := {}
	var s := snapshot()

	# 仅内置：清空后只建内置，不装内容
	DamageTypes._defs.clear()
	DamageTypes._define_builtins()
	out["builtin_only"] = {"poison": row(&"poison"), "fire": row(&"fire"), "bleed": row(&"bleed"), "ids": DamageTypes.ids()}
	restore(s)

	# 同 id 覆盖 + 仅内容：临时目录里一份 fire（不吃护甲）一份新类型，原 load_dir 装
	var dir := _temp("overlay")
	var fire := _def(&"fire", "mod429火", false, false)
	ResourceSaver.save(fire, dir.path_join("fire.tres"))
	var frost := _def(&"mod429_frost", "mod429霜", true, true)
	frost.family = &"ice"
	ResourceSaver.save(frost, dir.path_join("mod429_frost.tres"))
	var before := row(&"fire")
	var packet := DamagePacket.new()
	packet.type = &"fire"
	var held := packet.def()
	var n := DamageTypes.load_dir(dir)
	out["overlay"] = {"loaded": n, "before": before, "fire": row(&"fire"), "frost": row(&"mod429_frost"),
		"packet_now": fields(packet.def()), "held_old": fields(held), "held_is_current": held == DamageTypes.get_def(&"fire"),
		"register_fire": DamageTypes.register(_def(&"fire", "x", true, true)), "register_new": DamageTypes.register(_def(&"mod429_reg", "mod429登", true, true)),
		"ids": DamageTypes.ids()}

	# 重置后再装：原 reset_to_builtins 清掉临时覆盖与运行时登记，内容照装回来
	DamageTypes.reset_to_builtins()
	out["reset"] = {"fire": row(&"fire"), "frost": row(&"mod429_frost"), "reg": row(&"mod429_reg"), "ids": DamageTypes.ids()}
	_temp("overlay")
	DirAccess.remove_absolute(dir)

	# 重置拿回的是不是同一个对象：改内容里那份 fire 的名字再重置，看名字（之后改回）
	var obj: DamageTypeDef = DamageTypes._defs[&"fire"]
	var old_name := obj.display_name
	obj.display_name = "mod429改"
	DamageTypes.reset_to_builtins()
	var after: DamageTypeDef = DamageTypes._defs[&"fire"]
	out["cache"] = {"same_object": after == obj, "name_after_reset": after.display_name, "fresh_file_name": String(fields(ResourceLoader.load(ContentPaths.DAMAGE_TYPES.path_join("fire.tres"), "", ResourceLoader.CACHE_MODE_IGNORE))["zh"])}
	obj.display_name = old_name
	restore(s)

	# 未知键：共用一份回退；family_of 原入口给原词，回退对象自己的 family_of 给 "?"
	var unknown := {}
	for id: StringName in UNKNOWN:
		unknown[String(id)] = unknown_row(id)
	out["unknown"] = unknown
	out["unknown_same_fallback"] = DamageTypes.get_def(&"mod429_none") == DamageTypes.get_def(&"mod429_other")

	# 两轮顺序
	var r1 := DamageTypes.ids()
	DamageTypes.reset_to_builtins()
	var r2 := DamageTypes.ids()
	restore(s)
	var plain: Array = r1.map(func(x: StringName) -> String: return String(x))
	var sorted := plain.duplicate()
	sorted.sort()
	out["order"] = {"round1": plain, "round2": r2.map(func(x: StringName) -> String: return String(x)), "alphabetical": plain == sorted}
	out["restored"] = DamageTypes._defs.size() == (s["defs"] as Dictionary).size() and DamageTypes._defs.keys().all(func(k: Variant) -> bool: return DamageTypes._defs[k] == s["defs"][k])
	return out


static func table() -> Array:
	var out: Array = []
	for id in DamageTypes.ids():
		out.append(row(id))
	return out


static func look(cfg: Variant = {}) -> Dictionary:
	var why := Mod429Config.from(cfg).why()
	if why != "":
		return {"why": why, "ids": DamageTypes.ids().size()}
	return {"why": "", "ids": DamageTypes.ids().size(), "table": table(), "compare": compare()}
