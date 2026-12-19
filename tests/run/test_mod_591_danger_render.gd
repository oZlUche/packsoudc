## MOD-591：危险区按节点等级分组、照原分组重拼区块、遮盖与该看见的颜色（无头：不比像素，像素见工具）。
extends RefCounted

const C := preload("res://core/run/mod_591/mod591_cases.gd")
const S := preload("res://core/run/mod_591/mod591_survey.gd")
const SH := preload("res://core/run/mod_591/mod591_shapes.gd")
const COL := preload("res://core/run/mod_591/mod591_colors.gd")
const L := preload("res://core/run/mod_591/mod591_levels.gd")


static func _screen(g: MapGraph, zoom := 1.0) -> Dictionary:
	var lay := MapLayout.for_graph(g)
	var pos := lay.positions(g, Rect2(Vector2.ZERO, lay.canvas_size(g)))
	var out := {}
	for id in pos:
		out[id] = pos[id] * zoom
	return out


static func _a(g: MapGraph, zoom := 1.0) -> Dictionary:
	return S.analyze(DangerZones, g, _screen(g, zoom), MapView.NODE_RADIUS, UiPalette.bg(), false)


static func run_rebuild_matches_entry(t) -> void:
	for c in C.hand():
		var a := _a(c[1])
		t.check(bool(a.same_entry), "%s：照原分组重拼与绘制入口一样" % c[0])
	for s in C.FREE_SEEDS:
		var g := C.free_map(s)
		t.check(g != null, "自由模式种子 %d 有图" % s)
		var a := _a(g, 0.42)
		t.check(bool(a.same_entry), "自由模式种子 %d：重拼一样" % s)
		t.check((a.audit.dropped as Array).is_empty() and (a.audit.wrong as Array).is_empty(), "自由模式种子 %d：没有漏画、错级" % s)


static func run_levels(t) -> void:
	var plain := _a(C.adjacent(false))
	t.eq((plain.audit.wrong as Array).size(), 0, "无区表：按 danger 分，级别对")
	t.eq((plain.drawn as Array).size(), 2, "无区表：中、高两组")
	var zoned := _a(C.adjacent(true))
	t.eq(zoned.audit.wrong, [1, 2, 3], "带区表：中危 1-3 号被画成高危")
	var out := _a(C.outside())
	t.eq(out.audit.dropped, [8, 9], "带区表：区外的高危 8 号、中危 9 号没画")
	t.eq((out.own as Array).size(), 3, "按节点等级：区里一组、两个孤点各一组")
	var split := _a(C.split_same())
	t.eq((split.own as Array).size(), 3, "同级不连通分三组")
	t.eq((split.orig as Array).size(), 3, "三组画成三块，没有并到一起")


static func run_overlap_color(t) -> void:
	var a := _a(C.overlap())
	var hit := false
	for s in a.samples:
		if s.kind != "交界":
			continue
		hit = true
		t.eq((s.cover as Array).size(), 2, "交界点同时在中危、高危两块里")
		t.eq(int(s.cover[0][1]), 1, "先画中危")
		t.eq(int(s.cover[1][1]), 2, "后画高危")
		var high := COL.expect(DangerZones, UiPalette.bg(), [s.cover[1]], false)
		t.check(COL.diff(s.want, high) > COL.SAME, "叠出来的颜色和单独高危分得开")
		t.check(COL.diff(s.want, s.want_rev) <= COL.SAME, "反次序叠的颜色差不出来")
	t.check(hit, "有交界取样")


static func run_colors(t) -> void:
	var bg := Color(0.15, 0.17, 0.2)
	t.eq(COL.expect(DangerZones, bg, [], false), Color(bg, 1.0), "没盖着就是底色")
	var one := COL.expect(DangerZones, bg, [[0, 2, false, true]], false)
	var two := COL.expect(DangerZones, bg, [[0, 2, true, true]], false)
	t.check(COL.diff(bg, one) > 0 and COL.diff(one, two) > 0, "填充一层、内圈再叠一层")
	t.eq(COL.expect(DangerZones, bg, [[0, 2, false, false]], false), Color(bg, 1.0), "剖不开的一块不填")
	t.eq(COL.judge(one, one, true, 0.0), "一致", "颜色对就一致")
	t.eq(COL.judge(one, bg, true, 99.0), "被图标遮挡", "图标里")
	t.eq(COL.judge(one, bg, false, 99.0, true), "被路线遮挡", "路上")
	t.eq(COL.judge(one, bg, false, 2.0), "边缘抗锯齿", "外缘带")
	t.eq(COL.judge(one, bg, false, 30.0), "整片错色", "区里面错色")


static func run_cover_and_edge(t) -> void:
	var a := _a(C.adjacent(false))
	for id in [1, 2, 3]:
		t.eq(int(a.cover_orig[id][0][1]), 1, "%d 号在中危块里" % id)
	for id in [4, 5, 6]:
		t.eq(int(a.cover_orig[id][0][1]), 2, "%d 号在高危块里" % id)
	for id in [11, 21]:
		t.eq((a.cover_orig[id] as Array).size(), 0, "%d 号普通点不在区里" % id)
	for s in a.samples:
		t.check(float(s.edge) >= 0.0, "边距非负")
