## MOD-607：危险区异级边界的留缝与同级合并（独立绘制副本；不改地图视图、危险等级与区表）
extends RefCounted

const ZS := preload("res://ui/map/danger_zones.gd")
const B := preload("res://core/run/mod_607/mod607_build.gd")
const M := preload("res://core/run/mod_607/mod607_measure.gd")
const C := preload("res://core/run/mod_607/mod607_cases.gd")
const S := preload("res://core/run/mod_607/mod607_survey.gd")


static func _case(c: Dictionary, zoom := 1.0, shift := Vector2.ZERO) -> Dictionary:
	return S.screen_of({"pos": c["at"], "zoom": 1.0, "pan": S.HAND_PAN}, zoom, shift)


static func _built(c: Dictionary, method: String, zoom := 1.0) -> Dictionary:
	return B.build(ZS, c["graph"], _case(c, zoom), MapView.NODE_RADIUS, method)


static func _lost_ids(b: Dictionary) -> Array:
	var out: Array = []
	for r in b["lost"]:
		out.append(int(r["id"]))
	return out


static func run_level_groups(t: TestCase) -> void:
	t.begin("MOD-607 按节点等级分组：区表外的孤点也成组，区表不算数")
	var g: MapGraph = C.isolated()["graph"]
	var groups := B.level_groups(g)
	var got: Array = []
	for x in groups:
		got.append([x["ids"], x["level"]])
	t.check(str(got) == str([[[1, 2, 3], 2], [[8], 2], [[9], 1], [[10], 2]]), "分组 %s" % str(got))


static func run_original_copy(t: TestCase) -> void:
	t.begin("MOD-607 「原样」就是绘制脚本自己拼的块")
	for c in C.hand():
		var sc := _case(c[1])
		var ref: Array = ZS.shapes(c[1]["graph"], sc, MapView.NODE_RADIUS)
		var b := B.build(ZS, c[1]["graph"], sc, MapView.NODE_RADIUS, "原样")
		var same: bool = ref.size() == (b["shapes"] as Array).size()
		for i in mini(ref.size(), (b["shapes"] as Array).size()):
			same = same and ref[i]["poly"] == b["shapes"][i]["poly"]
		t.check(same, "%s：块与外缘一致" % c[0])


static func run_long_adjacent(t: TestCase) -> void:
	t.begin("MOD-607 长边贴邻：原样两级叠在一起；收紧点圈与异级裁剪在五步里都不叠，虚线外缘之间留得出缝")
	var c := C.long_adjacent()
	for zoom in [1.0, 1.6]:
		var raw := M.measure(ZS, _built(c, "原样", zoom))
		t.check(float(raw["overlap"]["抖动"]) > 1000.0, "缩放 %.1f 原样交叠 %.0f" % [zoom, raw["overlap"]["抖动"]])
		for method in ["收紧点圈", "异级裁剪"]:
			var m := M.measure(ZS, _built(c, method, zoom))
			for st in ["抖动", "内圈", "虚线"]:
				t.check(float(m["overlap"][st]) < 0.5, "缩放 %.1f %s %s 不叠（%.1f）" % [zoom, method, st, m["overlap"][st]])
			t.check(float(m["stroke_gap"]) >= B.SEP - 0.5, "缩放 %.1f %s 虚线外缘间距 %.1f" % [zoom, method, m["stroke_gap"]])
			t.check((m["lost"] as Array).is_empty(), "缩放 %.1f %s 没有保不住的点" % [zoom, method])


static func run_close_pair(t: TestCase) -> void:
	t.begin("MOD-607 极近两点：收紧后两点都保不住 → 单列并退回逐点提示，提示圈互不相压、也不压进异级底色")
	var c := C.close_pair()
	var b := _built(c, "收紧点圈")
	t.check(_lost_ids(b) == [1, 2], "保不住的点 %s" % str(_lost_ids(b)))
	t.check(float(M.hint_overlap(b)) < 0.5, "提示圈交叠 %.1f" % M.hint_overlap(b))
	for h in b["hints"]:
		var r: float = (h["ring"] as PackedVector2Array)[0].distance_to(_case(c)[h["id"]])
		t.check(r > MapView.NODE_RADIUS, "%d 号提示圈半径 %.1f 大过节点" % [h["id"], r])
	var m := M.measure(ZS, b)
	t.check(float(m["overlap"]["虚线"]) < 0.5, "两级不叠")


static func run_surround(t: TestCase) -> void:
	t.begin("MOD-607 包围：并块只留外缘，中危环把高危点盖住；收紧也救不了；异级裁剪挖洞、开缝后不叠且点都在")
	var c := C.surround()
	for method in ["原样", "按等级", "收紧点圈"]:
		var b := _built(c, method)
		t.check(1 in _lost_ids(b), "%s：高危 1 号落在中危里" % method)
	var cl := _built(c, "异级裁剪")
	var m := M.measure(ZS, cl)
	t.check(int(m["holes"]) == 1 and int(m["slits"]) == 1, "挖洞 %d 处、开缝 %d 块" % [m["holes"], m["slits"]])
	for st in ["抖动", "内圈", "虚线"]:
		t.check(float(m["overlap"][st]) < 0.5, "%s 不叠（%.1f）" % [st, m["overlap"][st]])
	t.check((m["lost"] as Array).is_empty(), "没有保不住的点（缝没穿过点）")
	t.check(int(m["unfill"]) == 0, "开缝后外缘剖得开")


static func run_isolated_merge(t: TestCase) -> void:
	t.begin("MOD-607 孤点与相近同级：原样漏画区表外的点；按等级都画；相近的同级块连成一块（随屏幕距离）")
	var c := C.isolated()
	t.check(_lost_ids(_built(c, "原样")) == [8, 9, 10], "原样漏画 %s" % str(_lost_ids(_built(c, "原样"))))
	t.check(_lost_ids(_built(c, "按等级")).is_empty(), "按等级不漏")
	t.check(M.measure(ZS, _built(c, "按等级"))["blocks"] == "1/2", "缩放 1：10 号并进 1-3 号那块")
	t.check(M.measure(ZS, _built(c, "按等级", 1.6))["blocks"] == "1/3", "缩放 1.6：隔得开了，不并")


static func run_merge_guard(t: TestCase) -> void:
	t.begin("MOD-607 连出来的那片碰到别的点就不并")
	var g := MapGraph.new()
	for spec in [[1, 2], [2, 2], [3, 0]]:
		var n := MapNode.new()
		n.id = spec[0]
		n.danger = spec[1]
		g.add_node(n)
	var a: PackedVector2Array = ZS._circle(Vector2(100, 300), 30.0)
	var b: PackedVector2Array = ZS._circle(Vector2(185, 300), 30.0)
	var free_sc := {1: Vector2(100, 300), 2: Vector2(185, 300), 3: Vector2(140, 500)}
	var block_sc := {1: Vector2(100, 300), 2: Vector2(185, 300), 3: Vector2(142.5, 300)}
	t.check(B._merge_near([a, b], g, free_sc, 2, 31.0).size() == 1, "空地上并成一块")
	t.check(B._merge_near([a, b], g, block_sc, 2, 31.0).size() == 2, "中间有普通点就不并")


static func run_pan(t: TestCase) -> void:
	t.begin("MOD-607 平移前后同坐标：挪回来与原来差不到半个像素，保不住的点一样")
	for c in C.hand():
		for method in B.METHODS:
			var b1 := B.build(ZS, c[1]["graph"], _case(c[1]), MapView.NODE_RADIUS, method)
			var b2 := B.build(ZS, c[1]["graph"], _case(c[1], 1.0, S.PAN_SHIFT), MapView.NODE_RADIUS, method)
			var d := M.pan_drift(b1, b2, S.PAN_SHIFT)
			t.check(d >= 0.0 and d < 0.5 and _lost_ids(b1) == _lost_ids(b2), "%s %s 偏差 %.2f" % [c[0], method, d])


static func run_free_maps(t: TestCase) -> void:
	t.begin("MOD-607 自由模式 7、11：只有高危一级，按等级与原样块数一致、不漏点")
	for s in C.FREE_SEEDS:
		var g := C.free_map(s)
		var vp := SubViewport.new()
		vp.size = Vector2i(1600, 1000)
		var view := MapView.new()
		vp.add_child(view)
		view.size = Vector2(1600, 1000)
		view.graph = g
		view.fit()
		var sc := {}
		var pos := view.positions()
		for id in pos:
			sc[id] = view.to_screen(pos[id])
		vp.free()
		var mid := 0
		for id in g.node_ids():
			mid += 1 if B.level_of(g, id) == 1 else 0
		t.check(mid == 0, "%d 号图没有中危点" % s)
		var raw := M.measure(ZS, B.build(ZS, g, sc, MapView.NODE_RADIUS, "原样"))
		var lv := M.measure(ZS, B.build(ZS, g, sc, MapView.NODE_RADIUS, "按等级"))
		t.check(raw["blocks"] == lv["blocks"], "%d 号图块 %s / %s" % [s, raw["blocks"], lv["blocks"]])
		t.check((lv["lost"] as Array).is_empty() and (lv["plain"] as Array).is_empty(), "%d 号图不漏点、不盖普通点" % s)


static func run_read_only(t: TestCase) -> void:
	t.begin("MOD-607 只读：拼块不改图、危险等级与区表")
	var c := C.isolated()
	var g: MapGraph = c["graph"]
	var before := [g.version, str(g.zones), g.edges.size()]
	var dangers: Array = []
	for id in g.node_ids():
		dangers.append(g.get_node(id).danger)
	for method in B.METHODS:
		_built(c, method)
	var after_d: Array = []
	for id in g.node_ids():
		after_d.append(g.get_node(id).danger)
	t.check(before == [g.version, str(g.zones), g.edges.size()] and dangers == after_d, "图、区表、等级不变")
