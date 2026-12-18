extends RefCounted
## MOD-321：路线风险收益评分与最终节点构成。小图测共用点、同档路线、缺失节点、零风险、空路线与极小分母；
## 实图（RingMapConfig.sample(5)）逐路核节点贡献与最终分值，与原 route_scores / bands_of 和存下的 x100 分比；
## 序列化前后、换配置副本、重复查看，原图与之后的随机都不变。

const K := preload("res://core/run/mod_321/mod321_keys.gd")
const M := preload("res://core/run/mod_321/mod321_scores.gd")


static func _cfg() -> RingMapConfig:
	var c := RingMapConfig.new()
	c.type_risk = {"battle": 2.0, "search": 1.0, "shop": 0.0, "elite": 5.0}
	c.type_reward = {"battle": 1.0, "search": 1.5, "shop": 0.5, "elite": 4.0}
	c.reference_searches = 2
	c.danger_risk_multiplier = [1.0, 2.0] as Array[float]
	c.danger_reward_multiplier = [1.0, 1.5] as Array[float]
	return c


static func _small(routes: Array) -> MapGraph:
	var g := MapGraph.new()
	var types := {1: &"battle", 2: &"search", 3: &"shop", 4: &"elite", 5: &"battle", 6: &"shop"}
	for id in types:
		var n := MapNode.new()
		n.id = id
		n.type = types[id]
		g.add_node(n)
	g.get_node(5).danger = 1
	for r in routes:
		g.routes.append({"node_ids": r, "style": ""})
	return g


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-321 · 明细开关：缺省开、布尔照用、非布尔只停这一项；没有图")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: true}), {"on": true, "why": "set"}, "布尔开")
	t.eq(K.resolve({K.KEY: 2}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.explain(_small([[1]]), _cfg(), {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.explain(null, _cfg())["why"], "no_graph", "没有图")


static func run_small(t: TestCase) -> void:
	t.begin("MOD-321 · 小图：共用点、同档路线、缺失节点、零风险、空路线、极小分母")
	var g := _small([[1, 2, 3], [1, 2, 3], [4, 1], [5, 99], [3, 6], []])
	var keep := JSON.stringify(g.to_dict())
	var r := M.explain(g, _cfg())
	t.check(r["same"], "与原 route_scores / bands_of 逐项相同")
	var rows: Array = r["routes"]
	t.eq([rows[0]["risk"], rows[0]["reward"]], [4.0, 4.5], "路线 0：战斗 2/1 + 搜索 1×2 / 1.5×2 + 商店 0/0.5")
	t.eq([rows[0]["rel_risk"], rows[0]["ratio"]], [rows[1]["rel_risk"], rows[1]["ratio"]], "路线 0、1 同档：相对值与比值相同")
	t.eq(rows[2]["shared"], [1], "路线 2 的点 1 与路线 0、1 共用，每条都整份计入")
	t.eq([rows[2]["risk"], rows[2]["reward"]], [7.0, 5.0], "路线 2：精英 5/4 + 战斗 2/1")
	t.eq([rows[3]["missing"], rows[3]["risk"], rows[3]["reward"]], [[99], 4.0, 1.5], "路线 3：点 99 不在图上跳过；点 5 danger 1 → 风险 ×2、收益 ×1.5")
	t.eq([rows[4]["zero_risk"], rows[4]["risk_floored"], rows[4]["ratio"]], [true, true, 1.0 / 1e-6], "路线 4 只有商店：零风险，比值按 1e-6 托底")
	t.eq([rows[5]["empty"], rows[5]["risk"], rows[5]["ratio"]], [true, 0.0, 0.0], "空路线：0 分、比值 0")
	t.check(absf(float(r["ev_spread"]) - 6.0) < 0.01 and not r["spread_inside"], "零风险路线的比值压过均值：离散度 ≈ 路线数 6（%.4f），超出容差" % r["ev_spread"])
	var zero := M.explain(_small([[3], [6]]), _cfg())
	t.eq([zero["floored"]["mean_risk"], zero["mean_risk"], zero["routes"][0]["rel_risk"]], [true, 1e-6, 0.0], "全图零风险：均值按 1e-6 托底，相对值 0")
	t.check(zero["same"], "托底时也与原版相同")
	var none := M.explain(_small([]), _cfg())
	t.eq([none["routes"], none["ev_spread"], none["same"]], [[], 0.0, true], "没有路线：空表，离散度 0")
	t.eq(JSON.stringify(g.to_dict()), keep, "不改图")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-321 · 实图：逐路节点贡献 = 最终分值；序列化、换配置副本、重复查看都不改原图与之后的随机")
	for sd in [3, 7]:
		var cfg := RingMapConfig.sample(5)
		var g := RingMapGenerator.new().generate(cfg, sd)
		t.not_null(g, "种子 %d 生成" % sd)
		if g == null:
			continue
		var keep := JSON.stringify(g.to_dict())
		var r := M.explain(g, cfg)
		t.check(r["same"], "种子 %d：与原 route_scores / bands_of 相同（%d 条路线，离散度 %.3f，容差 %.2f）" % [sd, (r["routes"] as Array).size(), r["ev_spread"], r["ev_tolerance"]])
		var sum_ok := true
		var stored := 0
		var shared := 0
		for row in r["routes"]:
			var rs := 0.0
			for n in row["nodes"]:
				rs += float(n["risk"])
			sum_ok = sum_ok and is_equal_approx(rs, float(row["risk"]))
			if row["stored_same"]:
				stored += 1
			shared += (row["shared"] as Array).size()
		t.check(sum_ok, "种子 %d：每条路线的节点风险之和 = 路线风险" % sd)
		t.eq(stored, (r["routes"] as Array).size(), "种子 %d：图上存的 risk_x100 / reward_x100 与现算相同" % sd)
		t.check(shared > 0, "种子 %d：有共用点（%d 处）" % [sd, shared])
		var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
		t.eq(M.explain(back, cfg), r, "种子 %d：存读后同值" % sd)
		t.eq(M.explain(g, cfg), r, "种子 %d：重复查看同值" % sd)
		var other := cfg.duplicate(true) as RingMapConfig
		other.type_risk = other.type_risk.duplicate()
		other.type_risk["battle"] = float(other.type_risk.get("battle", 0.0)) * 3.0 + 1.0
		var o := M.explain(g, other)
		t.check(o["same"] and float(o["routes"][0]["risk"]) != float(r["routes"][0]["risk"]), "种子 %d：换配置副本数值变了，仍与原版同算法" % sd)
		t.eq(JSON.stringify(g.to_dict()), keep, "种子 %d：原图不变" % sd)
		t.eq(JSON.stringify(RingMapGenerator.new().generate(cfg, sd).to_dict()), keep, "种子 %d：之后同种子再生成逐字相同" % sd)
