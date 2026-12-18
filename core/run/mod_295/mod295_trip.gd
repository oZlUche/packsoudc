## MOD-295：手绘地图导入导出的连线保真，只读明细。
##
## [method check_text]：文本 → 原 MapGridText.parse → render → 再 parse，按（行，列）坐标对上号，核点型、危险等级、区号、
## 出生点 / 终点与边集（含跨几环），并核文本是否逐字节相同。格式错误照原解析的报错原样带出（每次只带这一次的）。
## 原解析会静默跳过的写法（不认得的符号、空格、写不成两端的 [links] 行、不认得的段）另列出来，不当成正常图。
## [method check_graph]：图 → render → parse，按 render 排的坐标对上号核同样几项；排不进行列的形态（render 给空）直接报出。
## 只在内存里做：不覆盖编辑器当前图，也不写源文件。
class_name Mod295Trip
extends RefCounted

const K := preload("res://core/run/mod_295/mod295_keys.gd")
const KNOWN_SECTIONS := ["map", "danger", "links"]


## 原解析静默跳过的写法：{symbols: [{row, col, ch}], spaces: [{row, col}], links: [line], sections: [name]}
static func scan(text: String) -> Dictionary:
	var out := {"symbols": [], "spaces": [], "links": [], "sections": []}
	var current := ""
	var map_row := 0
	for raw in text.split("\n"):
		var line := raw.trim_suffix("\r")
		if line.begins_with("[") and line.ends_with("]"):
			current = line.substr(1, line.length() - 2)
			if not KNOWN_SECTIONS.has(current) and not (out["sections"] as Array).has(current):
				(out["sections"] as Array).append(current)
			continue
		if line.strip_edges() == "":
			continue
		if current == "map":
			for x in line.length():
				var ch := line[x]
				if ch == " " or ch == "\t":
					(out["spaces"] as Array).append({"row": map_row, "col": x})
				elif not MapGridText.SYMBOL_TYPES.has(ch) and ch not in [MapGridText.EMPTY, MapGridText.ARC, MapGridText.SPOKE, MapGridText.END_MARK]:
					(out["symbols"] as Array).append({"row": map_row, "col": x, "ch": ch})
			map_row += 1
		elif current == "links":
			var ends := line.split("~")
			var good := ends.size() == 2
			for end in ends:
				var rc := end.strip_edges().split(",")
				if rc.size() != 2 or not rc[0].is_valid_int() or not rc[1].is_valid_int():
					good = false
			if not good:
				(out["links"] as Array).append(line)
	return out


static func _key(p: Vector2i) -> String:
	return "%d,%d" % [p.y, p.x]


## 按坐标的快照：{nodes: {"行,列": {type, danger, zone, entry, goal}}, edges: {"a~b": span}}
static func snapshot(g: MapGraph, place: Dictionary) -> Dictionary:
	var nodes := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		nodes[_key(place[id])] = {"type": String(n.type), "danger": n.danger, "zone": n.zone, "entry": g.entry_ids.has(id), "goal": g.goal_ids.has(id)}
	var edges := {}
	for e in g.edges:
		var a := _key(place[e.from_id])
		var b := _key(place[e.to_id])
		var k := "%s~%s" % ([a, b] if a < b else [b, a])
		edges[k] = int(e.layout.get("span", 1))
	return {"nodes": nodes, "edges": edges}


static func _place_of_parsed(g: MapGraph) -> Dictionary:
	var place := {}
	for id in g.node_ids():
		var lay := g.get_node(id).layout
		place[id] = Vector2i(int(lay["col"]), int(lay["row"]))
	return place


## 两份快照的差：{lost, added, changed: [{at, field, was, now}], edges_lost, edges_added, span_changed}
static func diff(a: Dictionary, b: Dictionary, zones: bool = true) -> Dictionary:
	var out := {"lost": [], "added": [], "changed": [], "edges_lost": [], "edges_added": [], "span_changed": []}
	var na: Dictionary = a["nodes"]
	var nb: Dictionary = b["nodes"]
	for k in na:
		if not nb.has(k):
			(out["lost"] as Array).append(k)
			continue
		for f in ["type", "danger", "zone", "entry", "goal"]:
			if f == "zone" and not zones:
				continue
			if na[k][f] != nb[k][f]:
				(out["changed"] as Array).append({"at": k, "field": f, "was": na[k][f], "now": nb[k][f]})
	for k in nb:
		if not na.has(k):
			(out["added"] as Array).append(k)
	var ea: Dictionary = a["edges"]
	var eb: Dictionary = b["edges"]
	for k in ea:
		if not eb.has(k):
			(out["edges_lost"] as Array).append(k)
		elif int(ea[k]) != int(eb[k]):
			(out["span_changed"] as Array).append({"edge": k, "was": ea[k], "now": eb[k]})
	for k in eb:
		if not ea.has(k):
			(out["edges_added"] as Array).append(k)
	for k in out:
		(out[k] as Array).sort()
	return out


static func _why(d: Dictionary) -> String:
	if not (d["lost"] as Array).is_empty() or not (d["added"] as Array).is_empty():
		return "nodes_lost"
	if not (d["edges_lost"] as Array).is_empty() or not (d["edges_added"] as Array).is_empty() or not (d["span_changed"] as Array).is_empty():
		return "edges_changed"
	if not (d["changed"] as Array).is_empty():
		return "nodes_changed"
	return ""


## 文本往返：{on, why, error, unsupported, text_same, rendered, diff, nodes, edges}
## why：format（原解析失败，error 是原报错）/ reparse_format / unsupported / nodes_lost / edges_changed / nodes_changed / text_changed / ok
static func check_text(text: String, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var g := MapGridText.parse(text)
	var err := MapGridText.last_error
	if g == null:
		return {"on": true, "why": "format", "error": err}
	var s := scan(text)
	var unsupported := false
	for key in s:
		if not (s[key] as Array).is_empty():
			unsupported = true
	var rendered := MapGridText.render(g)
	var back := MapGridText.parse(rendered)
	if back == null:
		return {"on": true, "why": "reparse_format", "error": MapGridText.last_error, "rendered": rendered, "unsupported": s}
	var a := snapshot(g, _place_of_parsed(g))
	var d := diff(a, snapshot(back, _place_of_parsed(back)))
	var why := "unsupported" if unsupported else _why(d)
	if why == "":
		why = "ok" if rendered == text else "text_changed"
	return {"on": true, "why": why, "error": err, "unsupported": s, "text_same": rendered == text, "rendered": rendered, "diff": d,
		"nodes": (a["nodes"] as Dictionary).size(), "edges": (a["edges"] as Dictionary).size()}


## 图往返：{on, why, rendered, diff, again_same}；why：no_graph / unsupported_layout / reparse_format / nodes_lost / edges_changed / nodes_changed / ok
## 区号只在解析出来的图上比（别的形态的区号另有编法）
static func check_graph(graph: MapGraph, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if graph == null:
		return {"on": true, "why": "no_graph"}
	var g := MapGraph.from_dict(graph.to_dict())
	var cells := MapGridText._cells_of(g)
	var rendered := MapGridText.render(g)
	if cells.is_empty() or rendered == "":
		return {"on": true, "why": "unsupported_layout", "layout": String(g.layout_kind)}
	var back := MapGridText.parse(rendered)
	if back == null:
		return {"on": true, "why": "reparse_format", "error": MapGridText.last_error, "rendered": rendered}
	var zones := g.layout_kind == MapGridText.LAYOUT_KIND
	var d := diff(snapshot(g, cells["place"]), snapshot(back, _place_of_parsed(back)), zones)
	var why := _why(d)
	return {"on": true, "why": "ok" if why == "" else why, "rendered": rendered, "diff": d, "again_same": MapGridText.render(back) == rendered}
