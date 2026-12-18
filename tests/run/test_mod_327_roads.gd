extends RefCounted
## MOD-327：格阵断边与逐点到终点的可达性。实图（塔：不回头；沙漏：能回头、中间直行层）旁听断边前后，逐边复演与最终图同；
## 受限：不回头起始层前后、断边概率两端（0 / 1）、只剩一条上下边、首末层横边、直行层相邻横边；
## 可达：原 _reaches_goal 与逐点独立正向遍历一致，区分不看方向的连通；副本故意断路列走不到的点与校验结果，原图哈希不变；重试与出图。

const K := preload("res://core/run/mod_327/mod327_keys.gd")
const M := preload("res://core/run/mod_327/mod327_roads.gd")
const T := preload("res://core/run/mod_327/mod327_tower.gd")
const H := preload("res://core/run/mod_327/mod327_hourglass.gd")


static func _pairs(d: Dictionary) -> Array:
	var g := MapGraph.from_dict(d)
	var out: Array = []
	for e in g.edges:
		out.append(M.pair((e as MapEdge).from_id, (e as MapEdge).to_id))
	out.sort()
	return out


static func _replay_ok(t: TestCase, tag: String, gen: LatticeMapGenerator, cfg: Resource) -> Dictionary:
	var r := M.thin(gen.linked, gen.rng_state, gen.shape(cfg))
	var mine := _pairs(r["graph"].to_dict())
	t.eq(mine, _pairs(gen.thinned), "%s：复演断边后的路与生成时同（断 %d 条，%s）" % [tag, (r["broken"] as Array).size(), r["tally"]])
	return r


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-327 · 明细开关：缺省开、布尔照用、非布尔只停这一项；没有形状")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1.0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.thin({}, 0, null, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.thin({}, 0, null)["why"], "no_shape", "没有形状")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-327 · 实图：塔与沙漏逐边复演、方向与跨度、可达性与原版一致")
	for sd in [3, 7]:
		var cfg := TowerMapConfig.sample()
		var gen := T.new()
		var g := gen.generate(cfg, sd)
		t.not_null(g, "塔 %d 生成" % sd)
		if g == null:
			continue
		_replay_ok(t, "塔 %d" % sd, gen, cfg)
		var from := gen.shape(cfg).one_way_from_row
		var dir_ok := true
		for row in M.edges(g):
			if row["portal"]:
				continue
			var should: bool = not row["lateral"] and cfg.one_way and mini(row["rows"][0], row["rows"][1]) >= from
			dir_ok = dir_ok and row["directed"] == should
		t.check(dir_ok, "塔 %d：跨层边从第 %d 层起单向，横边双向" % [sd, from])
		var rc := M.reach(g)
		t.check(rc["same"] and (rc["stuck"] as Array).is_empty(), "塔 %d：每个点都走得到终点，原集合与独立正向遍历一致" % sd)
		t.eq(gen.calls, gen.attempts_used, "塔 %d：每次尝试都走到断边（%d 次，出图那次在最后）" % [sd, gen.calls])
	var hcfg := HourglassMapConfig.sample()
	var hg := H.new()
	var h := hg.generate(hcfg, 3)
	t.not_null(h, "沙漏生成")
	if h != null:
		var r := _replay_ok(t, "沙漏", hg, hcfg)
		t.check(int((r["tally"] as Dictionary).get("lateral:next_to_straight", 0)) > 0, "沙漏：挨着直行层的横边一律保留（%d 条）" % int((r["tally"] as Dictionary).get("lateral:next_to_straight", 0)))
		var rc := M.reach(h)
		t.check(rc["same"] and (rc["stuck"] as Array).is_empty(), "沙漏：能回头，每个点都到得了终点，与原集合一致")


static func run_limited(t: TestCase) -> void:
	t.begin("MOD-327 · 受限：不回头起始层前后、断边概率两端、只剩一条上下边、首末层横边")
	var cfg := TowerMapConfig.sample()
	cfg.one_way_from_floor = 2
	var gen := T.new()
	var g := gen.generate(cfg, 3)
	t.not_null(g, "从第 2 层起不回头")
	if g != null:
		var from := gen.shape(cfg).one_way_from_row
		var below := 0
		var above := 0
		for row in M.edges(g):
			if row["lateral"] or row["portal"]:
				continue
			var lo := mini(row["rows"][0], row["rows"][1])
			if lo < from:
				below += 1 if not row["directed"] else 1000
			else:
				above += 1 if row["directed"] else 1000
		t.check(below > 0 and below < 1000 and above > 0 and above < 1000, "第 %d 层以下的跨层边双向（%d 条），以上单向（%d 条）" % [from, below, above])
		t.check(M.reach(g)["same"], "可达集合与原版一致")
	for ch in [0.0, 1.0]:
		var c2 := TowerMapConfig.sample()
		c2.forward_break_chance = ch
		c2.lateral_break_chance = ch
		var gen2 := T.new()
		var g2 := gen2.generate(c2, 3)
		t.not_null(g2, "断边概率 %.0f 出图" % ch)
		if g2 == null:
			continue
		var r := _replay_ok(t, "概率 %.0f" % ch, gen2, c2)
		var tally: Dictionary = r["tally"]
		if ch == 0.0:
			t.eq((r["broken"] as Array).size(), 0, "概率 0：一条不断")
		else:
			t.check(int(tally.get("forward:roll_kept", 0)) == 0 and int(tally.get("lateral:roll_kept", 0)) == 0, "概率 1：没有掷骰留下的")
			t.check(int(tally.get("forward:guard_lower", 0)) + int(tally.get("forward:guard_upper", 0)) > 0, "概率 1：靠「上下各留一条」守住的边 %d 条" % (int(tally.get("forward:guard_lower", 0)) + int(tally.get("forward:guard_upper", 0))))
			var last := gen2.shape(c2).row_count() - 1
			var one_ok := true
			var kept_ends := true
			for id in g2.node_ids():
				var row := int(g2.get_node(id).layout["row"])
				if row < last:
					one_ok = one_ok and M._count_dir(g2, id, 1) >= 1
				if row > 0:
					one_ok = one_ok and M._count_dir(g2, id, -1) >= 1
			for rr in r["rows"]:
				if rr["lateral"] and (int(rr["rows"][0]) == 0 or int(rr["rows"][0]) == last):
					kept_ends = kept_ends and rr["why"] == "first_last_row"
			t.check(one_ok, "概率 1：每个点向上、向下都还剩至少一条")
			t.check(kept_ends, "概率 1：首末层横边一条不断")
			t.check(M.reach(g2)["same"], "概率 1：可达集合与原版一致")


static func run_cut(t: TestCase) -> void:
	t.begin("MOD-327 · 副本故意断路：列走不到终点的点、校验结果；原图哈希不变")
	var cfg := TowerMapConfig.sample()
	var gen := T.new()
	var g := gen.generate(cfg, 3)
	if g == null:
		t.check(false, "塔生成")
		return
	var mid := -1
	var rows := gen.shape(cfg).row_count()
	for id in g.node_ids():
		if int(g.get_node(id).layout["row"]) == rows >> 1:
			mid = id
			break
	var ups: Array = []
	for e in g.edges_of(mid):
		if int(g.get_node(e.other(mid)).layout["row"]) >= rows >> 1:     # 向上与同层横边都断：只剩向下的
			ups.append(M.pair(mid, e.other(mid)))
	var c := M.cut(g, gen, ups)
	t.eq((c["gone"] as Array).size(), ups.size(), "断掉点 %d 向上与横向的 %d 条" % [mid, ups.size()])
	t.check((c["stuck"] as Array).has(mid), "点 %d 走不到终点（共 %d 个：%s）" % [mid, (c["stuck"] as Array).size(), c["stuck"]])
	t.check(not c["ok"] and (c["tally"] as Dictionary).has(&"goal_from_all"), "原校验报 goal_from_all（%s）" % [c["tally"]])
	t.check(c["same"], "断路副本上原集合与独立正向遍历仍一致")
	t.check((c["one_way_only"] as Array).has(mid), "不看方向时点 %d 仍连着终点：是单向困死，不是断开" % mid)
	t.check(c["original_kept"], "原图哈希不变")
	var v := MapValidation.new()
	gen.validate(g, v)
	t.check(v.ok(), "原图校验仍通过")
