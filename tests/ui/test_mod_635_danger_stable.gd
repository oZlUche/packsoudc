# MOD-635：危险区长路贴点与平移时的轮廓稳定性 —— 独立绘制副本（纯函数）+ 真实地图视图里原入口与副本同走一串缩放平移
extends RefCounted

const ZS := preload("res://ui/map/danger_zones.gd")
const ZONES := preload("res://core/run/mod_635/mod635_zones.gd")
const CASES := preload("res://core/run/mod_635/mod635_cases.gd")
const SURVEY := preload("res://core/run/mod_635/mod635_survey.gd")
const MEASURE := preload("res://core/run/mod_635/mod635_measure.gd")
const VIEW := preload("res://tools/mod_635_view.gd")
const LAYOUT := preload("res://tools/mod_635_layout.gd")
const R := 21.0


## 两组形状挪回同坐标后逐点的最大差（身份、画法、点数不同 → INF）
static func _diff(a: Array, sa: Vector2, b: Array, sb: Vector2) -> float:
	if a.size() != b.size():
		return INF
	var worst := 0.0
	for i in a.size():
		var pa: PackedVector2Array = a[i]["poly"]
		var pb: PackedVector2Array = b[i]["poly"]
		if a[i]["identity"] != b[i]["identity"] or a[i]["kind"] != b[i]["kind"] or pa.size() != pb.size():
			return INF
		for k in pa.size():
			worst = maxf(worst, (pa[k] - sa).distance_to(pb[k] - sb))
	return worst


## 同一倍率换平移：形状挪回来逐点相同，分组与画法也一样
static func run_pan_free(t: TestCase) -> void:
	for c in [CASES.dense_long(), CASES.mid_high(), CASES.surrounded()]:
		var a := ZONES.build_canvas(ZS, c["graph"], c["at"], 1.3, Vector2(40, 30), R)
		var b := ZONES.build_canvas(ZS, c["graph"], c["at"], 1.3, Vector2(-211.9, 133.1), R)
		var d := _diff(a, Vector2(40, 30), b, Vector2(-211.9, 133.1))
		t.check(d < 1e-3, "平移后挪回逐点相同（差 %s）" % d)


## 长条限宽：密集长边的长路 1—2 半径按贴着它中段的普通点 8 收紧（点到线段 70 → 至多 70 − 21 − 10）
static func run_capsule_narrowed(t: TestCase) -> void:
	var c := CASES.dense_long()
	var at: Dictionary = c["at"]
	var sp := {1: at[1], 2: at[2]}
	var others := PackedVector2Array([at[8]])
	var parts := ZONES.pieces(ZS, sp, others, [[1, 2]], R)
	var cap: PackedVector2Array = parts[2]
	var half := 0.0
	for p in cap:
		half = maxf(half, absf(p.y - 260.0))
	t.check(half <= 70.0 - R - 10.0 + 0.01, "长条半宽 %.2f 不超过 39" % half)
	var orig: Array = ZS.pieces(sp, others, [[1, 2]], R)
	var ohalf := 0.0
	for p in (orig[2] as PackedVector2Array):
		ohalf = maxf(ohalf, absf(p.y - 260.0))
	t.check(ohalf > half, "原样只看两端，更宽（%.2f）" % ohalf)


## 被包围：挖出洞的块整块退成逐点提示，每个危险点一个圈，原因写明；普通点不在任何形状里
static func run_surrounded_hints(t: TestCase) -> void:
	var c := CASES.surrounded()
	var out := ZONES.build_canvas(ZS, c["graph"], c["at"], 1.0, Vector2.ZERO, R)
	t.eq(out.size(), 6, "六个提示圈")
	for s in out:
		t.eq(String(s["kind"]), "hint", "退成提示")
		t.check(String(s["why"]).contains("洞"), "原因：%s" % s["why"])
	var m := MEASURE.frame(ZS, c["graph"], c["at"], out, R)
	t.eq(m["misdye"], [], "普通点 7 不染")
	t.eq(m["miss"], [], "危险点都有提示")


## 中高危相邻：普通点与中危点不落进高危底色，高危点不落进中危底色，各点都有自己这层
static func run_mid_high(t: TestCase) -> void:
	var c := CASES.mid_high()
	var out := ZONES.build_canvas(ZS, c["graph"], c["at"], 1.0, Vector2.ZERO, R)
	var m := MEASURE.frame(ZS, c["graph"], c["at"], out, R)
	t.eq(m["misdye"], [], "不误染")
	t.eq(m["miss"], [], "不漏点")
	t.eq(m["dash"], [], "虚线不穿点")
	var o := MEASURE.frame(ZS, c["graph"], c["at"], ZS.shapes(c["graph"], c["at"], R), R)
	t.check(not (o["misdye"] as Array).is_empty(), "原样误染 %s" % str(o["misdye"]))


static func _views(root: Window) -> Array:
	var port := SubViewport.new()
	port.size = Vector2i(1600, 1000)
	root.add_child(port)
	var o := MapView.new()
	var c: MapView = VIEW.new()
	for v in [o, c]:
		v.size = Vector2(1600, 1000)
		port.add_child(v)
	return [o, c, port]


## 真实地图视图：副本每帧不误染、不漏点、虚线不穿点、不交叉、剖得开；同一倍率平移不切换分组、同坐标差 0；
## 原入口在种子 7 染 0、45，被包围染 7，密集长边染 5～9
static func frame_views(t: TestCase, root: Window) -> void:
	var vs := _views(root)
	var want := {"free7": [0, 45], "surrounded": [7], "dense_long": [5, 6, 7, 8, 9], "mid_high": [7, 8]}
	for c in CASES.all():
		var tc := SURVEY.total(SURVEY.walk(ZS, c, vs[1], LAYOUT.of, R, "副本"))
		for key in ["misdye_frames", "miss_frames", "dash_frames", "cross_frames", "unfill_frames", "switches", "drift_bad"]:
			t.eq(int(tc[key]), 0, "%s 副本 %s" % [c["name"], key])
		t.check(float(tc["drift_max"]) < 0.001, "%s 副本同坐标差 %.4f" % [c["name"], tc["drift_max"]])
		if want.has(c["key"]):
			var to := SURVEY.total(SURVEY.walk(ZS, c, vs[0], LAYOUT.of, R, "原入口"))
			var pts: Array = (to["misdye_pts"] as Dictionary).keys()
			pts.sort()
			t.eq(pts, want[c["key"]], "%s 原入口误染的点" % c["name"])
	(vs[2] as Node).queue_free()


## 点击命中与路线不变：副本只换危险区形状，同一处 node_at / edge_at 与原入口相同
static func frame_hits_same(t: TestCase, root: Window) -> void:
	var vs := _views(root)
	var c: Dictionary = CASES.all()[0]
	for v in [vs[0], vs[1]]:
		SURVEY.setup(v, c, LAYOUT.of)
	var same := true
	var n := 0
	for x in range(0, 1600, 37):
		for y in range(0, 1000, 41):
			var p: Vector2 = (vs[0] as MapView).to_canvas(Vector2(x, y))
			n += 1
			if (vs[0] as MapView).node_at(p) != (vs[1] as MapView).node_at(p) or (vs[0] as MapView).edge_at(p) != (vs[1] as MapView).edge_at(p):
				same = false
	t.check(same, "%d 处命中都相同" % n)
	(vs[2] as Node).queue_free()
