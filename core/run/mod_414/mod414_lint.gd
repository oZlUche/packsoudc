## MOD-414：说明文字里的可见数字。独立把每段文字切成模板参数（{…}、[key=动作]）、样式参数（已知 BBCode 标签）
## 与正文（含不是标签的方括号、没收口的半截括号），只在正文里找数字；再独立走一遍作者 JSON，列应查的位置（字段、下标、语言），
## 与原 TextLint.scan / message 逐条对照：漏检、误报、路径能不能反查回原字段。不改校验级别，负例只在内存里造。
class_name Mod414Lint
extends RefCounted

## 给人看的说明键（单数：一段字；复数：{语言: 字}）
const KEYS := ["note", "description", "label", "text"]
const LOCALIZED := ["descriptions", "labels", "texts"]
## 也给人看、但不在原检查范围里的键（单列，不算漏检）
const OTHER_SHOWN := ["name", "names", "title", "tip", "hint", "line", "lines", "summary"]
## Godot RichTextLabel 认的标签（样式参数）
const STYLE := ["b", "i", "u", "s", "code", "char", "p", "center", "left", "right", "fill", "indent", "url", "hint", "img", "font", "font_size",
	"opentype_features", "lang", "color", "bgcolor", "fgcolor", "outline_size", "outline_color", "table", "cell", "ul", "ol", "lb", "rb", "lrm", "rlm",
	"lre", "rle", "lro", "rlo", "pdf", "alm", "lri", "rli", "fsi", "pdi", "zwj", "zwnj", "wj", "shy", "wave", "tornado", "shake", "fade", "rainbow", "pulse",
	"dropcap", "br", "hr"]
const HANZI := "〇零一二两三四五六七八九十百千万"


## 切段：[{kind, s}]；kind = param（{…}）/ key（[key=动作]）/ style（标签）/ bracket（不是标签的 […]）/ open（没收口）/ body
static func segments(text: String) -> Array:
	var out: Array = []
	var buf := ""
	var i := 0
	while i < text.length():
		var ch := text[i]
		if ch == "{" or ch == "[":
			var close := "}" if ch == "{" else "]"
			var j := text.find(close, i + 1)
			if j < 0:
				if buf != "":
					out.append({"kind": "body", "s": buf})
					buf = ""
				out.append({"kind": "open", "s": text.substr(i)})
				break
			if buf != "":
				out.append({"kind": "body", "s": buf})
				buf = ""
			var piece := text.substr(i, j - i + 1)
			out.append({"kind": "param" if ch == "{" else _bracket_kind(piece.substr(1, piece.length() - 2)), "s": piece})
			i = j + 1
			continue
		buf += ch
		i += 1
	if buf != "":
		out.append({"kind": "body", "s": buf})
	return out


static func _bracket_kind(inner: String) -> String:
	if TextTemplate.cached_regex("^key=[a-z_]+$").search(inner) != null:
		return "key"
	var name := inner.trim_prefix("/")
	for sep in ["=", " "]:
		var k := name.find(sep)
		if k >= 0:
			name = name.substr(0, k)
	return "style" if STYLE.has(name) else "bracket"


## 可见片段里的数：[{kind, s, seg}]；kind = number（阿拉伯，含负号、小数、百分号）/ color（#色值）/ fullwidth / hanzi
static func numbers(text: String) -> Array:
	var out: Array = []
	for seg in segments(text):
		if not (seg["kind"] in ["body", "bracket", "open"]):
			continue
		var s: String = seg["s"]
		for m in TextTemplate.cached_regex("#[0-9a-fA-F]{3,8}\\b|-?[0-9]+(?:\\.[0-9]+)?%?|[０-９]+|[" + HANZI + "]+").search_all(s):
			var t := m.get_string()
			var kind := "number"
			if t.begins_with("#"):
				kind = "color"
			elif TextTemplate.cached_regex("^[０-９]+$").search(t) != null:
				kind = "fullwidth"
			elif TextTemplate.cached_regex("^[" + HANZI + "]+$").search(t) != null:
				kind = "hanzi"
			out.append({"kind": kind, "s": t, "seg": seg["kind"]})
	return out


## 应查：可见片段里有阿拉伯数字（含色值、全角）；汉字数按原约定不算
static func should_flag(text: String) -> bool:
	return numbers(text).any(func(n: Dictionary) -> bool: return n["kind"] != "hanzi")


## 独立走一遍：{expect: [{path, text, lang, form}], other: [{path, text}], seen: 说明字符串总数}
static func walk(data: Variant, path: String = "") -> Dictionary:
	var acc := {"expect": [], "other": [], "seen": 0}
	_walk(data, path, acc)
	return acc


static func _at(path: String, key: String) -> String:
	return key if path == "" else path + "." + key


static func _take(acc: Dictionary, path: String, text: String, lang: String, form: String) -> void:
	acc["seen"] = int(acc["seen"]) + 1
	if should_flag(text):
		(acc["expect"] as Array).append({"path": path, "text": text, "lang": lang, "form": form})


static func _walk(v: Variant, path: String, acc: Dictionary) -> void:
	if v is Dictionary:
		for k in v:
			var key := String(k)
			var at := _at(path, key)
			var x: Variant = (v as Dictionary)[k]
			if KEYS.has(key) or LOCALIZED.has(key):
				_shown(x, at, "", acc, "plural" if LOCALIZED.has(key) else "single")
			elif OTHER_SHOWN.has(key):
				_other(x, at, acc)
			else:
				_walk(x, at, acc)
	elif v is Array:
		for i in (v as Array).size():
			_walk(v[i], "%s[%d]" % [path, i], acc)


## 说明键下的值：字符串直接查；{语言: …} 逐语言；数组逐项
static func _shown(x: Variant, at: String, lang: String, acc: Dictionary, form: String) -> void:
	if x is String:
		_take(acc, at, x, lang, form)
	elif x is Dictionary:
		for l in x:
			_shown((x as Dictionary)[l], "%s.%s" % [at, String(l)], String(l) if lang == "" else lang, acc, form + "_dict")
	elif x is Array:
		for i in (x as Array).size():
			_shown(x[i], "%s[%d]" % [at, i], lang, acc, form + "_array")


static func _other(x: Variant, at: String, acc: Dictionary) -> void:
	if x is String:
		if should_flag(x):
			(acc["other"] as Array).append({"path": at, "text": x})
	elif x is Dictionary and (x as Dictionary).keys().all(func(l: Variant) -> bool: return String(l) in ["zh", "en"]):
		for l in x:
			_other((x as Dictionary)[l], "%s.%s" % [at, String(l)], acc)
	elif x is Array:
		for i in (x as Array).size():
			_other(x[i], "%s[%d]" % [at, i], acc)
	else:
		_walk(x, at, acc)     # 其他可见键下挂的是一组对象（如台词表）：照常走，里面的说明键照查


## 按原路径写法（a.b、[i]）反查：{ok, value, why}；键里本身带「.」「[」时可能走错或走不到
static func resolve(data: Variant, path: String) -> Dictionary:
	var cur: Variant = data
	var parts := TextTemplate.cached_regex("[^.\\[\\]]+|\\[[0-9]+\\]").search_all(path)
	for m in parts:
		var p := m.get_string()
		if p.begins_with("["):
			var idx := int(p.substr(1, p.length() - 2))
			if not (cur is Array) or idx >= (cur as Array).size():
				return {"ok": false, "why": "no_index", "at": p}
			cur = cur[idx]
		else:
			if not (cur is Dictionary) or not (cur as Dictionary).has(p):
				return {"ok": false, "why": "no_key", "at": p}
			cur = cur[p]
	return {"ok": true, "value": cur}


## 一份数据：原命中与独立应查逐条对照
static func compare(data: Variant, where: String = "x.json") -> Dictionary:
	var mine := walk(data)
	var host := TextLint.scan(data)
	var host_paths := {}
	for h in host:
		host_paths[String(h["path"])] = h
	var mine_paths := {}
	for e in mine["expect"]:
		mine_paths[String(e["path"])] = e
	var miss: Array = []
	var extra: Array = []
	var bad_path: Array = []
	var bad_msg: Array = []
	for p in mine_paths:
		if not host_paths.has(p):
			miss.append(mine_paths[p])
	for p in host_paths:
		var h: Dictionary = host_paths[p]
		if not mine_paths.has(p):
			extra.append(h)
		var r := resolve(data, p)
		if not bool(r["ok"]) or not (r["value"] is String) or String(r["value"]) != String(h["text"]):
			bad_path.append({"path": p, "why": r.get("why", "differs")})
		var msg := TextLint.message(where, h)
		if not (msg.contains(p) and msg.contains(String(h["text"]))) or msg.contains("\n"):
			bad_msg.append({"path": p, "msg": msg})
	return {"host": host, "mine": mine["expect"], "other": mine["other"], "seen": mine["seen"],
		"miss": miss, "extra": extra, "bad_path": bad_path, "bad_msg": bad_msg,
		"same": miss.is_empty() and extra.is_empty() and bad_path.is_empty()}


## 正式作者内容逐份照查
static func scan_all() -> Dictionary:
	var files := 0
	var seen := 0
	var rows: Array = []
	for kind in ContentPaths.ORDER:
		for id in ContentPaths.ids_in(ContentPaths.dirs_of(kind)[0]):
			var where := "%s/%s.json" % [kind, id]
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file(kind, id)))
			var c := compare(parsed, where)
			files += 1
			seen += int(c["seen"])
			if not bool(c["same"]) or not (c["host"] as Array).is_empty() or not (c["other"] as Array).is_empty():
				rows.append({"where": where, "c": c})
	return {"files": files, "seen": seen, "rows": rows, "host_all": TextLint.scan_all().size()}


static func look(text: String, cfg: Variant = {}) -> Dictionary:
	var why := Mod414Config.from(cfg).why()
	if why != "":
		return {"why": why, "host": TextLint.has_bare_number(text)}
	return {"why": "", "host": TextLint.has_bare_number(text), "should": should_flag(text), "segments": segments(text), "numbers": numbers(text)}
