## MOD-417：规则构件的引用还原与复制隔离。沿原 ContentLibrary.parts_for / instance_of 取库里构件、造两份实例，
## 独立跟踪原定义、实例与嵌套资源是不是同一个对象，改一份看另一份和库变不变；再看原导出器什么时候写 "@id"、什么时候内联，
## 读回后实际值是库的还是改过的。只在内存里改，库缓存用后复原（reset 重读），不写盘。
class_name Mod417Parts
extends RefCounted

const META := &"part_ref"


## 库里的每一件：{id, root, filled, cls}
static func lib_rows() -> Array:
	var out: Array = []
	var ids: Array = ContentLibrary.parts().keys().map(func(k) -> String: return String(k))
	ids.sort()
	for id in ids:
		var d: RulePartDef = ContentLibrary.part(StringName(id))
		var p: Resource = d.part()
		out.append({"id": id, "root": String(d.root()), "filled": d.filled(), "cls": String(p.get_script().get_global_name()) if p != null else ""})
	return out


## 一个对象的子资源（只看脚本导出属性里的对象与对象数组）：[{path, obj}]
static func subs(o: Object, path: String = "") -> Array:
	var out: Array = []
	if o == null:
		return out
	for p in ContentSchema.properties_of(o):
		var v: Variant = o.get(p["name"])
		var at := String(p["name"]) if path == "" else path + "." + String(p["name"])
		if v is Resource:
			out.append({"path": at, "obj": v})
			out.append_array(subs(v, at))
		elif v is Array:
			for i in (v as Array).size():
				if v[i] is Resource:
					out.append({"path": "%s[%d]" % [at, i], "obj": v[i]})
					out.append_array(subs(v[i], "%s[%d]" % [at, i]))
	return out


## 两份实例与原定义的关系：本体、子资源是不是同一个；引用标记
static func twins(id: StringName) -> Dictionary:
	var d: RulePartDef = ContentLibrary.part(id)
	var a: Resource = ContentLibrary.instance_of(d)
	var b: Resource = ContentLibrary.instance_of(d)
	var src: Resource = d.part()
	var sa := subs(a)
	var sb := subs(b)
	var ss := subs(src)
	var shared: Array = []
	for i in sa.size():
		if i < sb.size() and is_same(sa[i]["obj"], sb[i]["obj"]):
			shared.append("a=b " + String(sa[i]["path"]))
		if i < ss.size() and is_same(sa[i]["obj"], ss[i]["obj"]):
			shared.append("a=src " + String(sa[i]["path"]))
	var buff_lib: Array = []
	for s in sa:
		if s["obj"] is BuffDef and is_same(s["obj"], ContentLibrary.buffs().get((s["obj"] as BuffDef).id, null)):
			buff_lib.append(String(s["path"]))
	return {"id": String(id), "a": a, "b": b, "src": src, "same_ab": is_same(a, b), "same_src": is_same(a, src), "shared": shared, "subs": sa.size(),
		"buff_is_lib": buff_lib, "ref_a": String(a.get_meta(META, "")), "ref_b": String(b.get_meta(META, "")), "src_has_ref": src.has_meta(META)}


## 原导出器对一个对象写什么（声明类型按库里构件的基类）
static func encode(obj: Object, declared: StringName) -> Variant:
	return ContentExporter._encode_object(declared, obj)


## 改一个数值字段（第一个 float / int 导出属性）：返回 {prop, old, new}；找不到返回 {}
static func bump(o: Object) -> Dictionary:
	for p in ContentSchema.properties_of(o):
		var t := int(p["type"])
		if (t == TYPE_FLOAT or t == TYPE_INT) and int(p["hint"]) != PROPERTY_HINT_ENUM and not String(p["hint_string"]).contains(":"):
			var old: Variant = o.get(p["name"])
			var nv: Variant = (old + 7) if t == TYPE_INT else (float(old) + 0.25)
			o.set(p["name"], nv)
			return {"prop": String(p["name"]), "old": old, "new": nv}
	return {}


## 在隔离副本改一份再导出：写的是 "@id" 还是内联；读回后值是库的还是改过的；另一份与库变没变
static func edit_case(id: StringName) -> Dictionary:
	var t := twins(id)
	var d: RulePartDef = ContentLibrary.part(id)
	var a: Resource = t["a"]
	var b: Resource = t["b"]
	var lib_before := ContentExporter.dump(d.part())
	var b_before := ContentExporter.dump(b)
	var ch := bump(a)
	var enc: Variant = encode(a, d.root())
	var back: Resource = _reimport(enc, d.root())
	var back_val: Variant = back.get(ch["prop"]) if back != null and not ch.is_empty() else null
	var cut: Resource = a.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
	cut.remove_meta(META)
	return {"id": String(id), "changed": ch, "enc": enc, "kept_ref": enc is String, "back_value": back_val,
		"lost_edit": not ch.is_empty() and back_val != null and back_val != ch["new"],
		"b_same": ContentExporter.dump(b) == b_before, "lib_same": ContentExporter.dump(d.part()) == lib_before,
		"dup_keeps_ref": a.duplicate_deep(Resource.DEEP_DUPLICATE_ALL).has_meta(META), "cut_enc": encode(cut, d.root())}


## 用原导入器读回一个编码值（"@id" 或字典），走非严格上下文（到库里找）
static func _reimport(enc: Variant, root: StringName) -> Resource:
	var ctx := ContentImporter.Context.new()
	var rep := ImportReport.new()
	if enc is String and String(enc).begins_with("@"):
		return ContentImporter._resolve_part(root, String(enc).substr(1), "x", ctx, rep) as Resource
	if enc is Dictionary:
		return ContentImporter._make_object(root, enc, "x", ctx, rep) as Resource
	return null


## 一件真实道具：读入后带引用标记的对象、导出时写回的 "@id" 与作者原文对照；读回导出结果后与第一次一致
static func item_trip(item_id: String) -> Dictionary:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file("items", item_id)))
	var ctx := ContentImporter.Context.new()
	var rep := ImportReport.new()
	var def: ItemDef = ContentImporter.import_of("items", raw, ctx, rep)
	var marked: Array = []
	for s in subs(def):
		if (s["obj"] as Resource).has_meta(META):
			marked.append("%s=@%s" % [s["path"], s["obj"].get_meta(META)])
	var out := ContentExporter.dump(def)
	var refs_raw := _refs(raw)
	var refs_out := _refs(out)
	var rep2 := ImportReport.new()
	var again: ItemDef = ContentImporter.import_of("items", JSON.parse_string(JSON.stringify(out)), ContentImporter.Context.new(), rep2)
	return {"id": item_id, "ok": rep.ok() and rep2.ok(), "marked": marked, "refs_raw": refs_raw, "refs_out": refs_out,
		"same_refs": refs_raw == refs_out, "same_dump": ContentExporter.dump(again) == out}


static func _refs(v: Variant) -> Array:
	var out: Array = []
	if v is String and String(v).begins_with("@"):
		out.append(v)
	elif v is Dictionary:
		for k in v:
			out.append_array(_refs(v[k]))
	elif v is Array:
		for x in v:
			out.append_array(_refs(x))
	return out


## 空库：临时把库缓存换成空表，看查询与导出；用后 reset 重读
static func empty_case(obj: Resource, root: StringName) -> Dictionary:
	ContentLibrary.parts()
	ContentLibrary._parts = {}
	var r := {"parts_for": ContentLibrary.parts_for(root).size(), "part": ContentLibrary.part(StringName(String(obj.get_meta(META, "")))) != null,
		"enc": encode(obj, root)}
	ContentLibrary.reset()
	r["restored"] = ContentLibrary.parts().size()
	return r


## 缓存重载：实例造好后 reset 重读库（load 走引擎资源缓存，拿回的可能还是同一个对象），实例仍按 "@id" 写回
static func reload_case(id: StringName) -> Dictionary:
	var before: RulePartDef = ContentLibrary.part(id)
	var inst: Resource = ContentLibrary.instance_of(before)
	ContentLibrary.reset()
	var after: RulePartDef = ContentLibrary.part(id)
	return {"new_def": not is_same(before, after), "same_dump": ContentExporter.dump(before.part()) == ContentExporter.dump(after.part()),
		"enc": encode(inst, after.root()), "inst_vs_lib": ContentExporter.dump(inst) == ContentExporter.dump(after.part())}


static func look(id: StringName, cfg: Variant = {}) -> Dictionary:
	var why := Mod417Config.from(cfg).why()
	if why != "":
		return {"why": why, "has": ContentLibrary.part(id) != null}
	var t := twins(id)
	t.erase("a")
	t.erase("b")
	t.erase("src")
	t["why"] = ""
	t["has"] = true
	return t
