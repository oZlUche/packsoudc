## MOD-531：格阵中途撤离点的间距和落位失败。
## 独立推导：自己按可走方向 BFS 量每个候选到已选撤离点的最近步数（到不了记 FAR），按同一随机状态重放
## 「抽目标个数 → 逐轮取最远的一组随机一个 → 没候选就停 → 少于下限失败」，与原 _place_extracts 的所选点、note、返回值和随机状态逐项比；
## 小图再枚举两两间距都够的组合，区分「确实放不下」与「先选的点把后面的位置占掉」。只读，不改宿主。
class_name Mod531Extract
extends RefCounted

const FAR := 1 << 20
const HOURGLASS := "res://data/chapters/clockwork_hourglass.tres"


#region 小工具
static func my_dist(g: MapGraph, from: int) -> Dictionary:
	var dist := {from: 0}
	var q: Array = [from]
	var h := 0
	while h < q.size():
		var id: int = q[h]
		h += 1
		for e in g.edges:
			var n := -1
			if e.from_id == id:
				n = e.to_id
			elif e.to_id == id and not e.directed:
				n = e.from_id
			if n >= 0 and not dist.has(n):
				dist[n] = int(dist[id]) + 1
				q.append(n)
	return dist


static func to_others(g: MapGraph, id: int, others: Array) -> int:
	if others.is_empty():
		return FAR
	var d := my_dist(g, id)
	var best := FAR
	for o in others:
		best = mini(best, int(d.get(int(o), FAR)))
	return best


## 固定点：出生点、终点、layout 里写了 fixed 的
## 反向：从已选撤离点出发到候选的最近步数（到不了记 FAR）
static func from_others(g: MapGraph, id: int, others: Array) -> int:
	var best := FAR
	for o in others:
		best = mini(best, int(my_dist(g, int(o)).get(id, FAR)))
	return best


## 一个候选的两向：正向（候选 → 已选，原入口用的）、反向（已选 → 候选）、较短可达值、状态（未选 / 到得了 / 到不了）
static func dirs_of(g: MapGraph, id: int, placed: Array) -> Array:
	if placed.is_empty():
		return [id, FAR, FAR, FAR, "未选"]
	var f := to_others(g, id, placed)
	var r := from_others(g, id, placed)
	return [id, f, r, mini(f, r), "到不了" if f == FAR else "到得了"]


static func fixed_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.entry_ids:
		out[int(id)] = true
	for id in g.goal_ids:
		out[int(id)] = true
	for id in g.node_ids():
		if g.get_node(id).layout.has("fixed"):
			out[int(id)] = true
	return out


static func rows_of(g: MapGraph) -> Dictionary:
	var out := {}
	var ids: Array = Array(g.node_ids())
	ids.sort()
	for id in ids:
		(out.get_or_add(int(g.get_node(id).layout.get("row", -1)), []) as Array).append(int(id))
	return out


static func candidates(g: MapGraph, rules: LatticeTypeRules) -> Array:
	var fixed := fixed_of(g)
	var by := rows_of(g)
	var out: Array = []
	for r in rules.extract_rows:
		for id in by.get(int(r), []):
			if not fixed.has(int(id)):
				out.append(int(id))
	return out
#endregion


#region 独立推导
static func my_place(g: MapGraph, rules: LatticeTypeRules, rng: RandomNumberGenerator) -> Dictionary:
	var row := {"want": 0, "rounds": [], "placed": [], "note": "", "ok": true, "skipped": false}
	if rules.extract_rows.is_empty() or rules.extract_count.y <= 0:
		row["skipped"] = true
		return row
	var lo := maxi(0, rules.extract_count.x)
	var want := rng.randi_range(lo, maxi(rules.extract_count.x, rules.extract_count.y))
	row["want"] = want
	var fixed := fixed_of(g)
	var by := rows_of(g)
	var placed: Array = []
	for k in want:
		var cands: Array = []
		var low: Array = []
		var best := -1
		var pool: Array = []
		var dirs: Array = []
		for r in rules.extract_rows:
			for id in by.get(int(r), []):
				if fixed.has(int(id)) or placed.has(int(id)):
					continue
				dirs.append(dirs_of(g, int(id), placed))
				var d := to_others(g, int(id), placed)
				if d < rules.extract_min_distance:
					low.append([int(id), d])
					continue
				cands.append([int(id), d])
				if d > best:
					best = d
					pool = [int(id)]
				elif d == best:
					pool.append(int(id))
		var rd := {"k": k, "cands": cands, "low": low, "best": best, "pool": pool, "pick": -1, "dirs": dirs}
		if pool.is_empty():
			(row["rounds"] as Array).append(rd)
			break
		var pick: int = pool[rng.randi_range(0, pool.size() - 1)]
		rd["pick"] = pick
		(row["rounds"] as Array).append(rd)
		placed.append(pick)
	row["placed"] = placed
	if placed.size() < rules.extract_count.x:
		row["ok"] = false
		row["note"] = "撤离点只放下 %d 个，至少要 %d（允许的层 %s、间距 %d）" % [placed.size(), rules.extract_count.x, str(rules.extract_rows), rules.extract_min_distance]
	return row


## 两两都够远（两个方向都量；到不了算够远）的组合：最多能放几个、各大小的组合数（数到 cap 为止）
static func enumerate(g: MapGraph, rules: LatticeTypeRules, cap: int = 200000) -> Dictionary:
	var cands := candidates(g, rules)
	var dist := {}
	for a in cands:
		dist[a] = my_dist(g, int(a))
	var ok := func(a: int, b: int) -> bool:
		return int((dist[a] as Dictionary).get(b, FAR)) >= rules.extract_min_distance \
			and int((dist[b] as Dictionary).get(a, FAR)) >= rules.extract_min_distance
	var box := {"max": 0, "count": {}, "best": [], "n": 0}
	_walk(cands, 0, [], ok, box, cap)
	return {"cands": cands.size(), "max": box["max"], "by_size": box["count"], "example": box["best"], "capped": int(box["n"]) >= cap}


static func _walk(cands: Array, from: int, cur: Array, ok: Callable, box: Dictionary, cap: int) -> void:
	if int(box["n"]) >= cap:
		return
	box["n"] = int(box["n"]) + 1
	if not cur.is_empty():
		var c := cur.size()
		(box["count"] as Dictionary)[c] = int((box["count"] as Dictionary).get(c, 0)) + 1
		if c > int(box["max"]):
			box["max"] = c
			box["best"] = cur.duplicate()
	for i in range(from, cands.size()):
		var fine := true
		for p in cur:
			if not ok.call(int(cands[i]), int(p)):
				fine = false
				break
		if fine:
			cur.append(cands[i])
			_walk(cands, i + 1, cur, ok, box, cap)
			cur.pop_back()
#endregion


#region 宿主
## 原 _place_extracts：按 assign 的开场摆好内部状态后直接调
static func host_place(g: MapGraph, rules: LatticeTypeRules, rng: RandomNumberGenerator) -> Dictionary:
	var a := LatticeTypeAssigner.new()
	a._g = g
	a._rules = rules
	a._rng = rng
	a._fixed = fixed_of(g)
	var by := {}
	for id in g.node_ids():
		var r := int(g.get_node(id).layout.get("row", -1))
		(by.get_or_add(r, [] as Array[int]) as Array[int]).append(id)
	a._by_row = by
	var ok := a._place_extracts()
	var placed: Array = []
	for id in g.node_ids():
		if g.get_node(id).type == &"extract" and not g.goal_ids.has(id) and not g.get_node(id).layout.has("fixed"):
			placed.append(id)
	return {"ok": ok, "note": a.note, "placed": placed, "rng_after": rng.state}


## 原 assign 整体（同一随机状态）：只取返回值、note 与撤离点
static func host_assign(g: MapGraph, rules: LatticeTypeRules, rng: RandomNumberGenerator) -> Dictionary:
	var a := LatticeTypeAssigner.new()
	var ok := a.assign(g, rules, rng)
	var placed: Array = []
	for id in g.node_ids():
		if g.get_node(id).type == &"extract" and not g.goal_ids.has(id) and not g.get_node(id).layout.has("fixed"):
			placed.append(id)
	return {"ok": ok, "note": a.note, "placed": placed}


static func compare(g_dict: Dictionary, rules: LatticeTypeRules, sd: int, st: int) -> Dictionary:
	var r1 := RandomNumberGenerator.new()
	r1.seed = sd
	r1.state = st
	var mine := my_place(MapGraph.from_dict(g_dict), rules, r1)
	var r2 := RandomNumberGenerator.new()
	r2.seed = sd
	r2.state = st
	var h := host_place(MapGraph.from_dict(g_dict), rules, r2)
	var r3 := RandomNumberGenerator.new()
	r3.seed = sd
	r3.state = st
	var whole := host_assign(MapGraph.from_dict(g_dict), rules, r3)
	var bad: Array = []
	var mp: Array = (mine["placed"] as Array).duplicate()
	mp.sort()
	if str(mp) != str(h["placed"]):
		bad.append("撤离点：原 %s，独立 %s" % [h["placed"], mp])
	if String(h["note"]) != String(mine["note"]):
		bad.append("note：原「%s」，独立「%s」" % [h["note"], mine["note"]])
	if bool(h["ok"]) != bool(mine["ok"]):
		bad.append("返回：原 %s，独立 %s" % [h["ok"], mine["ok"]])
	if int(h["rng_after"]) != r1.state:
		bad.append("随机状态不同")
	if bool(whole["ok"]) != bool(mine["ok"]) or (bool(whole["ok"]) and str(whole["placed"]) != str(mp)):
		bad.append("整次分配：原 %s %s，独立 %s %s" % [whole["ok"], whole["placed"], mine["ok"], mp])
	mine["host"] = h
	mine["sorted"] = mp
	mine["gap"] = gap_check(MapGraph.from_dict(g_dict), rules, h["placed"])
	mine["bad"] = bad
	return mine
#endregion


## 成图校验：原 validate 的撤离点两条（只量编号小 → 大一个方向，到不了不算）与独立两向量距
static func gap_check(g: MapGraph, rules: LatticeTypeRules, placed: Array) -> Dictionary:
	for id in placed:
		g.get_node(int(id)).type = &"extract"
	g.layout_meta["type_rules"] = rules.to_meta()
	var v := MapValidation.new()
	LatticeTypeRules.validate(g, v)
	var host_fail: Array = []
	for f: Dictionary in v.failures:
		if StringName(f.get("rule", &"")) in [&"extract_gap", &"extract_row"]:
			host_fail.append(String(f.get("message", "")))
	var close: Array = []
	var pairs: Array = []
	for a in placed:
		var d := my_dist(g, int(a))
		for b in placed:
			if int(a) != int(b) and d.has(int(b)) and int(d[int(b)]) < rules.extract_min_distance:
				close.append([int(a), int(b), int(d[int(b)])])
			if int(a) < int(b):
				var f := int(d.get(int(b), FAR))
				var r := int(my_dist(g, int(b)).get(int(a), FAR))
				pairs.append([int(a), int(b), f, r, mini(f, r)])
	return {"host_fail": host_fail, "close": close, "pairs": pairs}


#region 情形
## 点 [id, 层, 固定?]；边 [a, b, 单向?]；出生点、终点；规则 [允许层, 下限, 上限, 间距]
static func scenes() -> Array:
	var line := [[1, 0], [2, 1], [3, 1], [4, 1], [5, 1], [6, 1], [9, 2]]
	var line_e := [[1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 9]]
	return [
		{"name": "空层", "nodes": line, "edges": line_e, "entries": [1], "goals": [9], "rules": [[3], 1, 1, 2], "seed": 5311},
		{"name": "首选并列", "nodes": line, "edges": line_e, "entries": [1], "goals": [9], "rules": [[1], 1, 1, 2], "seed": 5312},
		{"name": "固定点占位", "nodes": [[1, 0], [2, 1, "shop"], [3, 1], [4, 1], [9, 2]], "edges": [[1, 2], [2, 3], [3, 4], [4, 9]],
			"entries": [1], "goals": [9], "rules": [[1], 2, 2, 2], "seed": 5313},
		{"name": "距离恰等于下限", "nodes": line, "edges": line_e, "entries": [1], "goals": [9], "rules": [[1], 2, 2, 4], "seed": SEED_EXACT},
		{"name": "单向不可达", "nodes": [[1, 0], [2, 1], [3, 1], [4, 1], [9, 2]], "edges": [[1, 4, true], [4, 3, true], [3, 2, true], [2, 9, true]],
			"entries": [1], "goals": [9], "rules": [[1], 2, 2, 2], "seed": SEED_ONEWAY},
		{"name": "低于目标但达到下限", "nodes": line, "edges": line_e, "entries": [1], "goals": [9], "rules": [[1], 1, 4, 3], "seed": 5316},
		{"name": "低于下限", "nodes": line, "edges": line_e, "entries": [1], "goals": [9], "rules": [[1], 3, 3, 3], "seed": 5317},
		{"name": "先选导致后续无位", "nodes": [[1, 0], [2, 1], [3, 1], [4, 1], [5, 1], [6, 1], [9, 2]], "edges": line_e,
			"entries": [1], "goals": [9], "rules": [[1], 3, 3, 2], "seed": SEED_BLOCK},
		{"name": "同组合换种子能放下", "nodes": [[1, 0], [2, 1], [3, 1], [4, 1], [5, 1], [6, 1], [9, 2]], "edges": line_e,
			"entries": [1], "goals": [9], "rules": [[1], 3, 3, 2], "seed": SEED_FIT},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


const SEED_BLOCK := 5304
const SEED_FIT := 5300
const SEED_EXACT := 5301
const SEED_ONEWAY := 5300


static func build(s: Dictionary) -> MapGraph:
	var g := MapGraph.new()
	for n: Array in s["nodes"]:
		var m := MapNode.new()
		m.id = int(n[0])
		m.type = &"battle"
		m.layout = {"row": int(n[1]), "col": int(n[0])}
		if n.size() > 2:
			m.layout["fixed"] = String(n[2])
		g.add_node(m)
	for e: Array in s["edges"]:
		var ed := g.connect_nodes(int(e[0]), int(e[1]))
		if e.size() > 2 and bool(e[2]):
			ed.directed = true
	for id in s["entries"]:
		g.entry_ids.append(int(id))
	for id in s["goals"]:
		g.goal_ids.append(int(id))
	return g


static func rules_of(p: Array) -> LatticeTypeRules:
	var r := LatticeTypeRules.new()
	var rows: Array[int] = []
	for x in p[0]:
		rows.append(int(x))
	r.extract_rows = rows
	r.extract_count = Vector2i(int(p[1]), int(p[2]))
	r.extract_min_distance = int(p[3])
	return r


static func run_scene(s: Dictionary) -> Dictionary:
	var g := build(s)
	var rules := rules_of(s["rules"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s["seed"])
	var c := compare(g.to_dict(), rules, rng.seed, rng.state)
	c["name"] = s["name"]
	c["seed"] = s["seed"]
	c["rules"] = s["rules"]
	c["enum"] = enumerate(g, rules)
	c["gap_min"] = rules.extract_min_distance
	c["kind"] = judge(c, int(rules.extract_count.x))
	return c


## 失败归类：确实放不下 / 先选导致后续无位
static func judge(c: Dictionary, lo: int) -> String:
	if bool(c.get("skipped", false)):
		return "不放"
	if bool(c["ok"]):
		return "放下" if (c["placed"] as Array).size() >= int(c["want"]) else "放下（提示：少于目标）"
	return "先选导致后续无位" if int(c["enum"]["max"]) >= lo else "确实放不下"
#endregion


#region 正式格阵
## 塔与沙漏：原配置，以及把中途撤离点规则加到几层、要 2～3 个的副本
## 正式章节配置与本卡加严的副本分开列：加严下的现象不推为正式章节故障
static func formal(name: String) -> bool:
	return name == "塔·默认" or name == "沙漏·章节原配置"


static func setups() -> Array:
	return ["塔·默认", "塔·中间三层要二到三个", "塔·双向", "沙漏·章节原配置", "沙漏·中间两层要二到三个"]


static func make(name: String) -> Array:
	if name.begins_with("塔"):
		var cfg := TowerMapConfig.sample()
		if name != "塔·默认":
			var mid := floori(cfg.row_count() / 2.0)
			var rows: Array[int] = [mid - 1, mid, mid + 1]
			cfg.rules.extract_rows = rows
			cfg.rules.extract_count = Vector2i(2, 3)
			cfg.rules.extract_min_distance = 3
		if name == "塔·双向":
			cfg.one_way = false
		return [Mod531Tower.new(), cfg]
	var src: Resource = load(HOURGLASS).map_source
	var c: HourglassMapConfig = (src.generator_config as HourglassMapConfig).duplicate(true)
	var gen := Mod531Glass.new()
	if name != "沙漏·章节原配置":
		var n := (gen.shape(c) as LatticeShape).row_count()
		var mid := floori(n / 2.0)
		var rows: Array[int] = [mid - 1, mid]
		c.rules = (c.rules as LatticeTypeRules).duplicate(true)
		c.rules.extract_rows = rows
		c.rules.extract_count = Vector2i(2, 3)
		c.rules.extract_min_distance = 3
	return [gen, c]


static func real(name: String, sd: int) -> Dictionary:
	var m := make(name)
	var gen: LatticeMapGenerator = m[0]
	var made := gen.generate(m[1], sd)
	var snaps: Array = gen.get("snaps")
	var rows: Array = []
	var bad: Array = []
	for sn: Dictionary in snaps:
		var g := MapGraph.from_dict(sn["graph"])
		var c := compare(sn["graph"], sn["rules"], int(sn["rng"]["seed"]), int(sn["rng"]["state"]))
		var cands := candidates(g, sn["rules"])
		c["cands_n"] = cands.size()
		c["gap_min"] = (sn["rules"] as LatticeTypeRules).extract_min_distance
		c["enum"] = enumerate(g, sn["rules"]) if cands.size() <= 18 else {"max": -1, "cands": cands.size(), "by_size": {}, "example": [], "capped": true}
		c["kind"] = judge(c, int((sn["rules"] as LatticeTypeRules).extract_count.x)) if int(c["enum"]["max"]) >= 0 or bool(c["ok"]) else "未枚举"
		bad.append_array(c["bad"])
		rows.append(c)
	if made != null and not rows.is_empty():
		var last: Dictionary = rows.back()
		var got: Array = []
		for id in made.node_ids():
			if made.get_node(id).type == &"extract" and not made.goal_ids.has(id) and not made.get_node(id).layout.has("fixed"):
				got.append(id)
		if not bool(last["ok"]) or str(got) != str(last["sorted"]):
			bad.append("成图撤离点 %s != 最后一次分配 %s" % [got, last["sorted"]])
	return {"name": name, "seed": sd, "made": made != null, "attempts": gen.attempts_used, "note": gen.build_note, "rows": rows, "bad": bad}


static func scan(name: String, start: int, span: int) -> Dictionary:
	var out := {"name": name, "maps": 0, "made": 0, "calls": 0, "skipped": 0, "placed": 0, "short_ok": 0, "fail_none": 0, "fail_order": 0,
		"fail_unknown": 0, "unreach_pick": 0, "unreach_near": 0, "close": 0, "host_gap_fail": 0, "bad": 0, "order_at": []}
	for sd in range(start, start + span):
		var r := real(name, sd)
		out["maps"] += 1
		if r["made"]:
			out["made"] += 1
		out["bad"] += (r["bad"] as Array).size()
		for c: Dictionary in r["rows"]:
			out["calls"] += 1
			match String(c["kind"]):
				"不放":
					out["skipped"] += 1
				"放下":
					out["placed"] += 1
				"放下（提示：少于目标）":
					out["short_ok"] += 1
				"确实放不下":
					out["fail_none"] += 1
				"先选导致后续无位":
					out["fail_order"] += 1
					if (out["order_at"] as Array).size() < 3:
						(out["order_at"] as Array).append(sd)
				_:
					out["fail_unknown"] += 1
			for rd: Dictionary in c["rounds"]:
				if int(rd["k"]) > 0 and int(rd["pick"]) >= 0 and int(rd["best"]) == FAR:
					out["unreach_pick"] += 1
					for dv: Array in rd["dirs"]:
						if int(dv[0]) == int(rd["pick"]) and int(dv[3]) < int(c["gap_min"]):
							out["unreach_near"] += 1
			out["close"] += (c["gap"]["close"] as Array).size()
			out["host_gap_fail"] += (c["gap"]["host_fail"] as Array).size()
	return out
#endregion


static func look(cfg: Mod531Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod531Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	var real_rows: Array = []
	for nm: String in setups():
		real_rows.append(real(nm, 5311))
	return {"rows": rows, "real": real_rows}
