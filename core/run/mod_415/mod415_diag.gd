## MOD-415：多份内容导入的诊断归属。每份输入用原 ContentImporter.import_of 跑（各一张 ImportReport，或像批量导入那样共用一张换来源），
## 合并后独立对照每条诊断的来源、路径、严重度与空结果；再核纯文本、富文本（解析后可见字）与摘要能否定位回原字段。
## 输入只在内存里造，不写盘；上下文按批新建，核隔离重跑不串批。
class_name Mod415Diag
extends RefCounted


## 一批：inputs = [{source, kind, data}]；shared = true 时像 tools/import_content.gd 共用一张报告、只换 source
static func run_batch(inputs: Array, shared: bool = false, ctx: ContentImporter.Context = null) -> Dictionary:
	if ctx == null:
		ctx = ContentImporter.Context.new()
		ctx.strict = true
	var merged := ImportReport.new()
	var rows: Array = []
	for inp in inputs:
		var rep := merged if shared else ImportReport.new()
		var e0 := rep.errors.size()
		var w0 := rep.warnings.size()
		rep.source = String(inp["source"])
		var res: Resource = ContentImporter.import_of(String(inp["kind"]), inp["data"], ctx, rep)
		var errs: Array = rep.errors.slice(e0)
		var warns: Array = rep.warnings.slice(w0)
		rows.append({"source": inp["source"], "kind": inp["kind"], "ok": errs.is_empty(), "got": res != null,
			"cls": (res.get_script().get_global_name() if res != null and res.get_script() != null else ""),
			"errors": errs.size(), "warnings": warns.size(), "entries": errs.map(func(e): return _tag(e, "error")) + warns.map(func(w): return _tag(w, "warning"))})
		if not shared:
			merged.merge(rep)
	var built := rows.filter(func(r: Dictionary) -> bool: return r["got"] and r["ok"]).size()
	return {"rows": rows, "report": merged, "ctx": ctx, "ok": merged.ok(), "built": built,
		"got": rows.filter(func(r: Dictionary) -> bool: return r["got"]).size(),
		"errors": merged.errors.size(), "warnings": merged.warnings.size()}


static func _tag(e: Dictionary, sev: String) -> Dictionary:
	var d := e.duplicate()
	d["sev"] = sev
	return d


## 按诊断路径（a.b、[i]）回到原输入：{ok, value}；空路径 = 整份
static func resolve(data: Variant, path: String) -> Dictionary:
	var cur: Variant = data
	for m in TextTemplate.cached_regex("[^.\\[\\]]+|\\[[0-9]+\\]").search_all(path):
		var p := m.get_string()
		if p.begins_with("["):
			var idx := int(p.substr(1, p.length() - 2))
			if not (cur is Array) or idx >= (cur as Array).size():
				return {"ok": false, "at": p}
			cur = cur[idx]
		elif cur is Dictionary and (cur as Dictionary).has(p):
			cur = cur[p]
		else:
			return {"ok": false, "at": p}
	return {"ok": true, "value": cur}


## 富文本解析后玩家实际看到的字（方括号里不是标签的也原样留下）
static func visible(bb: String) -> String:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.text = bb
	var out := l.get_parsed_text()
	l.free()
	return out


## 合并报告里每条诊断的定位：按来源找回输入，路径能否回到原字段；纯文本 / 富文本可见字里带不带来源与路径
static func locate(batch: Dictionary, inputs: Array) -> Array:
	var by_source := {}
	for inp in inputs:
		by_source[String(inp["source"])] = inp["data"]
	var rep: ImportReport = batch["report"]
	var text_lines := rep.to_text().split("\n")
	var bb_lines := visible(rep.bbcode()).split("\n")
	var out: Array = []
	var all: Array = rep.errors.map(func(e): return _tag(e, "error")) + rep.warnings.map(func(w): return _tag(w, "warning"))
	for i in all.size():
		var e: Dictionary = all[i]
		var src := String(e["source"])
		var path := String(e["path"])
		var r := resolve(by_source[src], path) if by_source.has(src) else {"ok": false, "at": "source"}
		var tl: String = text_lines[i] if i < text_lines.size() else ""
		var bl: String = bb_lines[i] if i < bb_lines.size() else ""
		out.append({"source": src, "path": path, "sev": e["sev"], "known_source": by_source.has(src), "resolves": bool(r["ok"]),
			"text_has": tl.contains(src) and (path == "" or tl.contains(path)), "bb_has_path": path != "" and bl.contains(path), "empty_path": path == "", "bb_has_source": src != "" and bl.contains(src),
			"text_line": tl, "bb_line": bl})
	return out


## 摘要与各级计数是否一致
static func summary_ok(batch: Dictionary) -> bool:
	var rep: ImportReport = batch["report"]
	var e := 0
	var w := 0
	for r in batch["rows"]:
		e += int(r["errors"])
		w += int(r["warnings"])
	return rep.summary() == "%d 条错误，%d 条警告" % [e, w] and e == rep.errors.size() and w == rep.warnings.size()


## 资源目录与用户目录的文件指纹（数量 + 总字节），核不落盘
static func fingerprint() -> Dictionary:
	var acc := {"n": 0, "bytes": 0}
	for root in ["res://data", "user://"]:
		_walk_dir(root, acc)
	return acc


static func _walk_dir(dir: String, acc: Dictionary) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		acc["n"] = int(acc["n"]) + 1
		var fa := FileAccess.open(dir.path_join(f), FileAccess.READ)
		if fa != null:
			acc["bytes"] = int(acc["bytes"]) + fa.get_length()
	for sub in d.get_directories():
		_walk_dir(dir.path_join(sub), acc)


static func look(inputs: Array, cfg: Variant = {}) -> Dictionary:
	var why := Mod415Config.from(cfg).why()
	var b := run_batch(inputs)
	if why != "":
		return {"why": why, "ok": b["ok"], "summary": (b["report"] as ImportReport).summary()}
	return {"why": "", "ok": b["ok"], "rows": b["rows"], "locate": locate(b, inputs), "summary_ok": summary_ok(b)}
