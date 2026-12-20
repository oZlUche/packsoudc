## MOD-623：危险区缩放后普通节点的误覆盖与外缘自交（独立绘制副本；不改地图视图、危险等级、区表与点击判定）
extends RefCounted

const ZS := preload("res://ui/map/danger_zones.gd")
const C := preload("res://core/run/mod_623/mod623_cases.gd")
const TR := preload("res://core/run/mod_623/mod623_trace.gd")
const F := preload("res://core/run/mod_623/mod623_fix.gd")
const S := preload("res://core/run/mod_623/mod623_survey.gd")


static func _place(g: MapGraph) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 1000)
	var view := MapView.new()
	vp.add_child(view)
	view.size = Vector2(1600, 1000)
	view.graph = g
	view.fit()
	var out := {"pos": view.positions(), "zoom": view.zoom, "pan": view.pan}
	vp.free()
	return out


static func _free7() -> Dictionary:
	var g := C.free_map(7)
	var pl := _place(g)
	return {"name": "自由模式 7", "graph": g, "pos": pl["pos"], "zoom": pl["zoom"], "pan": pl["pan"]}


static func _hand(c: Dictionary) -> Dictionary:
	return {"name": "手摆", "graph": c["graph"], "pos": c["at"], "zoom": 1.0, "pan": C.HAND_PAN}


static func _m(c: Dictionary, method: String, zoom: float, shift := Vector2.ZERO) -> Dictionary:
	var sc := C.screen_of(c, zoom, shift)
	return S.measure(ZS, c["graph"], sc, F.build(ZS, c["graph"], sc, MapView.NODE_RADIUS, method), MapView.NODE_RADIUS)


## 种子 7 缩放 1.6：原样染了普通点 0、45，首因是零件里的长条 41—42；重放与 shapes() 逐点一致
static func run_free7_repro(t) -> void:
	var c := _free7()
	var m := _m(c, "原样", 1.6)
	t.eq(m["hit"], [0, 45], "原样 1.6 倍染了普通点 0、45")
	var rec := TR.trace(ZS, c["graph"], C.screen_of(c, 1.6), MapView.NODE_RADIUS)
	t.check(bool(rec["must_match"]), "逐段重放与 shapes() 逐点一致")
	for id in [0, 45]:
		t.eq(String(rec["nodes"][id]["stage"]), "零件", "%d 从零件那一段起就被染" % id)
		t.check(String(rec["nodes"][id]["cause"]).contains("长条（41—42）"), "%d 首因是长条 41—42：%s" % [id, rec["nodes"][id]["cause"]])
	for method in ["局部退让", "退让加逐点提示"]:
		var f := _m(c, method, 1.6)
		t.eq(f["hit"], [], "%s 不再染普通点" % method)
		t.eq(f["dash"], [], "%s 虚线不压普通点" % method)
		t.eq(f["miss"], [], "%s 不漏画危险点" % method)
		t.eq(int(f["cross"]), 0, "%s 没有自交" % method)


## 包围：并块丢洞是首因；两种做法挖出洞、开缝，中间的普通点不再被染
static func run_surrounded(t) -> void:
	var c := _hand(C.surrounded())
	var rec := TR.trace(ZS, c["graph"], C.screen_of(c, 1.0), MapView.NODE_RADIUS)
	t.eq(String(rec["nodes"][7]["stage"]), "并块", "被包围的普通点 7 在并块那一段被染（零件都没碰到它）")
	t.eq(_m(c, "原样", 1.0)["hit"], [7], "原样染了 7")
	for method in ["局部退让", "退让加逐点提示"]:
		var b := F.build(ZS, c["graph"], C.screen_of(c, 1.0), MapView.NODE_RADIUS, method)
		t.check(not (b["shapes"][0]["holes"] as Array).is_empty(), "%s 挖出了洞并开了缝" % method)
		t.eq(_m(c, method, 1.0)["hit"], [], "%s 不再染 7" % method)


## 密集长边：首因是长条；局部退让有新引入的自交时，加逐点提示那条整块退成提示，不留自交也不漏画
static func run_dense_long(t) -> void:
	var c := _hand(C.dense_long())
	var rec := TR.trace(ZS, c["graph"], C.screen_of(c, 1.0), MapView.NODE_RADIUS)
	for id in [5, 6, 7]:
		t.check(String(rec["nodes"][id]["cause"]).contains("长条"), "%d 首因是长条" % id)
	var loose := _m(c, "局部退让", 1.0)
	var safe := _m(c, "退让加逐点提示", 1.0)
	t.eq(loose["hit"], [], "局部退让不染普通点")
	t.eq(int(safe["cross"]), 0, "退让加逐点提示没有自交")
	t.eq(safe["miss"], [], "退让加逐点提示不漏画（退成提示的危险点算画到）")
	if int(loose["cross"]) > 0:
		t.check(int(safe["hints"]) > 0, "局部退让自交时，另一条退成了逐点提示")


## 外缘自交：种子 11 缩放 1.1 原样第 2 块自交，首段是抖动；退让那步先退回磨圆，不再自交
static func run_free11_cross(t) -> void:
	var g := C.free_map(11)
	var pl := _place(g)
	var c := {"name": "自由模式 11", "graph": g, "pos": pl["pos"], "zoom": pl["zoom"], "pan": pl["pan"]}
	var rec := TR.trace(ZS, g, C.screen_of(c, 1.1), MapView.NODE_RADIUS)
	t.eq(rec["cross"].size(), 1, "原样 1.1 倍一块自交")
	t.eq(String(rec["cross"][0]["stage"]), "抖动", "自交从抖动那一段起")
	var b := F.build(ZS, g, C.screen_of(c, 1.1), MapView.NODE_RADIUS, "局部退让")
	var dew := false
	for s in b["shapes"]:
		dew = dew or bool(s["dewobble"])
	t.check(dew, "自交那块退回了磨圆（不抖）")
	t.eq(int(_m(c, "局部退让", 1.1)["cross"]), 0, "局部退让不再自交")


## 自交种类：真穿过 / 只在共点相切
static func run_cross_kind(t) -> void:
	t.eq(TR.cross_kind(PackedVector2Array([Vector2(0, 0), Vector2(10, 10), Vector2(10, 0), Vector2(0, 10)])), "交叉", "8 字形是交叉")
	t.eq(TR.cross_kind(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10)])), "", "正方形不交叉")
	var bow := PackedVector2Array([Vector2(0, 0), Vector2(5, 5), Vector2(10, 0), Vector2(10, 10), Vector2(5, 5), Vector2(0, 10)])
	t.eq(TR.cross_kind(bow), "相切", "两块在同一个顶点相接只算相切")
