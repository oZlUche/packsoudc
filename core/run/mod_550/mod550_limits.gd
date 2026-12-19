## MOD-550 环图手改道路长度与布局校验：在合法实图的副本上逐项改端点布局或上限，
## 自己按环差、环绕槽距和跨环投影（整数分数，不走浮点）判每条路是否超长，与 validate 的 edge_length 逐条比；
## 记下 validate 交给 _validate_roads 的道路集合（应为摘掉传送点后的全部边），并自己数 ring_slots / ring_fill / bands。
## 每个情形都比较校验前后的边集合、边表顺序、整图字典与 graph.version。手改对照不是自然出图缺陷。只读，不改宿主。
class_name Mod550Limits
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["", "small", "medium", "large"]
const SEEDS := [5301, 5302, 5303, 5304, 5305, 5306, 5307, 5308, 5309, 5310]
## 几条布局规则：自己数条数，与宿主比
const LAYOUT_RULES := ["ring_slots", "ring_fill", "bands"]


static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


static func real_map(scale: String, sd: int) -> MapGraph:
	var gen := RingMapGenerator.new()
	return gen.generate(config(scale), sd)


static func copy(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(g.to_dict())


static func key(e: MapEdge) -> String:
	return "%d-%d%s" % [mini(e.from_id, e.to_id), maxi(e.from_id, e.to_id), "p" if e.is_portal() else ""]


static func edge_set(g: MapGraph) -> Array:
	var out: Array = []
	for e in g.edges:
		out.append("%s:%s:%d:%s" % [key(e), String(e.kind), e.action_cost, str(e.directed)])
	out.sort()
	return out


## 第 r 环槽数；表或键缺了返回 -1（宿主那边按调用处的缺省值算）
static func my_slots(g: MapGraph, r: int) -> int:
	var t: Variant = g.layout_meta.get("ring_slots")
	if not (t is Dictionary):
		return -1
	for k in t:
		if str(k) == str(r):
			return int(t[k])
	return -1


static func meta_int(g: MapGraph, k: String, dflt: int) -> int:
	return int(g.layout_meta.get(k, dflt))


## 一条路的两种偏移与采用的上限。槽距用分数 num / den 精确表示：
## 同环 = 环绕距离（den 1）；跨环 = |内环 order * 外环槽数 - 外环 order * 内环槽数| 在外环一圈上的环绕差 / 内环槽数。
static func my_offset(g: MapGraph, a: int, b: int) -> Dictionary:
	var na := g.get_node(a)
	var nb := g.get_node(b)
	var ra := int(na.layout.get("ring", 0))
	var rb := int(nb.layout.get("ring", 0))
	var max_ring := meta_int(g, "edge_max_ring_offset", 1)
	var max_slot := meta_int(g, "edge_max_slot_offset", 1)
	var span := meta_int(g, "edge_max_arc_span", 0)
	var out := {
		"a": a, "b": b, "ring_a": ra, "ring_b": rb, "ring_off": absi(ra - rb),
		"max_ring": max_ring, "missing": not na.layout.has("ring") or not nb.layout.has("ring"),
	}
	var num := 0
	var den := 1
	var lim_num := 0
	var lim_den := 1
	if ra == 0 or rb == 0:
		out["kind"] = "core"
	elif ra == rb:
		out["kind"] = "same"
		var s := maxi(1, my_slots(g, ra))
		var d := absi(int(na.layout["order"]) - int(nb.layout["order"])) % s
		num = mini(d, s - d)
		lim_num = span + 1
	else:
		out["kind"] = "cross"
		var o := na if ra > rb else nb
		var i := nb if ra > rb else na
		var so := my_slots(g, int(o.layout["ring"]))
		var si := my_slots(g, int(i.layout["ring"]))
		so = 1 if so < 0 else so
		si = maxi(1, 1 if si < 0 else si)
		var whole := so * si
		var m := posmod(int(i.layout["order"]) * so - int(o.layout["order"]) * si, whole)
		num = mini(m, whole - m)
		den = si
		lim_num = 2 * max_slot + 1
		lim_den = 2
	out["slot_num"] = num
	out["slot_den"] = den
	out["slot"] = float(num) / float(den)
	out["limit"] = float(lim_num) / float(lim_den) if out["kind"] != "core" else 0.0
	var slot_ok: bool = out["kind"] == "core" or num * lim_den <= lim_num * den
	out["at_limit"] = out["kind"] != "core" and num * lim_den == lim_num * den
	out["ok"] = absi(ra - rb) <= max_ring and slot_ok
	# 宿主的两样：浮点槽距与判定（对照用）
	out["host_slot"] = RingMapGenerator.slot_offset(g, a, b)
	out["host_ok"] = RingMapGenerator.edge_within_limit(g, a, b, max_ring, max_slot)
	return out


static func my_layout(g: MapGraph) -> Dictionary:
	var out := {"ring_slots": 0, "ring_fill": 0, "bands": 0}
	var prev := -1
	for r in range(meta_int(g, "ring_count", 0), 0, -1):
		var s := my_slots(g, r)
		if s < 0:
			continue
		if prev >= 0 and s > prev:
			out["ring_slots"] += 1
		prev = s
	var cap := float(g.layout_meta.get("fill_cap", 1.0))
	var per := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		if not n.layout.has("ring"):
			continue
		var r := int(n.layout["ring"])
		per[r] = int(per.get(r, 0)) + 1
		if r > 0 and n.tier != n.erosion_band:
			out["bands"] += 1
	if cap < 1.0:
		for r in per:
			var s := maxi(0, my_slots(g, int(r)))
			if int(r) > 0 and s > 0 and int(per[r]) > floori(float(s) * cap):
				out["ring_fill"] += 1
	out["per_ring"] = per
	return out


## 一次校验：前后快照、交给 _validate_roads 的道路集合、宿主与自算的超长边、布局规则条数
static func check(g: MapGraph, cfg: RingMapConfig) -> Dictionary:
	var raw0 := str(g.to_dict())
	var set0 := edge_set(g)
	var ver0 := g.version
	var gen := Mod550Gen.new()
	gen.use(cfg)
	var v := MapValidation.new()
	gen.validate(g, v)
	var host_bad: Array = []
	for f: Dictionary in v.failures:
		if StringName(f["rule"]) == &"edge_length":
			var parts := String(f["message"]).split(" ")
			var x := int(parts[0])
			var y := int(parts[2])
			host_bad.append("%d-%d" % [mini(x, y), maxi(x, y)])
	host_bad.sort()
	var want: Array = []
	var mine_bad: Array = []
	var rows := {}
	var at_limit := 0
	var portals := 0
	var float_off := 0
	for e in g.edges:
		if e.is_portal():
			portals += 1
			continue
		var k := key(e)
		want.append(k)
		var o := my_offset(g, e.from_id, e.to_id)
		rows[k] = o
		if not bool(o["ok"]):
			mine_bad.append(k)
		if bool(o["at_limit"]):
			at_limit += 1
		if absf(float(o["host_slot"]) - float(o["slot"])) > 1e-9:
			float_off += 1
	want.sort()
	mine_bad.sort()
	var tally := {}
	for r in v.tally():
		tally[String(r)] = int(v.tally()[r])
	var lay := my_layout(g)
	var bad: Array = []
	if str(host_bad) != str(mine_bad):
		bad.append("超长边：宿主 %s / 自算 %s" % [str(host_bad), str(mine_bad)])
	if gen.calls != 1 or str(gen.roads) != str(want):
		bad.append("交给道路校验的边集合不同（%d 次调用）" % gen.calls)
	for k in rows:
		if bool(rows[k]["ok"]) != bool(rows[k]["host_ok"]):
			bad.append("%s 判定不同" % k)
	for r in LAYOUT_RULES:
		if int(tally.get(r, 0)) != int(lay[r]):
			bad.append("%s 条数：宿主 %d / 自算 %d" % [r, int(tally.get(r, 0)), int(lay[r])])
	var rules: Array = []
	for r in v.rules():
		rules.append(String(r))
	return {
		"rules": rules, "tally": tally, "roads": gen.roads.size(), "portals": portals,
		"host_bad": host_bad, "mine_bad": mine_bad, "rows": rows, "at_limit": at_limit, "float_off": float_off,
		"bad": bad, "same_set": str(set0) == str(edge_set(g)), "same_raw": raw0 == str(g.to_dict()),
		"version_delta": g.version - ver0, "layout": lay,
	}


#region 情形
static func ring_nodes(g: MapGraph, r: int) -> Array:
	var out: Array = []
	for id in g.node_ids():
		var n := g.get_node(id)
		if n.layout.has("ring") and int(n.layout["ring"]) == r:
			out.append(id)
	out.sort_custom(func(x: int, y: int) -> bool: return int(g.get_node(x).layout["order"]) < int(g.get_node(y).layout["order"]))
	return out


static func ring_of(g: MapGraph, id: int) -> int:
	return int(g.get_node(id).layout.get("ring", 0))


## 第 r 环上一条同环路（取 id 最小的那条）
static func same_ring_edge(g: MapGraph, r: int) -> MapEdge:
	var best: MapEdge = null
	for e in g.edges:
		if e.is_portal() or ring_of(g, e.from_id) != r or ring_of(g, e.to_id) != r:
			continue
		if best == null or key(e) < key(best):
			best = e
	return best


static func set_order(g: MapGraph, id: int, order: int) -> void:
	g.get_node(id).layout["order"] = order


static func put_meta(g: MapGraph, k: String, val: Variant) -> void:
	g.layout_meta[k] = val


static func set_slots(g: MapGraph, r: int, s: int) -> void:
	var t: Dictionary = g.layout_meta["ring_slots"]
	for k in t.keys():
		if str(k) == str(r):
			t.erase(k)
	t[r] = s


## 全部边换向：from / to 对调，其余照抄
static func swap_all(g: MapGraph) -> void:
	var old: Array = g.edges.duplicate()
	for e: MapEdge in old:
		g.remove_edge(e)
	for e: MapEdge in old:
		var x := MapEdge.new()
		x.from_id = e.to_id
		x.to_id = e.from_id
		x.kind = e.kind
		x.action_cost = e.action_cost
		x.directed = e.directed
		x.layout = e.layout.duplicate(true)
		g.add_edge(x)


## 跨环路 i(内) - o(外)：挑外环 order，使精确槽距不超上限里最大 / 超上限里最小；找得到恰等 max_slot + 0.5 的优先
static func cross_pick(g: MapGraph) -> Dictionary:
	var max_slot := meta_int(g, "edge_max_slot_offset", 1)
	var best := {}
	for e in g.edges:
		if e.is_portal():
			continue
		var ra := ring_of(g, e.from_id)
		var rb := ring_of(g, e.to_id)
		if ra == rb or ra == 0 or rb == 0:
			continue
		var o := e.from_id if ra > rb else e.to_id
		var i := e.to_id if ra > rb else e.from_id
		var so := my_slots(g, ring_of(g, o))
		var si := my_slots(g, ring_of(g, i))
		var oi := int(g.get_node(i).layout["order"])
		var whole := so * si
		var lim := (2 * max_slot + 1) * si
		var at := -1
		var at_v := -1
		var over := -1
		var over_v := 1 << 30
		for k in so:
			var m := posmod(oi * so - k * si, whole)
			var twice := 2 * mini(m, whole - m)
			if twice <= lim and twice > at_v:
				at_v = twice
				at = k
			if twice > lim and twice < over_v:
				over_v = twice
				over = k
		var exact := at_v == lim
		if best.is_empty() or (exact and not bool(best["exact"])):
			best = {"inner": i, "outer": o, "at": at, "over": over, "exact": exact, "at_v": float(at_v) / float(2 * si), "over_v": float(over_v) / float(2 * si)}
		if exact:
			break
	return best


## 两个相隔最远（环差最大，再看槽距）且不相连的点
static func far_pair(g: MapGraph) -> Array:
	var rc := meta_int(g, "ring_count", 0)
	var inner := ring_nodes(g, 1)
	var outer := ring_nodes(g, rc)
	var a: int = inner[0]
	var best := -1.0
	var pick := -1
	for b: int in outer:
		if g.edge_between(a, b) != null:
			continue
		var s := float(my_offset(g, a, b)["slot"])
		if s > best:
			best = s
			pick = b
	return [a, pick]


## 全部情形：{name, note, focus: [边号], graph, cfg_note}。只在副本上改；base 本身不动
static func scenes(base: MapGraph) -> Array:
	var out: Array = []
	var rc := meta_int(base, "ring_count", 0)
	var span := meta_int(base, "edge_max_arc_span", 0)
	out.append({"name": "原图", "note": "不改", "graph": copy(base), "focus": []})

	# 首尾跨缝：外环一条同环路，两端挪到 0 与 S - (span + 1) / S - (span + 2)
	var se := same_ring_edge(base, rc)
	var s_out := my_slots(base, rc)
	var fk := "%d-%d" % [mini(se.from_id, se.to_id), maxi(se.from_id, se.to_id)]
	for row in [["首尾跨缝·恰等上限", s_out - (span + 1)], ["首尾跨缝·多一格", s_out - (span + 2)]]:
		var g := copy(base)
		set_order(g, se.from_id, 0)
		set_order(g, se.to_id, int(row[1]))
		out.append({"name": row[0], "note": "外环 %d 槽，%d 挪到 0、%d 挪到 %d（跨弧上限 %d）" % [s_out, se.from_id, se.to_id, row[1], span], "graph": g, "focus": [fk]})
	var g2 := copy(base)
	set_order(g2, se.from_id, 2)
	set_order(g2, se.to_id, 2 + span + 2)
	out.append({"name": "不跨缝·多一格", "note": "%d 挪到 2、%d 挪到 %d" % [se.from_id, se.to_id, 4 + span], "graph": g2, "focus": [fk]})

	# 核心：连核心的点改到第 2 环
	var cn := -1
	for n_id in base.neighbors(RingMapGenerator.CORE_ID):
		if cn < 0 or n_id < cn:
			cn = n_id
	var ck := "%d-%d" % [mini(0, cn), maxi(0, cn)]
	var g3 := copy(base)
	g3.get_node(cn).layout["ring"] = 2
	out.append({"name": "核心·邻点改第 2 环", "note": "%d 的环号 1 改 2" % cn, "graph": g3, "focus": [ck]})
	var g4 := copy(g3)
	put_meta(g4, "edge_max_ring_offset", 2)
	out.append({"name": "核心·环差上限放到 2", "note": "同上，再把 edge_max_ring_offset 改 2", "graph": g4, "focus": [ck]})

	# 跨环：恰等 / 多一点
	var cp := cross_pick(base)
	var xk := "%d-%d" % [mini(int(cp["inner"]), int(cp["outer"])), maxi(int(cp["inner"]), int(cp["outer"]))]
	for row in [["跨环·恰等上限" if bool(cp["exact"]) else "跨环·上限内最远", int(cp["at"]), float(cp["at_v"])], ["跨环·多一点", int(cp["over"]), float(cp["over_v"])]]:
		var g := copy(base)
		set_order(g, int(cp["outer"]), int(row[1]))
		out.append({"name": row[0], "note": "外端 %d 挪到 %d，槽距 %.3f" % [int(cp["outer"]), row[1], row[2]], "graph": g, "focus": [xk]})

	# 不同槽数：外环槽数翻倍（order 不动）；内外环倒挂
	var g5 := copy(base)
	set_slots(g5, rc, s_out * 2)
	out.append({"name": "外环槽数翻倍", "note": "第 %d 环 %d 改 %d，点位 order 不动" % [rc, s_out, s_out * 2], "graph": g5, "focus": []})
	var g6 := copy(base)
	set_slots(g6, 1, s_out + 1)
	out.append({"name": "内外环倒挂", "note": "第 1 环槽数改 %d（比外环多）" % (s_out + 1), "graph": g6, "focus": []})

	# 交换端点
	var g7 := copy(base)
	swap_all(g7)
	out.append({"name": "交换端点·原图", "note": "全部边 from / to 对调", "graph": g7, "focus": []})
	var g8 := copy(out[2]["graph"])
	swap_all(g8)
	out.append({"name": "交换端点·跨缝多一格", "note": "跨缝多一格的图再全部对调", "graph": g8, "focus": [fk]})

	# 远距离传送与普通路
	var fp := far_pair(base)
	var pk := "%d-%d" % [mini(int(fp[0]), int(fp[1])), maxi(int(fp[0]), int(fp[1]))]
	var g9 := copy(base)
	g9.connect_nodes(int(fp[0]), int(fp[1]), MapEdge.PORTAL, 2)
	out.append({"name": "远距离传送", "note": "%d（第 1 环）连传送点到 %d（第 %d 环）" % [fp[0], fp[1], rc], "graph": g9, "focus": [pk + "p"]})
	var g10 := copy(base)
	g10.connect_nodes(int(fp[0]), int(fp[1]), &"", 1)
	out.append({"name": "同一对普通路", "note": "同两点连普通路", "graph": g10, "focus": [pk]})
	var g11 := copy(base)
	var last: MapEdge = g11.edges[-1]
	g11.remove_edge(last)
	g11.connect_nodes(int(fp[0]), int(fp[1]), MapEdge.PORTAL, 2)
	g11.add_edge(last)
	out.append({"name": "传送排在路前", "note": "末尾一条路 %s 摘下，接传送点后再接回" % key(last), "graph": g11, "focus": [pk + "p"]})

	# 上限逐项
	for row in [["环差上限 0", "edge_max_ring_offset", 0], ["槽距上限 0", "edge_max_slot_offset", 0], ["跨弧上限 0", "edge_max_arc_span", 0], ["槽距上限 +1", "edge_max_slot_offset", meta_int(base, "edge_max_slot_offset", 1) + 1]]:
		var g := copy(base)
		put_meta(g, row[1], row[2])
		out.append({"name": row[0], "note": "%s 改 %d" % [row[1], row[2]], "graph": g, "focus": []})
	var g12 := copy(out[2]["graph"])
	for k in ["edge_max_ring_offset", "edge_max_slot_offset", "edge_max_arc_span"]:
		g12.layout_meta.erase(k)
	out.append({"name": "缺上限键·跨缝多一格", "note": "三个上限键都删（缺省 1 / 1 / 0）", "graph": g12, "focus": [fk]})

	# 缺失布局
	var g13 := copy(base)
	var lost: int = ring_nodes(base, rc)[0]
	g13.get_node(lost).layout.erase("ring")
	out.append({"name": "缺环号", "note": "外环点 %d 删 layout.ring" % lost, "graph": g13, "focus": []})
	var g14 := copy(out[2]["graph"])
	g14.layout_meta.erase("ring_slots")
	out.append({"name": "缺槽数表·跨缝多一格", "note": "跨缝多一格的图再删 ring_slots", "graph": g14, "focus": [fk]})

	# 填充率
	var cnt := ring_nodes(base, rc).size()
	for row in [["填充率恰等", (float(cnt) + 0.5) / float(s_out)], ["填充率多一个", (float(cnt) - 0.5) / float(s_out)]]:
		var g := copy(base)
		put_meta(g, "fill_cap", row[1])
		out.append({"name": row[0], "note": "外环 %d 点 / %d 槽，fill_cap 改 %.4f" % [cnt, s_out, row[1]], "graph": g, "focus": []})
	var g15 := copy(base)
	set_slots(g15, rc, cnt)
	out.append({"name": "外环填满", "note": "外环槽数改成点数 %d" % cnt, "graph": g15, "focus": []})
	var g16 := copy(g15)
	g16.layout_meta.erase("fill_cap")
	out.append({"name": "外环填满·缺 fill_cap", "note": "同上，再删 fill_cap（缺省 1.0）", "graph": g16, "focus": []})

	# 分档
	var g17 := copy(base)
	var bn: int = ring_nodes(base, rc)[1]
	g17.get_node(bn).tier += 1
	out.append({"name": "分档不符", "note": "外环点 %d 的 tier 加 1" % bn, "graph": g17, "focus": []})
	var g18 := copy(base)
	g18.get_node(RingMapGenerator.CORE_ID).tier += 1
	out.append({"name": "核心分档不符", "note": "核心 tier 加 1", "graph": g18, "focus": []})
	return out


## 一个情形的结果行
static func run_scene(sc: Dictionary, cfg: RingMapConfig) -> Dictionary:
	var g: MapGraph = sc["graph"]
	var r := check(g, cfg)
	var focus: Array = []
	for k: String in sc["focus"]:
		if r["rows"].has(k):
			var o: Dictionary = r["rows"][k]
			focus.append({"edge": k, "ring": "%d/%d" % [o["ring_a"], o["ring_b"]], "ring_off": o["ring_off"], "max_ring": o["max_ring"],
				"slot": o["slot"], "host_slot": o["host_slot"], "limit": o["limit"], "kind": o["kind"], "ok": o["ok"], "host_ok": o["host_ok"],
				"host_flag": r["host_bad"].has(k)})
		else:
			focus.append({"edge": k, "road": false, "in_roads": false})
	return {"name": sc["name"], "note": sc["note"], "focus": focus, "rules": r["rules"], "tally": r["tally"],
		"host_bad": r["host_bad"], "bad": r["bad"], "same_set": r["same_set"], "same_raw": r["same_raw"],
		"version_delta": r["version_delta"], "roads": r["roads"], "portals": r["portals"]}
#endregion


## 实图扫描：每档 SEEDS 张图原样校验 + 全部换向再校验；数恰在上限的边与浮点偏差
static func scan(seeds: Array = SEEDS) -> Array:
	var out: Array = []
	for scale: String in SCALES:
		var cfg := config(scale)
		for sd: int in seeds:
			var g := RingMapGenerator.new().generate(cfg, sd)
			if g == null:
				out.append({"scale": scale, "seed": sd, "made": false})
				continue
			var r := check(g, cfg)
			var kinds := {}
			var at := {}
			var worst := {}
			for k in r["rows"]:
				var o: Dictionary = r["rows"][k]
				var kd: String = o["kind"]
				kinds[kd] = int(kinds.get(kd, 0)) + 1
				if bool(o["at_limit"]):
					at[kd] = int(at.get(kd, 0)) + 1
				worst[kd] = maxf(float(worst.get(kd, 0.0)), float(o["slot"]))
			var sw := copy(g)
			swap_all(sw)
			var r2 := check(sw, cfg)
			out.append({"scale": scale, "seed": sd, "made": true, "edges": r["roads"], "portals": r["portals"],
				"rules": r["rules"], "bad": r["bad"], "kinds": kinds, "at_limit": at, "worst": worst, "float_off": r["float_off"],
				"rings": meta_int(g, "ring_count", 0), "swap_same": str(r2["tally"]) == str(r["tally"]) and r2["bad"].is_empty(),
				"same_set": r["same_set"], "same_raw": r["same_raw"], "version_delta": r["version_delta"]})
	return out


static func look(c: Mod550Config, base: MapGraph, cfg: RingMapConfig) -> Dictionary:
	if c.why() != "":
		return {"shown": false, "why": c.why()}
	var rows: Array = []
	for sc: Dictionary in scenes(base):
		rows.append(run_scene(sc, cfg))
	return {"shown": true, "rows": rows}
