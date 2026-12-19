## MOD-582：混合危险区的显示等级、区形校验档位与节点实际危险。原图（环图种子 7 / 11、手绘网格、预设序章）+ 环图副本手改
extends RefCounted

const DZ := preload("res://ui/map/danger_zones.gd")


static func _case(cases: Array[Dictionary], name: String) -> Dictionary:
	for c in cases:
		if String(c["name"]) == name:
			return c
	return {}


static func _row(rs: Array[Dictionary], id: int) -> Dictionary:
	for r in rs:
		if int(r["id"]) == id:
			return r
	return {}


static func _zone(g: MapGraph, zid: int) -> Dictionary:
	for z in Mod582Audit.zone_rows(g):
		if int(z["zone"]) == zid:
			return z
	return {}


static func _bad_count(rs: Array[Dictionary]) -> int:
	var n := 0
	for r in rs:
		n += int(not (r["bad"] as Array).is_empty())
	return n


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留")
	t.eq(String(Mod582Audit.look(Mod582Config.from({})).get("why", "")), "", "缺省开")
	t.eq(String(Mod582Audit.look(Mod582Config.from({"map.danger_level_detail": false})).get("why", "")), "off", "关")
	t.eq(String(Mod582Audit.look(Mod582Config.from({"map.danger_level_detail": 0})).get("why", "")), "invalid", "非布尔")
	var c := Mod582Config.from({"map.danger_level_detail": true, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod582Config.from(JSON.parse_string(JSON.stringify(c.to_dict()))).why(), "", "存读回")


static func run_originals(t: TestCase) -> void:
	var cases := Mod582Cases.all()
	t.begin("环图原图：区全 2 级、全查、无区形失败，四处逐点一致")
	for sd in Mod582Cases.SEEDS:
		var g: MapGraph = _case(cases, "ring_%d" % sd)["graph"]
		t.check(not g.zones.is_empty(), "种子 %d 有区表" % sd)
		var ok := true
		for z in Mod582Audit.zone_rows(g):
			ok = ok and not bool(z["mixed"]) and bool(z["checked"]) and (z["fails"] as Array).is_empty()
		t.check(ok, "种子 %d 区不混、都查、无失败" % sd)
		t.eq(_bad_count(Mod582Audit.rows(g, DZ)), 0, "种子 %d 逐点一致" % sd)
		t.eq((Mod582Audit.check(g)["blocking"] as Array).size(), 0, "种子 %d 公共阻断 0" % sd)
	t.begin("手改不碰原图：重新生成同种子，逐点行与样本原图一样")
	var again := Mod582Audit.rows(Mod582Audit.ring(7), DZ)
	t.eq(str(again), str(Mod582Audit.rows(_case(cases, "ring_7")["graph"], DZ)), "同种子重生成一致")
	t.begin("手绘网格：中危区有区表时按 2 级画、不受区形校验；清区号后按 1 级画、逐点一致")
	var gg: MapGraph = _case(cases, "grid")["graph"]
	var rs := Mod582Audit.rows(gg, DZ)
	var mids := 0
	var mid_drawn_high := 0
	for r in rs:
		if int(r["danger"]) == 1 and not (r["table"] as Array).is_empty():
			mids += 1
			mid_drawn_high += int(int(r["draw"]) == 2 and int(r["check"]) == 1)
	t.check(mids > 0, "网格有中危区成员")
	t.eq(mid_drawn_high, mids, "中危区成员都按 2 级画、按 1 档（不查）")
	t.eq(_bad_count(rs), mids, "不一致的正是这些点")
	var gc: MapGraph = _case(cases, "grid/clear")["graph"]
	t.eq(_bad_count(Mod582Audit.rows(gc, DZ)), 0, "清区号后一致")
	var lv1 := 0
	for s in Mod582Audit.draw_params(gc, DZ, {}, 21.0):
		lv1 += int(int(s["level"]) == 1)
	t.eq(lv1, 0, "没给屏幕坐标就不出区块（只报参数）")
	t.begin("预设序章：没有区表，中危点按同级相连 1 级画；没有形态校验者")
	var lg: MapGraph = _case(cases, "line")["graph"]
	t.check(lg.zones.is_empty(), "无区表")
	var drawn := 0
	for r in Mod582Audit.rows(lg, DZ):
		if int(r["danger"]) == 1:
			drawn += int(int(r["draw"]) == 1)
	t.eq(drawn, 2, "两个中危点按 1 级画")
	t.eq(String(Mod582Audit.check(lg)["checker"]), "", "无形态校验者")


static func run_edits(t: TestCase) -> void:
	var cases := Mod582Cases.all()
	for sd in Mod582Cases.SEEDS:
		var base := "ring_%d" % sd
		var g0: MapGraph = _case(cases, base)["graph"]
		var p := Mod582Cases.pick(g0)
		var z := int(p["zone"])
		var a := int(p["first"])
		var b := int(p["other"])
		t.begin("%s 混合区：低档在列表首 → 整片不查；低档不在首 → 整片按 2 查" % base)
		var mf: MapGraph = _case(cases, base + "/mix_first")["graph"]
		var mo: MapGraph = _case(cases, base + "/mix_other")["graph"]
		t.check(bool(_zone(mf, z)["mixed"]) and not bool(_zone(mf, z)["checked"]), "首点低：混合、不查")
		t.check(bool(_zone(mo, z)["mixed"]) and bool(_zone(mo, z)["checked"]), "首点高：混合、查")
		t.eq(int(_row(Mod582Audit.rows(mo, DZ), b)["draw"]), 2, "降成 1 的点仍按 2 画")
		t.check(bool(_row(Mod582Audit.rows(mo, DZ), b)["advanced"]), "降成 1 的点仍提示进阶搜索")
		t.begin("%s 同几何同连边换编号：只换叫法，查不查跟着翻" % base)
		var sw: MapGraph = _case(cases, base + "/swap")["graph"]
		t.eq(sw.edges.size(), mo.edges.size(), "边数不变")
		t.eq(sw.get_node(a).danger, 1, "低档点改叫 %d" % a)
		t.eq(str(sw.get_node(a).layout), str(mo.get_node(b).layout), "布局跟着点走")
		t.check(not bool(_zone(sw, z)["checked"]), "换编号后不查")
		var d := Mod582Audit.diff(Mod582Audit.rows(mo, DZ), Mod582Audit.rows(sw, DZ), {a: b, b: a})
		var fields := {}
		for ch in d["changed"]:
			for k in (ch["fields"] as Dictionary):
				fields[k] = true
		t.check(not fields.has("danger") and not fields.has("type") and not fields.has("draw"), "逐点映射后实际、类型、绘图都不变")
		t.check(fields.has("check"), "只有校验档变")
		t.begin("%s 移出低档点：区形校验报失败（形态建议，不是公共阻断）；再把首点降到 1，失败消失" % base)
		var dl: MapGraph = _case(cases, base + "/drop_low")["graph"]
		var ck := Mod582Audit.check(dl)
		t.check(not Mod582Audit.zone_fails(ck["advisory"]).is_empty(), "形态建议里有区形失败")
		t.eq((ck["blocking"] as Array).size(), 0, "公共阻断 0")
		t.eq(int(_row(Mod582Audit.rows(dl, DZ), b)["draw"]), 0, "移出的中危点有区表时不画")
		var dt: MapGraph = _case(cases, base + "/drop_then_first_low")["graph"]
		t.eq(Mod582Audit.zone_fails(Mod582Audit.check(dt)["advisory"]).size(), 0, "首点降 1 后区形失败不报")
		t.begin("%s 区外孤立高危点：有区表时不画、不受区形校验；清区号后按 2 画，降档点按 1 画" % base)
		var lid := Mod582Cases.lone(g0)
		var lh: MapGraph = _case(cases, base + "/lone_high")["graph"]
		var lr := _row(Mod582Audit.rows(lh, DZ), lid)
		t.eq(int(lr["draw"]), 0, "不画")
		t.check((lr["bad"] as Array).has("unchecked"), "标为不受区形校验")
		t.check(bool(lr["advanced"]), "提示进阶搜索")
		var cl: MapGraph = _case(cases, base + "/clear")["graph"]
		var cr := Mod582Audit.rows(cl, DZ)
		t.eq(int(_row(cr, lid)["draw"]), 2, "清区号后孤立高危点按 2 画")
		t.eq(int(_row(cr, b)["draw"]), 1, "降档点按 1 画")
		t.eq(_bad_count(cr), 0, "清区号后逐点一致")
