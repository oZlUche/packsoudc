## MOD-395：百科检索结果与当页可见内容。对一次查询，把每一页分成几层各自查一遍：原文、套完占位符、搜索实际看的那层
## （去掉插图与页链接记号、去掉样式）、打开这一页后真正看得到的字（正文 + 相关 + 相关道具 + 配方表）。
## 只读 [Encyclopedia]：不改搜索、不改页、不改点亮；道具名遮挡（MOD-177）不重做。
class_name Mod395Search
extends RefCounted

const K := preload("res://core/run/mod_395/mod395_keys.gd")


static func _has(text: String, q: String) -> bool:
	return q != "" and text.to_lower().contains(q)


## 打开这一页后看得到的字：渲染结果去掉插图记号和 BBCode
static func visible_text(book: Encyclopedia, id: String, ctx: Dictionary = {}) -> String:
	return TextTemplate.strip_bbcode(HelpPageDef.strip_images(book.render(id, ctx)))


## 搜索看的那一层（与 Encyclopedia.search 同一个取法，独立写一遍用来对照）
static func searched_text(book: Encyclopedia, id: String, ctx: Dictionary = {}) -> String:
	return TextTemplate.strip_bbcode(TextTemplate.plain(HelpPageDef.strip_marks(String(book.page(id).get("text", ""))), ctx))


static func _unlit(book: Encyclopedia, id: String) -> bool:
	return String(book.page(id).get("group", "")) == "reaction" and book.reaction_lit.is_valid() \
		and not bool(book.reaction_lit.call(StringName(id.trim_prefix("reaction:"))))


## 一页对一次查询：各层命中与归类
static func row_for(book: Encyclopedia, id: String, q: String, ctx: Dictionary, hit: bool) -> Dictionary:
	var p := book.page(id)
	var raw := String(p.get("text", ""))
	var title_hit := _has(String(p.get("title", "")), q)
	var seen := visible_text(book, id, ctx)
	var r := {"id": id, "title": String(p.get("title", "")), "search_hit": hit, "title_hit": title_hit,
		"raw_hit": _has(raw, q), "template_hit": _has(TextTemplate.plain(raw, ctx), q), "searched_hit": _has(searched_text(book, id, ctx), q),
		"visible_hit": _has(seen, q), "unlit": _unlit(book, id)}
	var kind := "none"
	if hit and title_hit:
		kind = "title"
	elif hit and r["visible_hit"]:
		kind = "body"
	elif hit and r["unlit"]:
		kind = "hidden_unlit"
	elif hit:
		kind = "markup_only"
	elif r["visible_hit"]:
		kind = "visible_unsearched"
	r["kind"] = kind
	return r


## 一次查询的表：命中按原顺序逐页一行；另列「看得到却没搜到」的页；查两次核结果不变；核标题优先、原顺序、不重复
static func table(book: Encyclopedia, query: String, ctx: Dictionary = {}) -> Dictionary:
	var q := query.strip_edges().to_lower()
	var hits := book.search(query, ctx)
	var again := book.search(query, ctx)
	var rows: Array = []
	var missed: Array = []
	var want_title: Array[String] = []
	var want_text: Array[String] = []
	for id in book.ids():
		var r := row_for(book, id, q, ctx, hits.has(id))
		if r["title_hit"]:
			want_title.append(id)
		elif r["searched_hit"]:
			want_text.append(id)
		if r["search_hit"]:
			rows.append(r)
		elif r["kind"] == "visible_unsearched":
			missed.append(r)
	var ordered := want_title.duplicate()
	ordered.append_array(want_text)
	var uniq := {}
	for id in hits:
		uniq[id] = true
	var titles := {}
	for r in rows:
		titles[r["title"]] = int(titles.get(r["title"], 0)) + 1
	var same_title: Array[String] = []
	for k in titles:
		if int(titles[k]) > 1:
			same_title.append(String(k))
	var kinds := {}
	for r in rows:
		kinds[r["kind"]] = int(kinds.get(r["kind"], 0)) + 1
	return {"query": query, "blank": q == "", "hits": hits, "requery_same": hits == again, "order_ok": Array(hits) == Array(ordered),
		"no_dup": uniq.size() == hits.size(), "rows": rows, "missed": missed, "same_title": same_title, "kinds": kinds}


## 一页内容的指纹：核查询前后页没变
static func fingerprint(book: Encyclopedia) -> int:
	var parts: Array = []
	for id in book.ids():
		parts.append(str(book.page(id)))
	return str(parts).hash()


static func detail(book: Encyclopedia, query: String, ctx: Dictionary = {}, cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	var before := fingerprint(book)
	var out := table(book, query, ctx)
	out["pages_unchanged"] = fingerprint(book) == before
	out["on"] = true
	out["why"] = sw["why"]
	return out
