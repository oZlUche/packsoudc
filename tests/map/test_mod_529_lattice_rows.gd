## MOD-529：格阵稀疏层选点和跨层补位（独立重放 _place_nodes 选点 vs 真实生成器）
extends RefCounted

const L := preload("res://core/run/mod_529/mod529_lattice_rows.gd")


## 造形状：[param spec] 每项 [列, 直上?, 填充率]；终点放最后一层 [param goal] 列
static func mk(spec: Array, goal: int, reach: int = 1) -> LatticeShape:
	var s := LatticeShape.new()
	s.kind = &"probe"
	s.cols = 8
	for row in spec:
		var cols: Array[int] = []
		cols.assign(row[0])
		s.add_row(cols, not bool(row[1]), bool(row[1]), float(row[2]))
	s.goals[goal] = &"core"
	s.forward_reach = reach
	s.entry_count = 1
	return s


static func gen_for(s: LatticeShape) -> LatticeMapGenerator:
	var g := L.ShapeGen.new()
	g.fixed = s
	return g


## 自造样例表（工具也用）：[名, 形状, 预期结局（"" = 造得出 / 失败阶段）]
static func shapes() -> Array:
	var all7 := [0, 1, 2, 3, 4, 5, 6]
	return [
		["低填充 0.1", mk([[all7, false, 1.0], [all7, false, 0.1], [all7, false, 0.1], [all7, false, 1.0]], 3), ""],
		["两列共用上层点", mk([[[1, 3], false, 1.0], [[2], false, 0.5], [[1, 2, 3], false, 1.0]], 2), ""],
		["等距补位", mk([[[2, 6], false, 1.0], [[1, 3, 5, 7], false, 0.25], [[1, 3, 5, 7], false, 1.0]], 3), ""],
		["直上层两侧全填", mk([[all7, false, 1.0], [all7, false, 0.3], [[1, 5], true, 1.0], [all7, false, 0.3], [all7, false, 0.3], [all7, false, 1.0]], 3), ""],
		["线段口缺格", mk([[[0, 1], false, 1.0], [[2], true, 1.0], [[2], false, 1.0]], 2), "线段口缺格"],
		["确实无解", mk([[[0], false, 1.0], [[3], false, 0.5], [[3], false, 1.0]], 3), "补点失败"],
		["终点层够不着", mk([[[0, 1, 2], false, 1.0], [[0, 1, 2], false, 1.0], [[6], false, 1.0]], 6), "复查够不着"],
		["斜度 2 · 低填充", mk([[all7, false, 1.0], [all7, false, 0.15], [all7, false, 0.15], [all7, false, 1.0]], 3, 2), ""],
	]


static func run_real_shapes(t: TestCase) -> void:
	t.begin("MOD-529 · 实图：塔与沙漏样例 20 个种子，独立重放每层列集 / 成败 / 随机状态 = 真实 _place_nodes；整图造出的列集相同")
	var cases := [["塔", TowerMapGenerator.new(), TowerMapConfig.sample()], ["沙漏", HourglassMapGenerator.new(), HourglassMapConfig.sample()]]
	for c in cases:
		var gen: LatticeMapGenerator = c[1]
		var bad := 0
		var full_bad := 0
		for p_seed in range(1, 21):
			var s := gen.shape(c[2])
			if s.rules == null:
				s.rules = LatticeTypeRules.new()
			var res := L.check(gen, s, p_seed)
			if not (res["diffs"] as Array).is_empty():
				bad += 1
			var fb := L.full_build(c[1], c[2], p_seed)
			if fb["stage"] == "通过" or fb["stage"] == "校验不过":
				var want: Array = []
				for row in res["want"]["rows"]:
					want.append(row["picked"])
				if fb["cols"] != want:
					full_bad += 1
		t.eq([bad, full_bad], [0, 0], "%s：20 个种子逐层一致" % c[0])


static func run_probe_shapes(t: TestCase) -> void:
	t.begin("MOD-529 · 自造形状：低填充、共用上层点、等距补位、直上层两侧全填、线段口缺格、确实无解、终点层够不着")
	for c in shapes():
		var s: LatticeShape = c[1]
		t.eq(s.problem(), "", "%s：形状本身合法" % c[0])
		var stages := {}
		for p_seed in range(1, 13):
			var res := L.check(gen_for(s), s, p_seed)
			t.eq(res["diffs"], [] as Array[String], "%s 种子 %d：一致" % [c[0], p_seed])
			stages[String(res["want"]["fail"].get("stage", ""))] = true
		t.check(stages.has(c[2]), "%s：出现预期结局「%s」（%s）" % [c[0], c[2], str(stages.keys())])


static func run_details(t: TestCase) -> void:
	t.begin("MOD-529 · 细节：共用上层点不补；等距补位取列号小的；低填充点数超目标有原因；直上层两侧全填；失败说明与首个失败层列")
	var shared := L.replay(shapes()[1][1], _rng(1))
	t.eq([shared["rows"][1]["picked"], shared["rows"][1]["fixes"]], [[2], []], "共用：上层只 1 点、不补")
	var tie_seen := false
	for p_seed in range(1, 40):
		var rp := L.replay(shapes()[2][1], _rng(p_seed))
		for f in rp["rows"][1]["fixes"]:
			if bool(f["tie"]):
				tie_seen = true
				t.eq(int(f["at"]), int(f["below"]) - 1, "种子 %d：等距取左边（%s）" % [p_seed, str(f)])
	t.check(tie_seen, "等距补位出现过")
	var over_seen := false
	for p_seed in range(1, 13):
		var rp := L.replay(shapes()[0][1], _rng(p_seed))
		for row in rp["rows"]:
			if (row["picked"] as Array).size() > int(row["want"]):
				over_seen = true
				t.check(not (row["over"] as Array).is_empty(), "超过目标都有原因（%s）" % str(row["over"]))
	t.check(over_seen, "低填充出现超目标")
	var neck := L.replay(shapes()[3][1], _rng(3))
	t.eq([neck["rows"][1]["full"], neck["rows"][3]["full"], neck["rows"][2]["full"], neck["rows"][4]["full"]], ["直上层相邻", "直上层相邻", "直上层", ""], "直上层与两侧")
	var mouth := L.replay(shapes()[4][1], _rng(1))
	t.eq([mouth["fail"], mouth["note"]], [{"row": 1, "col": 2, "stage": "线段口缺格"}, "第 1 层的 2 列是线段口，下面那层却没点"], "线段口")
	var none := L.replay(shapes()[5][1], _rng(1))
	t.eq([none["fail"], none["note"]], [{"row": 0, "col": 0, "stage": "补点失败"}, "第 0 层的 0 列向上没路可连"], "无解")


static func run_helpers(t: TestCase) -> void:
	t.begin("MOD-529 · 三个小判定交叉对照：_has_backing / _within_reach / _nearest_allowed 与独立写法逐格相同")
	var s: LatticeShape = shapes()[3][1]
	var gen := gen_for(s)
	gen._shape = s
	var n := 0
	var bad := 0
	for r in s.row_count():
		for c in range(-1, 9):
			for below in [[], [0], [3], [1, 5], [0, 6], [2, 3, 4]]:
				n += 3
				if gen._has_backing(c, below, r) != L.backing(s, c, below, r):
					bad += 1
				if gen._within_reach(c, below, r) != L.within(s, c, below, r):
					bad += 1
				var allowed: Array[int] = [0, 1, 2, 3, 4, 5, 6]
				var picked: Array[int] = []
				picked.assign(below)
				if gen._nearest_allowed(c, allowed, picked, r) != L.nearest(s, c, allowed, picked, r):
					bad += 1
	t.eq(bad, 0, "%d 次判定全部相同" % n)


static func run_shape_reject_and_replay(t: TestCase) -> void:
	t.begin("MOD-529 · 形状拒绝单列；同种子两轮重放结果与随机状态相同")
	var bad_goal := mk([[[0, 1], false, 1.0], [[0, 1], false, 1.0]], 5)
	var fb := L.full_build(gen_for(bad_goal), null, 1)
	t.eq([fb["stage"], fb["note"]], ["形状拒绝", bad_goal.problem()], "终点列不在最后一层")
	var cfg := TowerMapConfig.sample()
	cfg.base_width = 1
	var tb := L.full_build(TowerMapGenerator.new(), cfg, 1)
	t.eq(tb["stage"], "形状拒绝", "塔底宽 1：%s" % tb["note"])
	var s: LatticeShape = shapes()[0][1]
	var a := _rng(9)
	var b := _rng(9)
	var ra := L.replay(s, a)
	var rb := L.replay(s, b)
	t.eq([str(ra["rows"]), a.state], [str(rb["rows"]), b.state], "两轮相同")


static func _rng(p_seed: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = p_seed
	return g
