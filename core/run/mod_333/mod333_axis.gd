## MOD-333：沙漏规模切换与中轴附加点落位（只读明细）。scale 在配置副本上换一档规模，给实际层数、宽度、颈部各层收窄后的格、
## 线段列（显式 / 自动）、中轴行列、对侧出口、覆盖规则是否只改了副本；plan 照生成器 shape 的规则推中轴核心与钟房该放哪、
## 连哪几条线段、为什么不放（关闭、单侧无线、下方无空位、中轴被线段占、线段落在收窄层外）；placed 读真图上的附加点。
## 只核生成，不碰双侧出生重标与门禁事件；原配置不动。
class_name Mod333Axis
extends RefCounted

const K := preload("res://core/run/mod_333/mod333_keys.gd")


static func copy_of(cfg: HourglassMapConfig) -> HourglassMapConfig:
	var c := cfg.duplicate(true) as HourglassMapConfig
	c.neck_cols = cfg.neck_cols.duplicate()
	return c


## 换到 [param id] 这一档（空 = 原配置本身）后的形状读数；[param cfg] 不动
static func scale(cfg: HourglassMapConfig, id: StringName, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	if cfg == null:
		return {"on": true, "why": "no_config"}
	var c := copy_of(cfg)
	var found := id == &"" or c.scale_by_id(id) != null
	var rules_before := cfg.rules
	var cov_before := JSON.stringify(cfg.rules.coverage) if cfg.rules != null else ""
	if id != &"":
		c.apply_scale(id)
	var halves: Array = []
	for k in c.half_rows:
		halves.append(c.half_cols(k))
	return {"on": true, "why": "ok" if found else "no_scale", "id": String(id), "found": found, "half_rows": c.half_rows, "width": c.width,
		"neck_rows": c.neck_rows, "rows": c.row_count(), "lanes": c.lane_cols(), "lane_source": "explicit" if not c.neck_cols.is_empty() else "auto",
		"halves": halves, "neck_side": c.half_cols(c.half_rows - 1), "axis_row": c.axis_row(), "axis_col": c.axis_col(), "exits": c.exit_cols(),
		"coverage": c.rules.coverage.duplicate() if c.rules != null else {},
		"rules_copied": c.rules != rules_before, "original_kept": (JSON.stringify(cfg.rules.coverage) if cfg.rules != null else "") == cov_before,
		"cfg": c}


## 照生成器 shape 推中轴附加点：{ok, note, core: {row, col, links} | null, clock: {...} | null, clock_why, up, down, goals}
static func plan(c: HourglassMapConfig) -> Dictionary:
	var gen := HourglassMapGenerator.new()
	var s := gen.shape(c)
	var out := {"ok": s != null, "note": gen.build_note, "core": null, "clock": null, "clock_why": "", "core_where": "none", "up": [], "down": []}
	if s == null:
		return out
	var goals := {}
	for col in s.goals:
		goals[int(col)] = String(s.goals[col])
	out["goals"] = goals
	for x in s.extras:
		if String(x["type"]) == "core":
			out["core"] = {"row": int(x["row"]), "col": int(x["col"]), "links": (x["links"] as Array).duplicate()}
			out["core_where"] = "axis"
		elif String(x.get("event", "")) == String(HourglassMapConfig.CLOCK_ROOM_EVENT):
			out["clock"] = {"row": int(x["row"]), "col": int(x["col"]), "links": (x["links"] as Array).duplicate()}
	if out["core"] == null and goals.values().has("core"):
		out["core_where"] = "last_row"
	var ax := c.axis_col()
	for lane in c.lane_cols():
		if lane < ax:
			(out["up"] as Array).append(lane)
		elif lane > ax:
			(out["down"] as Array).append(lane)
	if out["clock"] == null:
		if not (c.with_core and c.axis_core):
			out["clock_why"] = "no_axis_core"
		elif not c.clock_room:
			out["clock_why"] = "off"
		elif (out["down"] as Array).is_empty():
			out["clock_why"] = "no_lane_below"
		else:
			out["clock_why"] = "no_room_below"
	return out


## 真图上的附加点：{rows: [{id, type, row, col, links: [{id, col}], goal, fixed, event}]}
static func placed(g: MapGraph) -> Dictionary:
	var rows: Array = []
	for id in g.node_ids():
		var n := g.get_node(id)
		if not bool(n.layout.get("axis", false)):
			continue
		var links: Array = []
		for o in g.neighbors(id):
			links.append({"id": o, "col": int(g.get_node(o).layout.get("col", -1)), "type": String(g.get_node(o).type)})
		links.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["col"]) < int(b["col"]))
		rows.append({"id": id, "type": String(n.type), "row": int(n.layout["row"]), "col": int(n.layout["col"]), "links": links,
			"link_cols": links.map(func(l: Dictionary) -> int: return int(l["col"])),
			"goal": g.goal_ids.has(id), "fixed": String(n.layout.get("fixed", "")), "event": String(n.content.get("event", ""))})
	return {"rows": rows}
