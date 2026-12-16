## P05-3b（Codex 49a9235cb）：散货摊有限路线按整批核算 [LooseBatch] —— 闭环倍数约成整数（带炼化批量）、
## 要的散货带件数（同 id 不同件数是不同组合）、同一批里的件数上限、跨批攒齐与没攒齐的起点；真数据复现 Codex 手算的 −575 / −395
extends RefCounted


## 一条假路线：买 [param loose] 里的散货各一次，可选炼化批量
static func _route(loose: Array, in_f: int, in_d: int, out_f: float, out_d: float, batch: int = 0) -> Dictionary:
	var ops: Array = []
	for id in loose:
		ops.append({"op": "buy_loose", "id": id})
	if batch > 0:
		ops.append({"op": "dissolve", "id": "x", "batch": batch})
	return {"ops": ops, "in_f": in_f, "in_d": in_d, "out_f": out_f, "out_d": out_d}


static func run_scale(t: TestCase) -> void:
	t.begin("P05-3b 散货整批 · 倍数约成最小整数：1 与 1/15 → 15；1 与 2/15 → 15；0.5 → 2；炼化 100 件一批 → 100 的倍数；约不成的返回 -1")
	t.eq(LooseBatch.integer_scale([1.0, 1.0 / 15.0]), 15, "1 + 1/15 → 15")
	t.eq(LooseBatch.integer_scale([1.0, 2.0 / 15.0]), 15, "1 + 2/15 → 15")
	t.eq(LooseBatch.integer_scale([0.5]), 2, "0.5 → 2")
	t.eq(LooseBatch.integer_scale([1.0, 1.0 / 6.0]), 6, "1 + 1/6 → 6")
	t.eq(LooseBatch.integer_scale([1.0], [100]), 100, "炼化一批 100 件：路线要做 100 次")
	t.eq(LooseBatch.integer_scale([1.0, 0.25], [1, 100]), 400, "第二条路线 ×0.25 且一批 100 件 → 400")
	t.eq(LooseBatch.integer_scale([1.0, 1.0 / PI]), -1, "无理倍数：约不成")


static func run_whole(t: TestCase) -> void:
	t.begin("P05-3b 散货整批 · 系数：弓（每把一根紫晶柱，耗 60 尘）×1 + 剑（碎片 + 杯，炼 900 尘）×1/15 → 15 把弓 + 1 把剑，要紫晶柱 ×15；净额按整批")
	var bow := _route(["amethyst_pillar"], 560, 60, 600.0, 0.0)
	var sword := _route(["pale_shard", "gilded_goblet"], 1175, 0, 0.0, 900.0)
	var w := LooseBatch.whole({"routes": [bow, sword], "mult": [1.0, 1.0 / 15.0]})
	t.eq(w["scale"], 15, "最小整数倍 15")
	t.eq(w["runs"], [15, 1], "15 把弓、1 把剑")
	t.eq(w["need"], {"amethyst_pillar": 15, "pale_shard": 1, "gilded_goblet": 1}, "要 15 根紫晶柱（旧工具只记 1 根）")
	t.eq([w["in_f"], w["out_f"], w["net_f"]], [9575, 9000.0, -575.0], "整批：付 1175 + 15 × 560 = 9575，回 9000，净 −575（Codex 手算）")
	t.eq([w["in_d"], w["out_d"], w["net_d"]], [900, 900.0, 0.0], "尘守恒：耗 15 × 60 = 900，炼出 900")
	var bow150 := _route([], 470, 150, 600.0, 0.0)
	var w2 := LooseBatch.whole({"routes": [bow150, sword], "mult": [1.0, 1.0 / 6.0]})
	t.eq([w2["runs"], w2["need"], w2["in_f"], w2["net_f"]], [[6, 1], {"pale_shard": 1, "gilded_goblet": 1}, 3995, -395.0], "耗 150 尘的弓：6 把 + 1 把剑，付 3995 回 3600，净 −395（Codex 手算）")
	var bad := LooseBatch.whole({"routes": [bow, sword], "mult": [1.0, 1.0 / PI]})
	t.eq(bad["scale"], -1, "约不成整批的不硬算")


static func run_quantity_key(t: TestCase) -> void:
	t.begin("P05-3b 散货整批 · 同 id 不同件数是不同组合：一条路线买两次同一件 = ×2；键带件数，×1 与 ×2 不合并")
	var twice := _route(["amethyst_pillar", "amethyst_pillar"], 300, 0, 290.0, 0.0)
	var once := _route(["amethyst_pillar"], 150, 0, 145.0, 0.0)
	var a := LooseBatch.whole({"routes": [twice], "mult": [1.0]})
	var b := LooseBatch.whole({"routes": [once], "mult": [1.0]})
	t.eq(a["need"], {"amethyst_pillar": 2}, "同一路线买两次 → ×2")
	t.check(LooseBatch.need_key(a["need"]) != LooseBatch.need_key(b["need"]), "键不同：%s / %s" % [LooseBatch.need_key(a["need"]), LooseBatch.need_key(b["need"])])
	t.eq(LooseBatch.need_key({"b": 1, "a": 15}), "a×15+b×1", "按 id 排序、带件数")


static func run_same_batch_cap(t: TestCase) -> void:
	t.begin("P05-3b 散货整批 · 同批上限：每批都有这件但每批至多 1 件，要 2 件时同一批永远凑不齐（旧工具按「有没有」会判 100%）；一批里有 2 件就当批凑齐")
	var seq := [{"a": 1}, {"a": 1}, {"a": 1}, {"a": 1}]
	t.eq(LooseBatch.joint_rate(seq, {"a": 2}), 0.0, "要 2 件：同一批凑齐率 0")
	t.eq(LooseBatch.joint_rate(seq, {"a": 1}), 1.0, "要 1 件：每批都齐")
	t.eq(LooseBatch.batch_max(seq, "a"), 1, "同批最多 1 件")
	var col := LooseBatch.collect(seq, {"a": 2})
	t.eq([col["done"], col["unfinished"], col["mean"]], [3, 1, 2.0], "跨批：前三个起点 2 批攒齐，最后一个起点到头没攒齐")
	var two := [{"a": 2}, {}, {"a": 1}]
	t.eq(LooseBatch.joint_rate(two, {"a": 2}), 1.0 / 3.0, "一批里有 2 件：那一批就凑齐")
	t.eq(LooseBatch.collect(two, {"a": 2})["mean"], 1.0, "第一个起点 1 批就齐（共同库存按件数买）")


static func run_cross_batch_unfinished(t: TestCase) -> void:
	t.begin("P05-3b 散货整批 · 跨批没攒齐的起点单列：a 只在第 1、4 批出现，要 2 件 —— 只有第 1 批起点攒齐（4 批），其余 4 个起点到头没攒齐；一次都没攒齐时平均批数 -1")
	var seq := [{"a": 1}, {}, {}, {"a": 1}, {}]
	var col := LooseBatch.collect(seq, {"a": 2})
	t.eq([col["starts"], col["done"], col["unfinished"], col["mean"], col["max"]], [5, 1, 4, 4.0, 4], "起点 5、攒齐 1、没攒齐 4、平均 4 批")
	var none := LooseBatch.collect(seq, {"a": 3})
	t.eq([none["done"], none["mean"]], [0, -1.0], "要 3 件：一次都没攒齐，不报平均数")
	var mixed := LooseBatch.collect([{"a": 1}, {"b": 1}, {"a": 1, "b": 1}], {"a": 1, "b": 1})
	t.eq([mixed["done"], mixed["mean"]], [3, 5.0 / 3.0], "两件凑齐：2 批、2 批、1 批")
	t.eq(LooseBatch.collect(seq, {"a": 1}, 2)["starts"], 3, "每 2 批取一个起点：5 批 → 3 个起点")


static func run_real_combos(t: TestCase) -> void:
	t.begin("P05-3b 散货整批 · 真数据：EconomyCheck 的散货有限路线约成整批 —— 单根紫晶柱 620 → 600 净 −20；15 根紫晶柱 + 碎片 + 杯 净 −575；碎片 + 杯配 6 把弓 净 −395；都亏、都 > 90%")
	var items := TestSupport.load_content("free_mode", ["faiths"]).items
	var inp := EconomyCheck.from_disk(items)
	var loose: Dictionary = EconomyCheck.run(inp)["loose"]
	var by := {}
	for l in loose.get("loops", []):
		if float(l["ratio"]) <= inp.rho + EconomyCheck.EPS or l["supply"] != EconomyCheck.SUPPLY_LOOSE:
			continue
		var w := LooseBatch.whole(l)
		t.check(int(w["scale"]) > 0, "约成整批：%s" % LooseBatch.need_key(w["need"]))
		t.check(float(w["net_f"]) < 0.0 and float(w["net_d"]) <= 0.000001, "整批不赚：金币 %.0f 尘 %.0f" % [float(w["net_f"]), float(w["net_d"])])
		var key := LooseBatch.need_key(w["need"])
		if not by.has(key) or float(l["ratio"]) > float(by[key]["ratio"]):
			by[key] = {"ratio": float(l["ratio"]), "w": w}
	var want := {"amethyst_pillar×1": -20.0, "amethyst_pillar×15+gilded_goblet×1+pale_shard×1": -575.0, "gilded_goblet×1+pale_shard×1": -395.0}
	for k in want:
		t.check(by.has(k), "有组合 %s" % k)
		if by.has(k):
			t.eq(float(by[k]["w"]["net_f"]), float(want[k]), "%s：整批净 %.0f 金币" % [k, float(want[k])])
			t.check(float(by[k]["ratio"]) > 0.9, "%s：回收率 %.4f 仍 > 90%%，按有限超标列" % [k, float(by[k]["ratio"])])
