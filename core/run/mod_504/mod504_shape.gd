## MOD-504：格阵形状预检与双端目标的实际落位。
## 原 LatticeShape.problem 只回第一条问题；LatticeMapGenerator.build 预检过了才铺点，首末行全填，单端出生点在首行匀着放，
## 双端在首末行各取「不是终点、离正中最近」的一格（并列取小列）；终点 = 末行目标列（升序）+ 首行目标列；额外点格子已占就跳过。
## 这里在隔离形状上自己列全部预检问题、自己推算入口 / 终点 / 额外点，与原预检、实际铺点和最终校验对照，
## 记下三处各识别了什么；合法形状同种子复跑一次核一致。不重做塔形层宽和沙漏规模推导。只读，不改宿主。
class_name Mod504Shape
extends RefCounted

const HOURGLASS := "res://data/chapters/clockwork_hourglass.tres"
const COLS5: Array[int] = [0, 1, 2, 3, 4]


## 情形：在 5 层 × 5 列全填的基础形上改；legal = 预检应过
static func scenes() -> Array:
	return [
		{"name": "单端两个出生点", "entry": 2},
		{"name": "单端一个出生点", "entry": 1},
		{"name": "双端", "two": true, "goals": {2: "extract"}, "first": {2: "extract"}},
		{"name": "首行目标只剩一位", "two": true, "row0": [0, 1], "first": {0: "extract"}},
		{"name": "首末行同列不同类型", "two": true, "goals": {2: "core"}, "first": {2: "extract"}},
		{"name": "额外点在网格外一列", "extras": [{"row": 2, "col": 5, "type": "rest", "links": [4]}]},
		{"name": "额外点格子已占", "extras": [{"row": 2, "col": 2, "type": "rest", "links": [1]}]},
		{"name": "首行目标类型未知", "two": true, "goals": {2: "core"}, "first": {0: "dragon"}},
		{"name": "末行全是目标的双端", "two": true, "last": [1, 2, 3], "goals": {1: "extract", 2: "extract", 3: "extract"}, "first": {0: "extract"}},
		{"name": "首行目标占满", "two": true, "row0": [0, 1], "first": {0: "extract", 1: "extract"}},
		{"name": "末行目标越界", "goals": {7: "core"}},
		{"name": "首行目标越界", "two": true, "first": {9: "extract"}},
		{"name": "末行目标类型未知", "goals": {2: "dragon"}},
		{"name": "额外点越层", "extras": [{"row": 9, "col": 1, "type": "rest"}]},
		{"name": "额外点类型未知", "extras": [{"row": 2, "col": 5, "type": "dragon"}]},
		{"name": "空行", "empty_row": 2},
		{"name": "非法方向", "orientation": "diagonal"},
		{"name": "出生点放不下", "entry": 9},
		{"name": "只有一层", "rows": 1},
		{"name": "多处问题只报第一条", "goals": {7: "dragon"}, "orientation": "diagonal", "entry": 0},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func make(s: Dictionary) -> LatticeShape:
	var sh := LatticeShape.new()
	sh.kind = &"mod504"
	sh.cols = 5
	var n := int(s.get("rows", 5))
	for r in n:
		var cols: Array[int] = []
		if r == 0 and s.has("row0"):
			cols.assign(s["row0"])
		elif r == n - 1 and s.has("last"):
			cols.assign(s["last"])
		elif r == int(s.get("empty_row", -1)):
			cols = []
		else:
			cols.assign(COLS5)
		sh.add_row(cols)
	sh.goals = (s.get("goals", {2: "core"}) as Dictionary).duplicate()
	sh.goals_first = (s.get("first", {}) as Dictionary).duplicate()
	sh.two_sided = bool(s.get("two", false))
	sh.entry_count = int(s.get("entry", 2))
	sh.orientation = StringName(String(s.get("orientation", "vertical")))
	var xs: Array[Dictionary] = []
	for x: Dictionary in s.get("extras", []):
		xs.append(x.duplicate(true))
	sh.extras = xs
	var rules := LatticeTypeRules.new()
	rules.quota = {}
	rules.coverage = {}
	rules.extract_rows = []
	sh.rules = rules
	return sh


#region 独立计算
## 全部问题（按原预检的先后），每条 [标签, 文字]
static func my_problems(sh: LatticeShape) -> Array:
	var out: Array = []
	if String(sh.kind) == "":
		out.append(["kind", "没有 kind"])
	if sh.rows.size() < 2:
		out.append(["rows", "至少两层"])
		return out
	for r in sh.rows.size():
		if (sh.rows[r]["cols"] as Array).is_empty():
			out.append(["empty_row", "第 %d 层一个格子都没有" % r])
	if sh.goals.is_empty():
		out.append(["goals", "终点那一层得放至少一个东西（核心或撤离点）"])
	var last: Array = sh.rows[sh.rows.size() - 1]["cols"]
	var first: Array = sh.rows[0]["cols"]
	for c in sh.goals:
		if not last.has(int(c)):
			out.append(["goal_col", "终点的列 %d 不在最后一层的格子里" % int(c)])
		if not MapNodeTypes.ALL.has(StringName(String(sh.goals[c]))):
			out.append(["goal_type", "终点的类型 '%s' 认不得" % sh.goals[c]])
	for c in sh.goals_first:
		if not first.has(int(c)):
			out.append(["first_col", "第 0 层终点的列 %d 不在第 0 层的格子里" % int(c)])
	for x in sh.extras:
		var xr := int(x.get("row", -1))
		if xr < 0 or xr >= sh.rows.size() or not MapNodeTypes.ALL.has(StringName(String(x.get("type", "")))):
			out.append(["extra", "另加的点 %s 不对：层号越界或类型认不得" % str(x)])
	if sh.two_sided and first.size() <= sh.goals_first.size():
		out.append(["first_full", "两头出生：第 0 层除了终点没地方放出生点"])
	if sh.entry_count < 1 or sh.entry_count > first.size():
		out.append(["entry", "出生点数 %d 放不进第 0 层的 %d 个格子" % [sh.entry_count, first.size()]])
	if sh.forward_reach < 0 or sh.lateral_span < 0:
		out.append(["reach", "reach / span 不能是负的"])
	if String(sh.orientation) != "vertical" and String(sh.orientation) != "horizontal":
		out.append(["orientation", "orientation 只能是 vertical / horizontal"])
	return out


## 预检没查、到铺点或校验才露出的问题
static func my_late(sh: LatticeShape) -> Array:
	var out: Array = []
	if sh.rows.size() < 2:
		return out
	var last_i := sh.rows.size() - 1
	if sh.two_sided:
		var free_last := 0
		for c in sh.rows[last_i]["cols"]:
			if not sh.goals.has(int(c)):
				free_last += 1
		if free_last == 0:
			out.append(["last_full", "第 %d 层除了终点没地方放出生点" % last_i])
	for c in sh.goals_first:
		if not MapNodeTypes.ALL.has(StringName(String(sh.goals_first[c]))):
			out.append(["first_type", "第 0 层终点类型 '%s' 预检不查" % sh.goals_first[c]])
		if sh.goals.has(c) and String(sh.goals[c]) != String(sh.goals_first[c]):
			out.append(["same_col", "首末行同列 %d：首行写 %s，末行写 %s，类型按列只认末行" % [int(c), sh.goals_first[c], sh.goals[c]]])
	for x in sh.extras:
		var xc := int(x.get("col", -1))
		if xc < 0 or xc >= sh.cols:
			out.append(["extra_col", "另加的点列 %d 在网格宽 %d 之外，预检不查" % [xc, sh.cols]])
	return out


## 离正中最近、不是终点的一格（并列取小列）
static func _mid(cols: Array, goal_cols: Dictionary, width: int) -> int:
	var mid := float(width - 1) / 2.0
	var s := cols.duplicate()
	s.sort()
	var best := -1
	for c in s:
		if goal_cols.has(int(c)):
			continue
		if best < 0 or absf(float(c) - mid) < absf(float(best) - mid):
			best = int(c)
	return best


## 预期的入口 / 终点（[层, 列]），首末行全填时成立
static func my_places(sh: LatticeShape, occupied: Dictionary) -> Dictionary:
	var last := sh.rows.size() - 1
	var row0: Array = (sh.rows[0]["cols"] as Array).duplicate()
	row0.sort()
	var entries: Array = []
	if sh.two_sided:
		entries.append([0, _mid(row0, sh.goals_first, sh.cols)])
		entries.append([last, _mid(sh.rows[last]["cols"], sh.goals, sh.cols)])
	else:
		var k := sh.entry_count
		for i in k:
			var idx: int
			if k > 1:
				idx = int(floor(float(i) * float(row0.size() - 1) / float(k - 1) + 0.5))
			else:
				idx = int(floor(float(row0.size() - 1) / 2.0))
			if not entries.has([0, int(row0[idx])]):
				entries.append([0, int(row0[idx])])
	var goals: Array = []
	var gl: Array = sh.goals.keys().map(func(c: Variant) -> int: return int(c))
	gl.sort()
	for c in gl:
		goals.append([last, c])
	var gf: Array = sh.goals_first.keys().map(func(c: Variant) -> int: return int(c))
	gf.sort()
	for c in gf:
		goals.append([0, c])
	var extras: Array = []
	for x in sh.extras:
		var key := "%d:%d" % [int(x["row"]), int(x["col"])]
		extras.append([int(x["row"]), int(x["col"]), String(x["type"]), "跳过（格子已占）" if occupied.has(key) else "放下"])
	return {"entries": entries, "goals": goals, "extras": extras}
#endregion


static func _rc(g: MapGraph, ids: Array) -> Array:
	return ids.map(func(id: Variant) -> Array: return [int(g.get_node(int(id)).layout["row"]), int(g.get_node(int(id)).layout["col"])])


static func _fails(g: MapGraph, gen: MapGenerator) -> Array:
	var v := MapValidation.new()
	gen.validate(g, v)
	return v.failures.map(func(f: Dictionary) -> String: return "%s：%s" % [f["rule"], f["message"]])


## 隔离生成器跑一次 build（单轮，不重试）
static func host_build(sh: LatticeShape, sd: int) -> Dictionary:
	var gen := Mod504Gen.new()
	gen.given = sh
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var g := gen.build(null, rng)
	if g == null:
		return {"graph": null, "note": gen.build_note}
	return {"graph": g, "note": "", "fails": _fails(g, gen), "dict": str(g.to_dict())}


static func run_scene(s: Dictionary) -> Dictionary:
	var sh := make(s)
	var mine := my_problems(sh)
	var late := my_late(sh)
	var pre := sh.problem()
	var bad: Array = []
	var mine_first := String(mine[0][1]) if not mine.is_empty() else ""
	if pre != mine_first:
		bad.append("预检：原「%s」，独立「%s」" % [pre, mine_first])
	var row := {"name": s["name"], "pre": pre, "mine": mine, "late": late, "build_note": "", "fails": [], "bad": bad}
	if pre != "":
		return row
	var h := host_build(sh, 5041)
	row["build_note"] = h["note"]
	if h["graph"] == null:
		var want_note := ""
		for x: Array in late:
			if x[0] == "last_full":
				want_note = x[1]
		if String(h["note"]) != want_note:
			bad.append("铺点失败说明：原「%s」，独立「%s」" % [h["note"], want_note])
		return row
	var g: MapGraph = h["graph"]
	var occupied := {}
	var axis: Array = []
	for id in g.node_ids():
		var n := g.get_node(id)
		var key := "%d:%d" % [int(n.layout["row"]), int(n.layout["col"])]
		if n.layout.has("axis"):
			axis.append([int(n.layout["row"]), int(n.layout["col"]), String(n.type)])
		else:
			occupied[key] = true
	var want := my_places(sh, occupied)
	var got_entries := _rc(g, g.entry_ids)
	var got_goals := _rc(g, g.goal_ids)
	if str(got_entries) != str(want["entries"]):
		bad.append("入口：原 %s，独立 %s" % [got_entries, want["entries"]])
	if str(got_goals) != str(want["goals"]):
		bad.append("终点：原 %s，独立 %s" % [got_goals, want["goals"]])
	var want_axis: Array = (want["extras"] as Array).filter(func(x: Array) -> bool: return x[3] == "放下").map(func(x: Array) -> Array: return [x[0], x[1], x[2]])
	if str(axis) != str(want_axis):
		bad.append("额外点：原 %s，独立 %s" % [axis, want_axis])
	var goal_types: Array = got_goals.map(func(rc: Array) -> String:
		for id in g.goal_ids:
			var n := g.get_node(id)
			if int(n.layout["row"]) == int(rc[0]) and int(n.layout["col"]) == int(rc[1]):
				return String(n.type)
		return "")
	var again := host_build(make(s), 5041)
	if String(again.get("dict", "")) != String(h["dict"]):
		bad.append("同种子复跑不同")
	row["entries"] = got_entries
	row["goals"] = got_goals
	row["goal_types"] = goal_types
	row["extras"] = want["extras"]
	row["fails"] = h["fails"]
	row["rerun_same"] = String(again.get("dict", "")) == String(h["dict"])
	return row


## 正式沙漏：原形状的预检与独立预检一致，生成整图核入口终点（不重推规模）
static func real(sd: int) -> Dictionary:
	var src: Resource = load(HOURGLASS).map_source
	var gen := MapGeneratorRegistry.create(src.generator_id)
	var sh: LatticeShape = gen.call("shape", src.generator_config)
	var mine := my_problems(sh)
	var bad: Array = []
	if sh.problem() != (String(mine[0][1]) if not mine.is_empty() else ""):
		bad.append("预检不同")
	var g := gen.generate(src.generator_config, sd)
	if g == null:
		return {"seed": sd, "bad": bad + ["没有生成出图"]}
	var occupied := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		if not n.layout.has("axis"):
			occupied["%d:%d" % [int(n.layout["row"]), int(n.layout["col"])]] = true
	var want := my_places(sh, occupied)
	var entries := _rc(g, g.entry_ids)
	var goals := _rc(g, g.goal_ids)
	# 额外点里的核心记成终点，排在形状终点之后
	var want_goals: Array = (want["goals"] as Array).duplicate()
	for x: Array in want["extras"]:
		if x[3] == "放下" and x[2] == "core":
			want_goals.append([x[0], x[1]])
	if str(entries) != str(want["entries"]):
		bad.append("入口：原 %s，独立 %s" % [entries, want["entries"]])
	if str(goals) != str(want_goals):
		bad.append("终点：原 %s，独立 %s" % [goals, want_goals])
	return {"seed": sd, "two_sided": sh.two_sided, "rows": sh.row_count(), "late": my_late(sh), "entries": entries, "goals": goals,
		"extras": want["extras"], "attempts": gen.attempts_used, "bad": bad}


static func look(cfg: Mod504Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod504Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	return {"rows": rows, "real": [real(5042), real(5043)]}
