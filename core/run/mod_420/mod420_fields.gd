## MOD-420：编辑器字段标签与说明来源。独立读脚本源码里每个导出字段上方的 `##` 注释（自己写的扫描，记有没有隔着分组行），
## 沿父类链找第一个有注释的；再查类专用名（类名.字段）与通用名，与 FieldText.label / help / tip / enum_label 的最终显示对照。
## 调用前后逐个导出字段比值，确认显示不碰序列化。只读：语言临时切换后恢复；不改编辑器、注释与翻译。
class_name Mod420Fields
extends RefCounted

const K := preload("res://core/run/mod_420/mod420_keys.gd")


static func _in(lang: String, fn: Callable) -> Variant:
	var keep := UiText.lang
	if lang != "":
		UiText.lang = lang
	var out: Variant = fn.call()
	UiText.lang = keep
	return out


## 独立扫一份源码：字段名 → {doc, via_group}；"" = 文件头
static func scan(source: String) -> Dictionary:
	var out := {}
	var buf: Array = []
	var via_group := false
	var head_done := false
	var head: Array = []
	for raw in source.split("\n"):
		var s := String(raw).strip_edges()
		if not head_done:
			if s.begins_with("##"):
				head.append(s.substr(2).strip_edges())
				continue
			if s == "" and head.is_empty():
				continue
			head_done = true
		if s.begins_with("##"):
			buf.append(s.substr(2).strip_edges())
			continue
		if s.begins_with("@export_group") or s.begins_with("@export_subgroup") or s.begins_with("@export_category"):
			via_group = not buf.is_empty()
			continue
		if s.begins_with("@export") and s.contains(" var "):
			var name := s.substr(s.find(" var ") + 5).strip_edges()
			for stop in [":", "=", " "]:
				var at := name.find(stop)
				if at > 0:
					name = name.left(at)
			out[name] = {"doc": "\n".join(buf), "via_group": via_group, "lines": buf.size()}
		buf = []
		via_group = false
	out[""] = {"doc": "\n".join(head), "via_group": false, "lines": head.size()}
	return out


## 字段的说明来源（独立）：自己的脚本、父类、没有
static func doc_source(owner: Object, key: String) -> Dictionary:
	var script := owner.get_script() as GDScript if owner != null else null
	var depth := 0
	while script != null:
		var t := scan(script.source_code)
		if t.has(key) and String(t[key]["doc"]) != "":
			return {"from": "self" if depth == 0 else "base", "depth": depth, "doc": t[key]["doc"], "lines": t[key]["lines"], "via_group": t[key]["via_group"]}
		if key == "":
			break
		script = script.get_base_script() as GDScript
		depth += 1
	return {"from": "none", "depth": -1, "doc": "", "lines": 0, "via_group": false}


## 导出字段名（声明顺序）
static func exported(owner: Object) -> Array:
	var out: Array = []
	for p in owner.get_property_list():
		var u := int(p["usage"])
		if u & PROPERTY_USAGE_SCRIPT_VARIABLE and u & PROPERTY_USAGE_STORAGE:
			out.append(String(p["name"]))
	return out


## 一个字段：标签来源、说明来源与最终显示
static func row_for(owner: Object, key: String, lang: String = "zh") -> Dictionary:
	var cls := String(ContentSchema.class_name_of(owner)) if owner != null else ""
	var specific := cls != "" and FieldText.LABELS.has(cls + "." + key)
	var common := FieldText.LABELS.has(key)
	var want_label := key
	var label_from := "raw"
	if lang == "zh":
		if specific:
			want_label = String(FieldText.LABELS[cls + "." + key])
			label_from = "class"
		elif common:
			want_label = String(FieldText.LABELS[key])
			label_from = "common"
	else:
		label_from = "raw_lang"
	var src := doc_source(owner, key)
	var label: String = _in(lang, func() -> String: return FieldText.label(owner, key))
	var help: String = _in(lang, func() -> String: return FieldText.help(owner, key))
	var tip: String = _in(lang, func() -> String: return FieldText.tip(owner, key))
	var cleaned: Array = []
	for line in String(src["doc"]).split("\n"):
		cleaned.append(FieldText._clean("## " + line))
	var plain_doc := "\n".join(cleaned).strip_edges() if src["doc"] != "" else ""
	return {"key": key, "class": cls, "label_from": label_from, "doc_from": src["from"], "doc_lines": src["lines"], "via_group": src["via_group"],
		"label": label, "label_ok": label == want_label, "help": help, "help_from_doc": src["doc"] != "" and help != label,
		"help_ok": help == (plain_doc if plain_doc != "" else label), "tip": tip, "tip_has_key": tip.contains(key), "cjk_in_en_doc": lang == "en" and _has_cjk(help) and help != label,
		"doc_first": plain_doc.split("\n")[0] if plain_doc != "" else ""}


static func _has_cjk(s: String) -> bool:
	for c in s:
		if c.unicode_at(0) > 0x2e7f:
			return true
	return false


## 序列化快照：导出字段的值
static func snapshot(owner: Object) -> String:
	var parts: Array = []
	for k in exported(owner):
		parts.append([k, str(owner.get(k))])
	return str(parts)


## 一个对象全部导出字段（中英）+ 调用前后序列化不变
static func check(owner: Object) -> Dictionary:
	var before := snapshot(owner)
	var rows: Array = []
	for lang in ["zh", "en"]:
		for k in exported(owner):
			rows.append(row_for(owner, k, lang))
	return {"rows": rows, "serial_same": snapshot(owner) == before}


static func detail(owner: Object, cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	var out := check(owner)
	out["on"] = true
	out["why"] = sw["why"]
	return out
