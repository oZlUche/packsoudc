## MOD-399：通用效果说明里 {键} 的数值从哪来。独立按 TextParams 的规则走一遍字段，记下每个候选的完整路径、类型、
## 生成键、是否被取用、被谁遮蔽、没进来的原因（布尔、数字数组、非首个普通元素、超深）；再与原 TextParams.of 逐键比。
## 只读资源副本，不改定义或模板。
class_name Mod399Params
extends RefCounted

const MAX_DEPTH := 4
## 文字里这些记号不是取字段（样式、带类型的占位符）
const FORMAT_TOKENS := ["b", "/b", "i", "/i", "h", "/h", "u", "/u", "s", "/s", "/c", "char"]
const TYPED_PREFIX := ["c:", "item:", "enemy:", "ui:", "zone:", "key:", "faith:", "load:", "level:", "faith_deed:", "faith_offer:", "faith_perk:", "item_stat:"]


## 全部候选（含没进来的），按原遍历次序
static func trace(obj: Object) -> Array:
	var rows: Array = []
	_walk(obj, "", "", rows, 0)
	var seen := {}
	for r in rows:
		if String(r["skip"]) != "":
			continue
		var k := String(r["key"])
		if seen.has(k):
			r["taken"] = false
			r["shadowed_by"] = seen[k]
		else:
			r["taken"] = true
			seen[k] = r["path"]
	return rows


static func _row(path: String, key: String, v: Variant, depth: int, via: String, skip: String = "") -> Dictionary:
	return {"path": path, "key": key, "type": type_string(typeof(v)), "value": v, "depth": depth, "via": via, "skip": skip, "taken": false, "shadowed_by": ""}


static func _walk(obj: Object, prefix: String, path: String, rows: Array, depth: int) -> void:
	if obj == null:
		return
	if depth > MAX_DEPTH:
		rows.append(_row(path, "", null, depth, "object", "too_deep"))
		return
	for p in obj.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var name := String(p["name"])
		var here := (path + "." if path != "" else "") + name
		var v: Variant = obj.get(name)
		var exported := int(p["usage"]) & PROPERTY_USAGE_STORAGE != 0
		if v is bool:
			rows.append(_row(here, prefix + name, v, depth, "field", "bool"))
		elif v is int or v is float:
			var r := _row(here, prefix + name, v, depth, "field")
			r["exported"] = exported
			rows.append(r)
		elif v is Dictionary:
			for k in v:
				var x: Variant = (v as Dictionary)[k]
				var kp := "%s{%s}" % [here, str(k)]
				if not (k is String or k is StringName):
					rows.append(_row(kp, prefix + str(k), x, depth, "dict", "key_not_string"))
				elif x is bool:
					rows.append(_row(kp, prefix + str(k), x, depth, "dict", "bool"))
				elif x is int or x is float:
					rows.append(_row(kp, prefix + str(k), x, depth, "dict"))
				else:
					rows.append(_row(kp, prefix + str(k), x, depth, "dict", "not_number"))
		elif v is Array:
			var plain_seen := false
			for i in (v as Array).size():
				var e: Variant = (v as Array)[i]
				var ep := "%s[%d]" % [here, i]
				if not (e is Object):
					rows.append(_row(ep, "", e, depth, "array", "not_object"))
					continue
				var type := registered(e)
				if type != "":
					_walk(e, prefix + type + "_", ep, rows, depth + 1)
				elif not plain_seen:
					plain_seen = true
					_walk(e, prefix, ep, rows, depth + 1)
				else:
					rows.append(_row(ep, "", null, depth + 1, "array", "later_plain"))
		elif v is Object and v is Resource:
			_walk(v, prefix, here, rows, depth + 1)


## 注册表里的类型名（不在表里 = 空）；自己查，不用原缓存
static func registered(e: Object) -> String:
	var cls := String(ContentSchema.class_name_of(e))
	var tables := ContentRegistries.tables()
	for table in tables:
		var t: Dictionary = tables[table]
		for type_name in t:
			var script := load(t[type_name]) as GDScript
			if script != null and String(script.get_global_name()) == cls:
				return String(type_name) if String(type_name) != cls else ""
	return ""


## 原 TextParams 会在哪几个字典字段上报脚本错（键不是字符串：原 _collect 里 String(k) 对整数没有构造）
static func hazards(obj: Object) -> Array:
	return trace(obj).filter(func(r): return r["skip"] == "key_not_string").map(func(r): return r["path"])


## 由候选拼出的键表（整数值的浮点显示成整数）
static func my_of(obj: Object) -> Dictionary:
	var out := {}
	for r in trace(obj):
		if bool(r["taken"]):
			var v: Variant = r["value"]
			out[r["key"]] = int(v) if v is float and is_equal_approx(float(v), roundf(float(v))) else v
	return out


## 与原 TextParams.of 逐键比：{same, only_mine, only_host, differ}
static func compare(obj: Object) -> Dictionary:
	var mine := my_of(obj)
	var host := TextParams.of(obj)
	var only_mine: Array = []
	var only_host: Array = []
	var differ: Array = []
	for k in mine:
		if not host.has(k):
			only_mine.append(k)
		elif typeof(mine[k]) != typeof(host[k]) or mine[k] != host[k]:
			differ.append({"key": k, "mine": mine[k], "host": host[k]})
	for k in host:
		if not mine.has(k):
			only_host.append(k)
	return {"mine": mine, "host": host, "only_mine": only_mine, "only_host": only_host, "differ": differ,
		"same": only_mine.is_empty() and only_host.is_empty() and differ.is_empty()}


## 被遮蔽的：同一个键不止一个候选
static func shadows(rows: Array) -> Array:
	return rows.filter(func(r): return String(r["skip"]) == "" and not bool(r["taken"]))


## 文字里的 {记号}
static func tokens(text: String) -> Array:
	var out: Array = []
	for m in TextTemplate.cached_regex("\\{([^{}]*)\\}").search_all(text):
		out.append(m.get_string(1))
	return out


## 一个记号归哪类：format（样式 / 带类型）/ own（自己字段给的）/ outside（只能靠外部上下文）
static func token_kind(token: String, params: Dictionary) -> String:
	var bare := token.get_slice("|", 0)
	if bare in FORMAT_TOKENS:
		return "format"
	for p in TYPED_PREFIX:
		if bare.begins_with(p):
			return "format"
	if params.has(bare):
		return "own"
	return "outside"


## 一段文字：每个记号的来源、值，以及渲染后还剩哪些原样的 {…}（未解析）
static func explain(text: String, obj: Object) -> Dictionary:
	var params := TextParams.of(obj)
	var rows := trace(obj)
	var src := {}
	for r in rows:
		if bool(r["taken"]):
			src[r["key"]] = r["path"]
	var toks: Array = []
	for t in tokens(text):
		var bare := String(t).get_slice("|", 0)
		toks.append({"token": t, "kind": token_kind(String(t), params), "value": params.get(bare), "from": src.get(bare, "")})
	var shown := TextTemplate.render(text, params)
	return {"tokens": toks, "rendered": shown, "left": tokens(shown)}


## 一份资源及其子资源里带 {…} 的文字字段：[{owner_path, field, text}]
static func texts(obj: Object, path: String = "", depth: int = 0) -> Array:
	var out: Array = []
	if obj == null or depth > 6:
		return out
	for p in obj.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var name := String(p["name"])
		var v: Variant = obj.get(name)
		var here := (path + "." if path != "" else "") + name
		if (v is String or v is StringName) and String(v).contains("{"):
			out.append({"owner": obj, "owner_path": path, "field": name, "text": String(v)})
		elif v is Dictionary:
			for k in v:
				if (v[k] is String) and String(v[k]).contains("{"):
					out.append({"owner": obj, "owner_path": path, "field": "%s{%s}" % [name, str(k)], "text": String(v[k])})
		elif v is Array:
			for i in (v as Array).size():
				if (v as Array)[i] is Object:
					out.append_array(texts((v as Array)[i], "%s[%d]" % [here, i], depth + 1))
		elif v is Resource:
			out.append_array(texts(v, here, depth + 1))
	return out


static func look(obj: Object, cfg: Variant = {}) -> Dictionary:
	var why := Mod399Config.from(cfg).why()
	if why != "":
		return {"why": why, "params": TextParams.of(obj)}
	var r := compare(obj)
	r["why"] = ""
	r["rows"] = trace(obj)
	return r
