## MOD-339：塔形层宽推导与核心定位（只读明细）。shape 在配置副本上照 TowerMapConfig.widths 逐层给宽度、居中偏移、可选列，
## 塔顶核心列（顶层多列取中、偶数偏左）、默认撤离层与规则里写的撤离层、单向起始层，再分开说形状拒绝（生成器 shape 返回空）
## 和形状过了但建图失败（形状自查或生成器说明）；placed 读真图每层实占列、核心与撤离点；compare 把两者逐层对照。
## 不重做断边和类型名额；原配置不动。
class_name Mod339Floors
extends RefCounted

const K := preload("res://core/run/mod_339/mod339_keys.gd")


static func copy_of(cfg: TowerMapConfig) -> TowerMapConfig:
	return cfg.duplicate(true) as TowerMapConfig


## {on, why: ok / no_config / shape_refused / shape_problem, note, widths, rows: [{row, width, offset, cols}], core_col,
##  default_extract_rows, rule_extract_rows, one_way, one_way_from_row, cfg}
static func shape(cfg: TowerMapConfig, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	if cfg == null:
		return {"on": true, "why": "no_config"}
	var c := copy_of(cfg)
	var widths := c.widths()
	var rows: Array = []
	for r in widths.size():
		var w := widths[r]
		var offset := (c.base_width - w) >> 1
		var cols: Array = []
		for x in w:
			cols.append(offset + x)
		rows.append({"row": r, "width": w, "offset": offset, "cols": cols})
	var out := {"on": true, "why": "ok", "note": "", "widths": Array(widths), "rows": rows, "core_col": -1,
		"default_extract_rows": Array(c.default_extract_rows()),
		"rule_extract_rows": Array(c.rules.extract_rows) if c.rules != null else [],
		"one_way": c.one_way, "one_way_from_row": maxi(0, c.one_way_from_floor), "cfg": c}
	if not widths.is_empty():
		var top := widths[widths.size() - 1]
		out["core_col"] = ((c.base_width - top) >> 1) + ((top - 1) >> 1)
	var gen := TowerMapGenerator.new()
	var s := gen.shape(c)
	if s == null:
		out["why"] = "shape_refused"
		out["note"] = gen.build_note
		return out
	var why := s.problem()
	if why != "":
		out["why"] = "shape_problem"
		out["note"] = why
	out["shape_rows"] = s.rows.map(func(x: Dictionary) -> Array: return (x["cols"] as Array).duplicate())
	out["shape_goals"] = s.goals.duplicate()
	return out


## 真图逐层：{rows: [{row, cols}], core: [{row, col}], extracts: [{row, col}], one_way_from_row, directed_from}
static func placed(g: MapGraph) -> Dictionary:
	var by_row := {}
	var core: Array = []
	var extracts: Array = []
	for id in g.node_ids():
		var n := g.get_node(id)
		var r := int(n.layout.get("row", -1))
		var col := int(n.layout.get("col", -1))
		if not by_row.has(r):
			by_row[r] = []
		(by_row[r] as Array).append(col)
		if n.type == &"core":
			core.append({"row": r, "col": col, "goal": g.goal_ids.has(id)})
		elif n.type == &"extract":
			extracts.append({"row": r, "col": col})
	var rows: Array = []
	var keys := by_row.keys()
	keys.sort()
	for r in keys:
		var cols: Array = by_row[r]
		cols.sort()
		rows.append({"row": r, "cols": cols})
	extracts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["row"]) * 100 + int(a["col"]) < int(b["row"]) * 100 + int(b["col"]))
	# 最低一层起有向的层间路（-1 = 没有）
	var lowest := -1
	for e in g.edges:
		var ra := int(g.get_node(e.from_id).layout.get("row", -1))
		var rb := int(g.get_node(e.to_id).layout.get("row", -1))
		if ra != rb and e.directed:
			var lo := mini(ra, rb)
			lowest = lo if lowest < 0 else mini(lowest, lo)
	return {"rows": rows, "core": core, "extracts": extracts,
		"one_way": bool(g.layout_meta.get("one_way", false)), "one_way_from_row": int(g.layout_meta.get("one_way_from_row", 0)),
		"directed_from": lowest, "meta_cells": (g.layout_meta.get("cells", []) as Array).duplicate(true)}


## 逐层对照：每层实占列都在可选列里、塔顶核心在推算列（顶层多列时其余格照常铺点，列在 top_others）、撤离点都在规则层、有向路不低于起始层
static func compare(sh: Dictionary, pl: Dictionary) -> Dictionary:
	var rows: Array = []
	var all_ok := true
	var shape_rows: Array = sh.get("rows", [])
	for x in pl["rows"]:
		var r := int(x["row"])
		var allowed: Array = shape_rows[r]["cols"] if r >= 0 and r < shape_rows.size() else []
		var outside: Array = (x["cols"] as Array).filter(func(cc: int) -> bool: return not allowed.has(cc))
		rows.append({"row": r, "allowed": allowed, "used": x["cols"], "outside": outside})
		all_ok = all_ok and outside.is_empty()
	var top := shape_rows.size() - 1
	var core_ok := (pl["core"] as Array).size() == 1 and int(pl["core"][0]["row"]) == top and int(pl["core"][0]["col"]) == int(sh["core_col"])
	var top_others: Array = []
	for x in pl["rows"]:
		if int(x["row"]) == top:
			top_others = (x["cols"] as Array).filter(func(cc: int) -> bool: return cc != int(sh["core_col"]))
	var extract_rows: Array = sh.get("rule_extract_rows", [])
	var extract_ok := true
	for x in pl["extracts"]:
		extract_ok = extract_ok and extract_rows.has(int(x["row"]))
	var dir_ok: bool = not bool(pl["one_way"]) or int(pl["directed_from"]) < 0 or int(pl["directed_from"]) >= int(sh["one_way_from_row"])
	return {"ok": all_ok and core_ok and extract_ok and dir_ok, "rows": rows, "cols_ok": all_ok, "core_ok": core_ok,
		"top_others": top_others, "extract_ok": extract_ok, "one_way_ok": dir_ok}
