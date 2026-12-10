## 事件挂在哪、谁引用它、它接到哪（064 / 091）。Godot 窗口版的事件编辑器和独立程序版（468）共用这一份，
## 两边说法不会对不上。全是静态函数：上下文（[ContentImporter.Context]，里面有盘上的全部事件）由调用方给
extends RefCounted

const RULES_KIND := "node_rules"


## 盘上全部节点规则的 id（升序）
static func rules_ids() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(ContentPaths.AUTHORING_NODE_RULES)
	if d == null:
		return out
	var files := d.get_files()
	files.sort()
	for f in files:
		if f.ends_with(".json"):
			out.append(f.get_basename())
	return out


## 这个事件现在挂在哪些规则的哪些点下：一行一处。从作者数据里读，不是记在事件里的
static func placement(id: String) -> Array[String]:
	var found: Array[String] = []
	for rid in rules_ids():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file(RULES_KIND, rid)))
		if not (parsed is Dictionary):
			continue
		var ebt = (parsed as Dictionary).get("events_by_type", {})
		if not (ebt is Dictionary):
			continue
		for type in ebt:
			var table = ebt[type]
			if table is Dictionary and (table as Dictionary).has(id):
				var w := float(table[id])
				found.append("%s · %s（权重 %s）" % [rid, type, str(int(w)) if w == floorf(w) else str(w)])
		var groups = (parsed as Dictionary).get("event_groups", {})
		if groups is Dictionary:
			for gname in groups:
				var g = groups[gname]
				if g is Dictionary and (g as Dictionary).get("events", {}) is Dictionary and ((g as Dictionary)["events"] as Dictionary).has(id):
					found.append("%s · 组「%s」（每图最多 %d）" % [rid, gname, int((g as Dictionary).get("max_per_map", 1))])
	return found


## 把事件 [param id] 按权重写进某份节点规则的某种点；权重 0 = 摘下。走导入器校验（引用不存在的事件、负权重都会被拦下），
## 写 JSON 与 .tres；写过的文件记进 [param touched]（【保存并同步】带上）。事件本身要先存过，由调用方查
static func attach(ctx: ContentImporter.Context, id: String, rules_id: String, type: String, weight: float, touched: Dictionary) -> ImportReport:
	var report := ImportReport.new()
	report.source = rules_id
	var path := ContentPaths.authoring_file(RULES_KIND, rules_id)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		report.error("", "读不出 %s.json" % rules_id)
		return report
	var data := parsed as Dictionary
	var ebt: Dictionary = data.get("events_by_type", {}) if data.get("events_by_type", {}) is Dictionary else {}
	var table: Dictionary = ebt.get(type, {}) if ebt.get(type, {}) is Dictionary else {}
	if weight > 0.0:
		if weight == floorf(weight):
			table[id] = int(weight)
		else:
			table[id] = weight
		ebt[type] = table
	else:
		table.erase(id)
		if table.is_empty():
			ebt.erase(type)
		else:
			ebt[type] = table
	if ebt.is_empty():
		data.erase("events_by_type")
	else:
		data["events_by_type"] = ebt
	# 和保存事件一样：导入回来校验，再按导出器的格式写
	var built := ContentImporter.import_node_rules(data, ctx, report)
	if not report.ok():
		return report
	if ContentExporter.save(ContentExporter.dump(built), path) != OK:
		report.error("", "写入失败")
		return report
	touched[path] = true     # 467：挂进节点规则也一起同步
	if ResourceSaver.save(built, ContentPaths.asset_file(RULES_KIND, rules_id)) != OK:
		report.warn("", "JSON 存了，但资产写入失败 —— 跑一次 import_content")
	else:
		touched[ContentPaths.asset_file(RULES_KIND, rules_id)] = true
	return report


## 事件链的行：[{depth, text, id}]。先是从 [param def] 出去的（选项 → next_event，递归、防环、最深 6 层），再是「被引用」——
## 别的事件的 next_event、节点规则的表、预设图的节点、章节的开场。id 空 = 不能跳。
## [param def] 是正在编辑的那份（可能还没存），指回它自己按它算
static func chain_lines(ctx: ContentImporter.Context, def: EventDef) -> Array:
	var out: Array = []
	if def == null:
		return out
	out.append({"depth": 0, "text": "%s（%s）" % [def.title if def.title != "" else "（无题）", def.id], "id": String(def.id)})
	_walk_chain(ctx, def, def, 1, [String(def.id)], out)
	var refs := referrers(ctx, String(def.id))
	out.append({"depth": 0, "text": "被引用" + ("：（没有）" if refs.is_empty() else "（%d 处）" % refs.size()), "id": ""})
	for r in refs:
		out.append({"depth": 1, "text": String(r["text"]), "id": String(r.get("id", ""))})
	return out


static func _walk_chain(ctx: ContentImporter.Context, root: EventDef, def: EventDef, depth: int, seen: Array, out: Array) -> void:
	if depth > 6:
		return
	for i in def.options.size():
		var opt := def.options[i] as EventOption
		if opt == null:
			continue
		for o in opt.outcomes:
			if not (o is NextEvent):
				continue
			var nid := String((o as NextEvent).event)
			var target: EventDef = root if nid == String(root.id) else ctx.events.get(StringName(nid), null)
			var label := opt.label if opt.label != "" else "选项 %d" % (i + 1)
			var line := "「%s」→ %s" % [label, nid]
			if target == null:
				line += "（找不到）"
			elif seen.has(nid):
				line += "（回到前面：环）"
			out.append({"depth": depth, "text": line, "id": nid})
			if target != null and not seen.has(nid):
				var next_seen := seen.duplicate()
				next_seen.append(nid)
				_walk_chain(ctx, root, target, depth + 1, next_seen, out)


## 谁引用了这个事件：[{text, id?}]
static func referrers(ctx: ContentImporter.Context, id: String) -> Array:
	var out: Array = []
	for eid in ctx.events:
		if String(eid) == id:
			continue
		var e := ctx.events[eid] as EventDef
		for opt in e.options:
			for o in (opt as EventOption).outcomes:
				if o is NextEvent and String((o as NextEvent).event) == id:
					out.append({"text": "事件 %s 的「%s」" % [eid, (opt as EventOption).label], "id": String(eid)})
	for rid in rules_ids():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file(RULES_KIND, rid)))
		if not (parsed is Dictionary):
			continue
		var ebt = (parsed as Dictionary).get("events_by_type", {})
		if ebt is Dictionary:
			for type in ebt:
				var table = ebt[type]
				if table is Dictionary and (table as Dictionary).has(id):
					out.append({"text": "节点规则 %s · %s（权重 %s）" % [rid, type, str(table[id])]})
	var maps := DirAccess.open(MapPreset.DIR)
	if maps != null:
		for f in maps.get_files():
			if not f.ends_with(".json"):
				continue
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(MapPreset.DIR + "/" + f))
			if not (parsed is Dictionary):
				continue
			var nodes = (parsed as Dictionary).get("nodes", [])
			var rows: Array = nodes if nodes is Array else ((nodes as Dictionary).values() if nodes is Dictionary else [])
			for n in rows:
				if n is Dictionary and String(((n as Dictionary).get("content", {}) as Dictionary).get("event", "")) == id:
					out.append({"text": "预设图 %s 的节点 %s" % [f.get_basename(), str((n as Dictionary).get("id", "?"))]})
	var chapters := DirAccess.open(ContentPaths.AUTHORING_CHAPTERS)
	if chapters != null:
		for f in chapters.get_files():
			if not f.ends_with(".json"):
				continue
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.AUTHORING_CHAPTERS + "/" + f))
			if parsed is Dictionary and String((parsed as Dictionary).get("intro_event", "")) == id:
				out.append({"text": "章节 %s 的开场" % f.get_basename()})
	return out
