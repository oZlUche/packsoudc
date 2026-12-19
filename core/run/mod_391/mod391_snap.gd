## MOD-391：难度快照（原 ResourceSnapshot.dump → JSON → build）嵌套资源的类型与数值还原。
## 按导出属性清单独立列每层字段名、声明类型、读回类型与值；两边逐路径比，分「相同 / 只是表示变了 / 数值丢了」。
## 只对仓内通用难度定义的副本做，不接正式存读，不改资源或存档格式。
class_name Mod391Snap
extends RefCounted


## 一个对象的全部存档属性，逐层展开成行：{path, decl, got, value}
static func walk(obj: Object, base: String = "") -> Array:
	var rows: Array = []
	if obj == null:
		return rows
	var script := obj.get_script() as Script
	rows.append({"path": base + "@script", "decl": "Script", "got": "String", "value": script.resource_path if script != null else "", "kind": "script"})
	for p in obj.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or int(p["usage"]) & PROPERTY_USAGE_STORAGE == 0:
			continue
		var name := String(p["name"])
		var decl := type_string(int(p["type"]))
		if int(p["type"]) == TYPE_ARRAY and String(p["hint_string"]) != "":
			decl = "Array[%s]" % String(p["hint_string"]).get_slice(":", String(p["hint_string"]).get_slice_count(":") - 1)
		elif int(p["type"]) == TYPE_OBJECT and String(p["class_name"]) != "":
			decl = String(p["class_name"])
		_leaf(rows, base + name, decl, obj.get(name))
	return rows


static func _leaf(rows: Array, path: String, decl: String, v: Variant) -> void:
	if v is Resource:
		rows.append({"path": path, "decl": decl, "got": "Resource", "value": "<res>", "kind": "node"})
		rows.append_array(walk(v, path + "."))
		return
	if v is Array:
		rows.append({"path": path, "decl": decl, "got": "Array" + ("[%s]" % type_string((v as Array).get_typed_builtin()) if (v as Array).is_typed() else ""), "value": "<%d>" % (v as Array).size(), "kind": "node"})
		for i in (v as Array).size():
			_leaf(rows, "%s[%d]" % [path, i], "", (v as Array)[i])
		return
	if v is Dictionary:
		rows.append({"path": path, "decl": decl, "got": "Dictionary", "value": "<%d>" % (v as Dictionary).size(), "kind": "node"})
		for k in v:
			rows.append({"path": "%s{%s}#key" % [path, str(k)], "decl": "", "got": type_string(typeof(k)), "value": str(k), "kind": "key"})
			_leaf(rows, "%s{%s}" % [path, str(k)], "", (v as Dictionary)[k])
		return
	rows.append({"path": path, "decl": decl, "got": type_string(typeof(v)), "value": v, "kind": "leaf"})


## 数值上的同一个东西：数字按浮点比，名字按字符串比
static func _norm(v: Variant) -> Variant:
	if v is int or v is float:
		return float(v)
	if v is StringName:
		return String(v)
	return v


## 逐路径比：same / repr（类型或键类型变了，数值一样）/ lost（数值变了或没了）/ extra（读回多出来的）
static func diff(a_rows: Array, b_rows: Array) -> Array:
	var b_by := {}
	for r in b_rows:
		b_by[r["path"]] = r
	var out: Array = []
	var seen := {}
	for r in a_rows:
		var p: String = r["path"]
		seen[p] = true
		if not b_by.has(p):
			out.append({"path": p, "verdict": "lost", "before": r, "after": null})
			continue
		var b: Dictionary = b_by[p]
		var verdict := "same"
		if String(r["kind"]) == "node":
			verdict = "same" if r["got"] == b["got"] and r["value"] == b["value"] else ("repr" if r["value"] == b["value"] else "lost")
		elif r["got"] == b["got"] and typeof(r["value"]) == typeof(b["value"]) and r["value"] == b["value"]:
			verdict = "same"
		elif typeof(_norm(r["value"])) == typeof(_norm(b["value"])) and _norm(r["value"]) == _norm(b["value"]):
			verdict = "repr"
		else:
			verdict = "lost"
		out.append({"path": p, "verdict": verdict, "before": r, "after": b})
	for r in b_rows:
		if not seen.has(r["path"]):
			out.append({"path": r["path"], "verdict": "extra", "before": null, "after": r})
	return out


## 原拍照会在哪些字段上报脚本错：字典键不是字符串 / 名字（原 _enc 里 String(k) 对整数等没有构造）。
## 报错时这一整个字段拍成 null，读回成空字典（连同同一字典里的字符串键一起没了）。
static func hazards(obj: Object, base: String = "") -> Array:
	var out: Array = []
	for r in walk(obj, base):
		if String(r["kind"]) == "key" and not (String(r["got"]) in ["String", "StringName"]):
			var p := String(r["path"])
			var field := p.get_slice("{", 0)
			if not (field in out):
				out.append(field)
	return out


## 一轮：dump → JSON → build；再拍一次比两轮文本。
## 有 hazards 时默认不调原拍照（免得报脚本错），只返回预测；allow_hazard 为真时照调，用于证据。
static func roundtrip(obj: Object, allow_hazard: bool = false) -> Dictionary:
	var hz := hazards(obj)
	if not hz.is_empty() and not allow_hazard:
		return {"built": null, "skipped": true, "hazards": hz, "rows": [], "count": {"same": 0, "repr": 0, "lost": 0, "extra": 0},
			"round_same": false, "settles": false, "resolve_hit": false}
	var d1 := ResourceSnapshot.dump(obj)
	var t1 := JSON.stringify(d1)
	var built := ResourceSnapshot.build(JSON.parse_string(t1))
	var t2 := JSON.stringify(ResourceSnapshot.dump(built)) if built != null else ""
	var built2 := ResourceSnapshot.build(JSON.parse_string(t2)) if t2 != "" else null
	var t3 := JSON.stringify(ResourceSnapshot.dump(built2)) if built2 != null else ""
	var rows := diff(walk(obj), walk(built))
	var count := {"same": 0, "repr": 0, "lost": 0, "extra": 0}
	for r in rows:
		count[r["verdict"]] = int(count[r["verdict"]]) + 1
	return {"built": built, "skipped": false, "hazards": hz, "text1": t1, "text2": t2, "text3": t3, "rows": rows, "count": count,
		"round_same": t1 == t2, "settles": t2 == t3, "resolve_hit": built != null and JSON.stringify(ResourceSnapshot.dump(obj)) == t1}


## 共享子项：原件里同一个对象出现在几处，读回后是不是还是同一个
static func identity(obj: Object, built: Object, prop: String) -> Dictionary:
	var a: Array = obj.get(prop)
	var b: Array = built.get(prop) if built != null else []
	var shared_before: bool = a.size() >= 2 and a[0] == a[1]
	var shared_after: bool = b.size() >= 2 and b[0] == b[1]
	var cross := false
	for x in a:
		for y in b:
			cross = cross or (x == y)
	return {"shared_before": shared_before, "shared_after": shared_after, "same_object_as_original": cross}


static func look(obj: Object, cfg: Variant = {}) -> Dictionary:
	var why := Mod391Config.from(cfg).why()
	if why != "":
		var built := ResourceSnapshot.build(JSON.parse_string(JSON.stringify(ResourceSnapshot.dump(obj))))
		return {"why": why, "built": built != null}
	var r := roundtrip(obj)
	r["why"] = ""
	return r
