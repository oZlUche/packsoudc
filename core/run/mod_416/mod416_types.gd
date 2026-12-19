## MOD-416：注册表里的类型与实例双向对照。独立从分层登记表逐项读「种类 → 类型名 → 脚本」，
## 自己按抽象基类列可选类型、自己爬基类核实例是不是该基类、自己从实例反查登记名；再与原
## ContentSchema.available_types / make / registry_name_of 逐项比。另核类型化数组重建与实例之间的默认值隔离。不登记新脚本。
class_name Mod416Types
extends RefCounted


## 抽象基类 → 它的表（独立从原 ABSTRACT_ROOTS 读，只读）
static func roots() -> Dictionary:
	return ContentSchema.ABSTRACT_ROOTS


## 种类 → 指向它的抽象基类
static func roots_of_kind(kind: StringName) -> Array:
	var out: Array = []
	for r in roots():
		if (roots()[r] as Array).has(kind):
			out.append(r)
	return out


## 自己爬基类
static func chain(script: Script) -> Array:
	var out: Array = []
	var s := script
	while s != null:
		out.append(String(s.get_global_name()))
		s = s.get_base_script()
	return out


## 全部登记项：[{kind, name, path, cls, chain}]
static func entries() -> Array:
	var out: Array = []
	var tables := ContentRegistries.tables()
	for kind in tables:
		for n in tables[kind]:
			var path: String = tables[kind][n]
			var sc := load(path) as Script
			out.append({"kind": kind, "name": n, "path": path, "cls": String(sc.get_global_name()) if sc != null else "", "chain": chain(sc) if sc != null else []})
	return out


## 脚本类名 → 登记过的 [种类:类型名]（多于一个 = 反查有歧义）
static func by_class(es: Array) -> Dictionary:
	var out := {}
	for e in es:
		var k: String = e["cls"]
		if not out.has(k):
			out[k] = []
		(out[k] as Array).append("%s:%s" % [e["kind"], e["name"]])
	return out


## 一个抽象基类：独立可选类型（按表合并、去重、排序）与原 available_types 对照
static func choices(root: StringName) -> Dictionary:
	var mine := {}
	var dup: Array = []
	for kind in roots()[root]:
		for n in ContentRegistries.tables().get(kind, {}):
			if mine.has(n):
				dup.append(String(n))
			mine[n] = true
	var keys: Array = mine.keys().map(func(n) -> String: return String(n))
	keys.sort()
	var host: Array = ContentSchema.available_types(root).map(func(n) -> String: return String(n))
	var host_sorted := host.duplicate()
	host_sorted.sort()
	return {"root": root, "mine": keys, "host": host, "dup": dup, "same_set": host_sorted == keys, "same": host == keys,
		"host_dups": host.size() - keys.size()}


## 一项：原 make 造出来的是不是同一个脚本、是不是该基类；原反查名能不能写回原类型名；独立反查
static func item(e: Dictionary, classes: Dictionary) -> Dictionary:
	var rows: Array = []
	for root in roots_of_kind(e["kind"]):
		var inst: Object = ContentSchema.make(root, e["name"])
		var picked := String(inst.get_script().resource_path) if inst != null and inst.get_script() != null else ""
		rows.append({"root": String(root), "made": inst != null, "same_script": picked == e["path"],
			"is_root": ContentSchema.instance_is(inst, root), "mine_is_root": (e["chain"] as Array).has(String(root))})
	var one: Object = ContentRegistries.instantiate(e["kind"], e["name"])
	var back := String(ContentSchema.registry_name_of(one))
	var named: Array = classes.get(e["cls"], [])
	return {"kind": String(e["kind"]), "name": String(e["name"]), "cls": e["cls"], "roots": rows, "back": back,
		"round_trip": back == String(e["name"]), "ambiguous": named.size() > 1, "also": named, "unnamed": e["cls"] == ""}


## 类型化数组：逐个对象数组属性，原 empty_like 重建后元素类不变；裸数组塞进去会不会被拒
static func typed_arrays(obj: Object) -> Array:
	var out: Array = []
	for p in ContentSchema.properties_of(obj):
		if int(p["type"]) != TYPE_ARRAY:
			continue
		var cur: Variant = obj.get(p["name"])
		if not (cur is Array) or (cur as Array).get_typed_builtin() != TYPE_OBJECT:
			continue
		var like := ContentSchema.empty_like(cur)
		out.append({"prop": String(p["name"]), "elem": String(ContentSchema.array_element_class(cur)),
			"rebuilt_elem": String(ContentSchema.array_element_class(like)), "same_script": like.get_typed_script() == (cur as Array).get_typed_script()})
	return out


## 默认值隔离：同一类型造两份，数组 / 字典 / 子资源是不是同一个引用；改一份另一份变不变（改完复原）
static func isolation(kind: StringName, n: StringName) -> Array:
	var a: Object = ContentRegistries.instantiate(kind, n)
	var b: Object = ContentRegistries.instantiate(kind, n)
	var out: Array = []
	if a == null or b == null:
		return out
	for p in ContentSchema.properties_of(a):
		var key := String(p["name"])
		var va: Variant = a.get(key)
		var vb: Variant = b.get(key)
		if va is Array or va is Dictionary or (va is Object and va != null):
			var leaked := false
			if va is Array:
				var arr := va as Array
				var tb := arr.get_typed_builtin()
				if tb == TYPE_NIL or tb == TYPE_OBJECT:
					var before := (vb as Array).size()
					arr.append(null)
					leaked = (vb as Array).size() != before
					arr.pop_back()
			elif va is Dictionary:
				(va as Dictionary)["__mod416"] = 1
				leaked = (vb as Dictionary).has("__mod416")
				(va as Dictionary).erase("__mod416")
			out.append({"prop": key, "same_ref": is_same(va, vb), "leaked": leaked})
	return out


static func audit() -> Dictionary:
	var es := entries()
	var classes := by_class(es)
	var items: Array = []
	for e in es:
		items.append(item(e, classes))
	var picks: Array = []
	for r in roots():
		picks.append(choices(r))
	var shared: Array = []
	var arrays: Array = []
	for e in es:
		for iso in isolation(e["kind"], e["name"]):
			if bool(iso["same_ref"]) or bool(iso["leaked"]):
				shared.append("%s:%s.%s" % [e["kind"], e["name"], iso["prop"]])
		var inst: Object = ContentRegistries.instantiate(e["kind"], e["name"])
		for ta in typed_arrays(inst):
			arrays.append(ta)
	var orphan_kinds: Array = ContentRegistries.tables().keys().filter(func(k) -> bool: return roots_of_kind(k).is_empty())
	return {"n": es.size(), "items": items, "choices": picks, "shared": shared, "arrays": arrays, "orphan_kinds": orphan_kinds,
		"no_trip": items.filter(func(i: Dictionary) -> bool: return not bool(i["round_trip"])).map(func(i: Dictionary) -> String: return "%s:%s → %s" % [i["kind"], i["name"], i["back"]]),
		"ambiguous": items.filter(func(i: Dictionary) -> bool: return bool(i["ambiguous"])).map(func(i: Dictionary) -> String: return "%s:%s" % [i["kind"], i["name"]]),
		"bad_make": items.filter(func(i: Dictionary) -> bool: return (i["roots"] as Array).any(func(r: Dictionary) -> bool: return not (bool(r["made"]) and bool(r["same_script"]) and bool(r["is_root"])))).map(func(i: Dictionary) -> String: return "%s:%s" % [i["kind"], i["name"]])}


static func look(kind: StringName, n: StringName, cfg: Variant = {}) -> Dictionary:
	var why := Mod416Config.from(cfg).why()
	if why != "":
		return {"why": why, "has": ContentRegistries.has_type(kind, n)}
	var es := entries()
	var e: Array = es.filter(func(x: Dictionary) -> bool: return x["kind"] == kind and x["name"] == n)
	if e.is_empty():
		return {"why": "", "has": false}
	var r := item(e[0], by_class(es))
	r["why"] = ""
	r["has"] = true
	return r
