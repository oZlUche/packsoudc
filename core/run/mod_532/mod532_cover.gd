## MOD-532 环图休息与商店的步数覆盖补位：独立按可走方向 BFS 量超距集合、各候选的原记分（从超距点出发走 K 步）
## 与实际覆盖增量（从候选出发走 K 步能盖住几个超距点），独立判能不能改型，逐轮预测原 _enforce_coverage 的改型；
## 合成图直接调原方法，实图由记录用生成器抓未分配类型的整图后用记录用分配器重放（与原分配逐点比类型）。
## 只读，不改宿主。
class_name Mod532Cover
extends RefCounted

const FAR := 1 << 20
const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["", "small", "medium", "large"]


#region 独立量距
## 一步能到的点（单向边只算顺着走的那头），升序去重
static func adj_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = [] as Array[int]
	for e: MapEdge in g.edges:
		if not (out[e.from_id] as Array[int]).has(e.to_id):
			(out[e.from_id] as Array[int]).append(e.to_id)
		if not e.directed and not (out[e.to_id] as Array[int]).has(e.from_id):
			(out[e.to_id] as Array[int]).append(e.from_id)
	for id in out:
		(out[id] as Array[int]).sort()
	return out


static func bfs(adj: Dictionary, starts: Array, limit: int) -> Dictionary:
	var dist := {}
	var queue: Array[int] = []
	for s in starts:
		dist[int(s)] = 0
		queue.append(int(s))
	var head := 0
	while head < queue.size():
		var id := queue[head]
		head += 1
		if int(dist[id]) >= limit:
			continue
		for n: int in adj[id]:
			if not dist.has(n):
				dist[n] = int(dist[id]) + 1
				queue.append(n)
	return dist


## 一张已定类型的图：每个覆盖类型的超距点（算进覆盖的）与高危区免算的点
static func cover_of(g: MapGraph, coverage: Dictionary, threshold: int) -> Dictionary:
	var adj := adj_of(g)
	var out := {}
	var keys: Array = coverage.keys()
	keys.sort()
	for t in keys:
		var k := int(coverage[t])
		var src: Array = []
		for id in g.node_ids():
			if String(g.get_node(id).type) == String(t):
				src.append(id)
		var dist := bfs(adj, src, FAR)
		var unc: Array = []
		var exempt: Array = []
		for id in g.node_ids():
			if int(dist.get(id, FAR)) > k:
				if g.get_node(id).danger <= threshold:
					unc.append(id)
				else:
					exempt.append(id)
		out[String(t)] = {"k": k, "unc": unc, "exempt": exempt}
	return out
#endregion


#region 独立判改型
## 能不能把 id 改成 t：顺序照原 _can_become 的注释（固定、已是必须型、本环新类型到上限、旧类型到下限、高危区、吸收的路线点、路线占比、禁止相邻）。
## 环内个数自己数图，配额自己读配置；路线占比与「吸收」借原方法（路线结构不在本卡）
static func why_not(a: Mod532Typer, adj: Dictionary, id: int, t: String) -> String:
	var g: MapGraph = a._g
	var cfg: RingMapConfig = a._cfg
	if a._fixed.has(id):
		return "固定"
	var n := g.get_node(id)
	var old := String(n.type)
	if old == t:
		return ""
	if a._mandatory.has(old):
		return "已是必须型 " + old
	var r := int(n.layout.get("ring", 0))
	var spec := cfg.spec_for_ring(r)
	var have_new := 0
	var have_old := 0
	for o in g.node_ids():
		if int(g.get_node(o).layout.get("ring", 0)) != r:
			continue
		var ot := String(g.get_node(o).type)
		if ot == t:
			have_new += 1
		if ot == old:
			have_old += 1
	if spec != null and spec.quota.has(t) and have_new >= int(spec.quota[t][1]):
		return "本环 %s 已满 %d" % [t, have_new]
	if spec != null and spec.quota.has(old) and have_old <= int(spec.quota[old][0]):
		return "本环 %s 到下限 %d" % [old, have_old]
	if n.danger > cfg.no_haven_in_danger_above and cfg.coverage.has(t):
		return "高危区"
	if a._absorbed(id) and a._mandatory.has(t):
		return "吸收的路线点"
	if not a._share_allows_leaving(id, old):
		return "路线占比"
	for o: int in adj[id]:
		if MapNodeTypes.pair_forbidden(cfg.no_adjacent, StringName(t), g.get_node(o).type):
			return "与 %d 相邻禁止" % o
	return ""
#endregion


#region 逐轮
## 一轮（picked = 原这轮改的点；-2 = 收尾，原没有再改）：超距集合、原记分、可改的点、独立选点、实际覆盖增量
static func round_of(a: Mod532Typer, t: String, picked: int) -> Dictionary:
	var g: MapGraph = a._g
	var cfg: RingMapConfig = a._cfg
	var k := int(cfg.coverage[t])
	var adj := adj_of(g)
	var cov: Dictionary = cover_of(g, {t: k}, cfg.no_haven_in_danger_above)[t]
	var unc: Array = cov["unc"]
	var gain := {}
	for u in unc:
		for c in bfs(adj, [u], k):
			gain[c] = int(gain.get(c, 0)) + 1
	var best := -1
	var best_gain := 0
	var refused: Array = []
	var cb_bad: Array = []
	var eligible: Array = []
	var already := 0
	for id in g.node_ids():
		var gv := int(gain.get(id, 0))
		if gv <= 0:
			continue
		if String(g.get_node(id).type) == t:
			already += 1
			continue
		var why := why_not(a, adj, id, t)
		if (why == "") != a._can_become(id, StringName(t)):
			cb_bad.append(id)
		if why != "":
			refused.append({"id": id, "gain": gv, "why": why})
			continue
		eligible.append(id)
		if gv > best_gain:
			best = id
			best_gain = gv
	var ties: Array = []
	for id in eligible:
		if int(gain[id]) == best_gain:
			ties.append(id)
	# 实际覆盖增量：从候选出发走 K 步盖住几个超距点（改成 t 之后这几个点距 t 不超过 K）
	var inc := {}
	var real_best := -1
	var real_best_gain := 0
	for id in eligible:
		var reach := bfs(adj, [id], k)
		var n := 0
		for u in unc:
			if reach.has(u):
				n += 1
		inc[id] = n
		if n > real_best_gain:
			real_best = id
			real_best_gain = n
	var above: Array = []
	for f: Dictionary in refused:
		if int(f["gain"]) > best_gain:
			above.append(f)
	refused.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["gain"]) > int(y["gain"]) or (int(x["gain"]) == int(y["gain"]) and int(x["id"]) < int(y["id"])))
	return {"type": t, "k": k, "unc": unc, "exempt": cov["exempt"], "already": already, "pick": best, "gain": best_gain, "host": picked,
		"ties": ties, "refused": refused.slice(0, 6), "refused_n": refused.size(), "above": above, "cb_bad": cb_bad,
		"real_pick": int(inc.get(picked if picked >= 0 else best, 0)), "real_best": real_best, "real_best_gain": real_best_gain}
#endregion


#region 对照与归类
static func check_trace(a: Mod532Typer) -> Array:
	var bad: Array = []
	for r: Dictionary in a.rounds:
		if int(r["pick"]) != int(r["host"]):
			bad.append("%s 一轮：原改 %d，独立选 %d" % [r["type"], r["host"], r["pick"]])
		if not (r["cb_bad"] as Array).is_empty():
			bad.append("%s 判改型与 _can_become 不同：%s" % [r["type"], r["cb_bad"]])
	for e: Dictionary in a.ends:
		if not (e["cb_bad"] as Array).is_empty():
			bad.append("%s 收尾判改型与 _can_become 不同：%s" % [e["type"], e["cb_bad"]])
		var used := 0
		for r: Dictionary in a.rounds:
			if r["type"] == e["type"]:
				used += 1
		if int(e["pick"]) >= 0 and used < a._g.node_count():
			bad.append("%s 收尾：原停了，独立还能改 %d" % [e["type"], e["pick"]])
	return bad


## 归类：无需补位 / 补齐 / 本步未覆盖（无可改善点 / 轮数用完）/ 后续再次丢失；校验另记
static func judge(a: Mod532Typer, final_cov: Dictionary) -> Dictionary:
	var step_left := []
	for e: Dictionary in a.ends:
		if not (e["unc"] as Array).is_empty():
			step_left.append("%s %d 个（%s）" % [e["type"], (e["unc"] as Array).size(), "无可改善点" if int(e["pick"]) < 0 else "轮数用完"])
	var lost := []
	for t: String in final_cov:
		var end_unc: Array = []
		for e: Dictionary in a.ends:
			if e["type"] == t:
				end_unc = e["unc"]
		for u in final_cov[t]["unc"]:
			if not end_unc.has(u):
				lost.append([t, u])
	var kind := "无需补位" if a.rounds.is_empty() else "补齐"
	if not step_left.is_empty():
		kind = "本步未覆盖"
	elif not lost.is_empty():
		kind = "后续再次丢失"
	return {"kind": kind, "step_left": step_left, "lost": lost}


static func host_validate(g: MapGraph, cfg: RingMapConfig) -> Array:
	g.layout_meta["type_rules"] = RingTypeAssigner.rules_from_config(cfg)
	var v := MapValidation.new()
	RingTypeAssigner.validate(g, v)
	var out: Array = []
	for f: Dictionary in v.failures:
		if [&"coverage", &"haven", &"quota"].has(f["rule"]):
			out.append("%s：%s" % [f["rule"], f["message"]])
	return out


static func cov_fail(fails: Array) -> bool:
	for f in fails:
		if String(f).begins_with("coverage"):
			return true
	return false


static func any_unc(cov: Dictionary) -> bool:
	for t in cov:
		if not (cov[t]["unc"] as Array).is_empty():
			return true
	return false
#endregion


#region 合成情形
## 节点 [id, 类型, danger]（都在第 1 环）；边 [a, b] 双向、[a, b, true] 单向
static func scenes() -> Array:
	var line6 := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5]]
	return [
		{"name": "刚好 K 步", "nodes": _row(["rest", "battle", "battle", "battle", "battle"]), "edges": line6.slice(0, 4), "cov": {"rest": 4}},
		{"name": "超一步", "nodes": _row(["rest", "battle", "battle", "battle", "battle", "battle"]), "edges": line6, "cov": {"rest": 4}},
		{"name": "高危区免算", "nodes": _row(["rest", "battle", "battle", "battle", "battle", "battle"], {5: 2}), "edges": line6, "cov": {"rest": 4}},
		{"name": "等收益并列", "nodes": _row(["rest", "battle", "battle", "battle", "battle", "battle", "battle", "battle"]),
			"edges": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7]], "cov": {"rest": 3}},
		{"name": "目标类型互相挤占", "nodes": _row(["battle", "battle", "battle", "battle", "battle"]), "edges": line6.slice(0, 4), "cov": {"rest": 2, "shop": 2}},
		{"name": "固定点不改", "nodes": _row(["rest", "battle", "battle", "battle", "spawn", "battle", "battle"]),
			"edges": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6]], "cov": {"rest": 2}, "fixed": [4]},
		{"name": "配额已满", "nodes": _row(["battle", "battle", "battle", "battle", "battle", "battle", "battle", "battle", "battle"]),
			"edges": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 8]], "cov": {"rest": 1}, "quota": {"rest": [0, 2]}},
		{"name": "无可改善点", "nodes": _row(["rest", "battle", "elite", "elite", "elite", "elite"]), "edges": line6, "cov": {"rest": 2}},
		{"name": "单向边记分反向", "nodes": _row(["rest", "battle", "battle", "battle", "battle", "battle", "battle"]),
			"edges": [[0, 1, true], [1, 2, true], [2, 3, true], [3, 4, true], [4, 5, true], [5, 6, true]], "cov": {"rest": 2}},
		{"name": "后续相邻修正丢失", "nodes": _row(["battle", "battle", "shop", "shop", "battle", "battle"]), "edges": line6,
			"cov": {"shop": 2}, "adjacency": true},
	]


static func _row(types: Array, danger: Dictionary = {}) -> Array:
	var out: Array = []
	for i in types.size():
		out.append([i, types[i], int(danger.get(i, 0))])
	return out


static func build(s: Dictionary) -> Array:
	var g := MapGraph.new()
	for nd: Array in s["nodes"]:
		var n := MapNode.new()
		n.id = int(nd[0])
		n.type = StringName(nd[1])
		n.danger = int(nd[2])
		n.layout = {"ring": 1}
		g.add_node(n)
	for ed: Array in s["edges"]:
		var e := MapEdge.new()
		e.from_id = int(ed[0])
		e.to_id = int(ed[1])
		e.directed = ed.size() > 2 and bool(ed[2])
		g.add_edge(e)
	var cfg := RingMapConfig.new()
	cfg.coverage = (s["cov"] as Dictionary).duplicate()
	cfg.no_haven_in_danger_above = 1
	cfg.no_adjacent = [["elite", "elite"], ["shop", "shop"]]
	var spec := RingSpec.new()
	spec.quota = (s.get("quota", {}) as Dictionary).duplicate()
	cfg.rings = [spec] as Array[RingSpec]
	return [g, cfg]


static func run_scene(s: Dictionary) -> Dictionary:
	var built := build(s)
	var g: MapGraph = built[0]
	var cfg: RingMapConfig = built[1]
	var a := Mod532Typer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5320
	a.prime(g, cfg, rng, s.get("fixed", []))
	a._enforce_coverage()
	if bool(s.get("adjacency", false)):
		a._enforce_adjacency()
	var fin := cover_of(g, cfg.coverage, cfg.no_haven_in_danger_above)
	var bad := check_trace(a)
	var fails := host_validate(g, cfg)
	if cov_fail(fails) != any_unc(fin):
		bad.append("原校验覆盖结论与独立不同：%s" % [fails])
	var j := judge(a, fin)
	return {"name": s["name"], "cov": s["cov"], "rounds": a.rounds, "ends": a.ends, "tail": a.tail, "final": fin, "fails": fails,
		"kind": j["kind"], "step_left": j["step_left"], "lost": j["lost"], "types": Mod532Typer.types_of(g), "bad": bad}
#endregion


#region 实图
static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


## 一次生成：每次走到类型分配都用记录用分配器在同一整图与随机状态上重放，与原分配逐点比类型；逐轮、收尾、后续改掉的喘气处与原校验
static func real(sd: int, scale: String = "") -> Dictionary:
	var cfg := config(scale)
	var gen := Mod532Gen.new()
	var made := gen.generate(cfg, sd)
	var rows: Array = []
	var bad: Array = []
	for i in gen.tries.size():
		var tr_: Dictionary = gen.tries[i]
		var g := MapGraph.from_dict(tr_["graph"])
		var rng := RandomNumberGenerator.new()
		rng.seed = int(tr_["rng"]["seed"])
		rng.state = int(tr_["rng"]["state"])
		var a := Mod532Typer.new()
		a.assign(g, cfg, rng)
		var same: bool = (tr_["typed"] as Dictionary).is_empty() or Mod532Typer.types_of(g) == tr_["typed"]
		if not same:
			bad.append("第 %d 次：重放类型与原分配不同" % (i + 1))
		var tb := check_trace(a)
		for b in tb:
			bad.append("第 %d 次：%s" % [i + 1, b])
		var fin := cover_of(g, cfg.coverage, cfg.no_haven_in_danger_above)
		var fails: Array = []
		var others: Array = []
		for f: Dictionary in tr_["fails"]:
			if [&"coverage", &"haven"].has(f["rule"]):
				fails.append("%s：%s" % [f["rule"], f["message"]])
			else:
				others.append(String(f["rule"]))
		var checked := not (tr_["typed"] as Dictionary).is_empty()
		if checked and cov_fail(fails) != any_unc(fin):
			bad.append("第 %d 次：原校验覆盖结论与独立不同" % (i + 1))
		var j := judge(a, fin)
		rows.append({"try": i + 1, "rounds": a.rounds, "ends": a.ends, "tail": a.tail, "final": fin, "kind": j["kind"],
			"step_left": j["step_left"], "lost": j["lost"], "fails": fails, "others": others, "checked": checked,
			"accepted": checked and (tr_["fails"] as Array).is_empty(), "same": same})
	return {"seed": sd, "scale": scale, "made": made != null, "attempts": gen.attempts_used, "rows": rows, "bad": bad}


static func scan(scale: String, start: int, span: int) -> Dictionary:
	var out := {"scale": scale, "maps": 0, "made": 0, "tries": 0, "rounds": 0, "ties": 0, "above": 0, "real_less": 0,
		"none": 0, "filled": 0, "step_left": 0, "lost": 0, "rej_cov": 0, "rej_haven": 0, "rej_other": 0, "bad": 0,
		"why": {}, "lost_by": {}, "eg_left": -1, "eg_lost": -1, "eg_rej": -1}
	for sd in range(start, start + span):
		var r := real(sd, scale)
		out["maps"] += 1
		out["bad"] += (r["bad"] as Array).size()
		if r["made"]:
			out["made"] += 1
		for row: Dictionary in r["rows"]:
			out["tries"] += 1
			for rd: Dictionary in row["rounds"]:
				out["rounds"] += 1
				if (rd["ties"] as Array).size() > 1:
					out["ties"] += 1
				if not (rd["above"] as Array).is_empty():
					out["above"] += 1
				if int(rd["real_pick"]) < int(rd["real_best_gain"]):
					out["real_less"] += 1
				for f: Dictionary in rd["above"]:
					var w := String(f["why"]).split(" ")[0]
					out["why"][w] = int(out["why"].get(w, 0)) + 1
			match String(row["kind"]):
				"无需补位": out["none"] += 1
				"补齐": out["filled"] += 1
				"本步未覆盖":
					out["step_left"] += 1
					if int(out["eg_left"]) < 0: out["eg_left"] = sd
				"后续再次丢失":
					out["lost"] += 1
					if int(out["eg_lost"]) < 0: out["eg_lost"] = sd
			for tl: Dictionary in row["tail"]:
				var key := "%s→%s（%s）" % [tl["from"], tl["to"], tl["stage"]]
				out["lost_by"][key] = int(out["lost_by"].get(key, 0)) + 1
			if not bool(row["checked"]):
				continue
			if cov_fail(row["fails"]):
				out["rej_cov"] += 1
				if int(out["eg_rej"]) < 0: out["eg_rej"] = sd
			elif not (row["fails"] as Array).is_empty():
				out["rej_haven"] += 1
			elif not (row["others"] as Array).is_empty():
				out["rej_other"] += 1
	return out


static func look(cfg: Mod532Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod532Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	return {"rows": rows}
#endregion
