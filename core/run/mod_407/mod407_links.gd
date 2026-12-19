## MOD-407：说明词条匹配与链接目标。独立的文本区间清单：标签外的每段文字里，长词先占、短词只在没被占的地方认；
## 保留词（keep）只占位不成链接。再与 Glossary.terms_in / mark / wrap_terms 的实际结果逐项对照：
## 标记前后纯文本、每个链接的目标 id 与词、标签成对与嵌套、误链（不在区间清单上的链接）、列出却没标出的词（嵌套在长词里）。
## 只读：语言临时切换后恢复；不改词表、不改标记。
class_name Mod407Links
extends RefCounted

const K := preload("res://core/run/mod_407/mod407_keys.gd")


## 文字切成标签外的段：[{start, text}]。没闭合的「[」之后整段当文字
static func segments(text: String) -> Array:
	var out: Array = []
	var at := 0
	while at < text.length():
		var open := text.find("[", at)
		var close := text.find("]", open) if open >= 0 else -1
		if open < 0 or close < 0:
			out.append({"start": at, "text": text.substr(at)})
			break
		out.append({"start": at, "text": text.substr(at, open - at)})
		at = close + 1
	return out


## 区间清单：[{start, end, word, kind: link | keep}]，按位置排
static func spans(text: String, names: Array, keep: Array = []) -> Array:
	var words: Array = []
	for n in names:
		if String(n) != "" and not words.has(String(n)):
			words.append(String(n))
	for k in keep:
		if String(k) != "" and not words.has(String(k)):
			words.append(String(k))
	words.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var out: Array = []
	for seg in segments(text):
		var s: String = seg["text"]
		var taken: Array = []
		for i in s.length():
			taken.append(false)
		for w in words:
			var from := 0
			while true:
				var at := s.find(w, from)
				if at < 0:
					break
				var free := true
				for j in range(at, at + w.length()):
					if taken[j]:
						free = false
						break
				if free:
					for j in range(at, at + w.length()):
						taken[j] = true
					out.append({"start": int(seg["start"]) + at, "end": int(seg["start"]) + at + w.length(), "word": w,
						"kind": "link" if names.has(w) else "keep"})
					from = at + w.length()
				else:
					from = at + 1
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["start"]) < int(b["start"]))
	return out


## 标记结果里的链接：[{target, word}]，按出现先后；另数 url 开闭与嵌套
static func links_in(marked: String) -> Dictionary:
	var out: Array = []
	var depth := 0
	var nested := 0
	var opens := 0
	var closes := 0
	var re := TextTemplate.cached_regex("\\[url=([^\\]]*)\\]|\\[/url\\]")
	var stack: Array = []
	for m in re.search_all(marked):
		if m.get_string(0) == "[/url]":
			closes += 1
			depth -= 1
			if not stack.is_empty():
				var top: Dictionary = stack.pop_back()
				top["word"] = TextTemplate.strip_bbcode(marked.substr(int(top["from"]), m.get_start() - int(top["from"])))
				top.erase("from")
		else:
			opens += 1
			if depth > 0:
				nested += 1
			depth += 1
			var e := {"target": m.get_string(1), "from": m.get_end()}
			out.append(e)
			stack.append(e)
	return {"links": out, "opens": opens, "closes": closes, "nested": nested}


## 一段文字：terms_in 认出的词、mark 的结果，与独立区间清单逐项对照
static func check(text: String, extra: Dictionary = {}, keep: Array[String] = [], lang: String = "") -> Dictionary:
	var l := UiText.lang
	if lang != "":
		UiText.lang = lang
	var terms := Glossary.terms_in(text, extra)
	var marked := Glossary.mark(text, terms, keep)
	UiText.lang = l
	var names: Array = terms.map(func(d: Dictionary) -> String: return String(d["name"]))
	var ids := {}
	for d in terms:
		ids[String(d["name"])] = "term:" + String(d["id"])
	var sp := spans(text, names, keep)
	var want: Array = []
	for s in sp:
		if s["kind"] == "link":
			want.append({"target": ids[s["word"]], "word": s["word"]})
	var got := links_in(marked)
	var targets: Array = (got["links"] as Array).map(func(d: Dictionary) -> Dictionary: return {"target": String(d["target"]), "word": String(d.get("word", ""))})
	var linked_words := {}
	for s in sp:
		if s["kind"] == "link":
			linked_words[s["word"]] = true
	var listed_only: Array = names.filter(func(n: String) -> bool: return not linked_words.has(n))
	var wrong: Array = targets.filter(func(d: Dictionary) -> bool: return not want.has(d))
	return {"terms": names, "spans": sp, "want": want, "got": targets, "same": want == targets, "wrong": wrong,
		"plain_same": TextTemplate.strip_bbcode(marked) == TextTemplate.strip_bbcode(text), "tags_paired": got["opens"] == got["closes"],
		"nested": got["nested"], "listed_only": listed_only, "marked": marked}


static func detail(text: String, extra: Dictionary = {}, keep: Array[String] = [], lang: String = "", cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	var out := check(text, extra, keep, lang)
	out["on"] = true
	out["why"] = sw["why"]
	return out
