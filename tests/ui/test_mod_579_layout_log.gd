## MOD-579：进图布局记录的汇总与对照（纯逻辑）。真实窗口逐帧在 tools/mod_579_layout_frames.gd（要 xvfb），这里不手设控件尺寸冒充实测
extends RefCounted

const Q := preload("res://core/run/mod_579/mod579_layout_log.gd")


static func _fr(f: int, view: Vector2, pan: Vector2, input: bool = false) -> Dictionary:
	return {"f": f, "view": view, "safe": Rect2(Vector2(0, 72), view - Vector2(0, 72)), "zoom": 1.0, "pan": pan, "pending": false, "input": input}


static func run_summarize(t: TestCase) -> void:
	var frames := [_fr(0, Vector2.ZERO, Vector2.ZERO), _fr(1, Vector2(1600, 1000), Vector2(10, 10)), _fr(2, Vector2(1600, 1000), Vector2(10, 10), true),
		_fr(3, Vector2(1777, 1000), Vector2(98, 10), true), _fr(4, Vector2(1777, 1000), Vector2(98, 10), true)]
	var s := Q.summarize(frames, [Vector2(1600, 1000), Vector2(1777, 1000)])
	t.eq(int(s["first_full"]), 1, "首次宽高齐备 = 第 1 帧")
	t.eq(int(s["last_relayout"]), 3, "最后一次重排 = 第 3 帧")
	t.eq(int(s["first_input"]), 2, "首次接到输入 = 第 2 帧")
	t.check(not bool(s["width_first"]), "一次换完：不算先宽后高")
	var w := Q.summarize(frames, [Vector2(1600, 1000), Vector2(1280, 1000), Vector2(1280, 720)])
	t.check(bool(w["width_first"]), "先只变宽、再变高：算先宽后高")
	var h := Q.summarize(frames, [Vector2(1600, 1000), Vector2(1600, 720), Vector2(1280, 720)])
	t.check(not bool(h["width_first"]), "先变高再变宽：不算")
	var none := Q.summarize([_fr(0, Vector2.ZERO, Vector2.ZERO)], [])
	t.eq(int(none["first_full"]), -1, "一直没尺寸：-1")
	t.eq(int(none["last_relayout"]), -1, "没重排：-1")


static func run_scale_kinds(t: TestCase) -> void:
	t.eq(Q.scale_kinds(1.0, Vector2(1600, 1000), Vector2(1600, 1000), 1.0), ["窗口即画布"] as Array[String], "窗口就是画布")
	var k := Q.scale_kinds(1.0, Vector2(1280, 720), Vector2(1777, 1000), 1.0)
	t.eq(k.size(), 1, "只有拉伸一项")
	t.check(k[0].begins_with("拉伸"), "16:9 窗口 → 拉伸成更宽的画布")
	var s := Q.scale_kinds(1.5, Vector2(1600, 1000), Vector2(1600, 1000), 2.0)
	t.eq(s.size(), 2, "系统缩放和内容缩放分开列")
	t.check(s[0].begins_with("系统缩放") and s[1].begins_with("内容缩放"), "先系统后内容（%s）" % [s])


static func run_compare(t: TestCase) -> void:
	var a := {"view": Vector2(1777, 1000), "safe": Rect2(0, 72, 1777, 928), "zoom": 1.2, "pan": Vector2(52, -301),
		"spawn_pos": {2: Vector2(1494, 118)}, "adj_pos": {3: Vector2(1619, 447)}, "adj_hit": {3: "地图·点 3"}}
	var same := a.duplicate(true)
	same["pan"] = Vector2(52.5, -301.2)
	t.eq(Q.compare(a, same), [] as Array[String], "差不到一个像素：一致")
	var b := a.duplicate(true)
	b["pan"] = Vector2(-554, 81)
	b["spawn_pos"] = {2: Vector2(889, 500)}
	var d := Q.compare(a, b)
	t.eq(d.size(), 2, "平移和人所在点两处不同（%s）" % [d])
	var c := a.duplicate(true)
	c["adj_hit"] = {3: "被 无 挡"}
	c["adj_pos"] = {3: Vector2(1619, 447), 11: Vector2(0, 0)}
	var e := Q.compare(a, c)
	t.eq(e.size(), 2, "邻点集合不同 + 探测结果不同（%s）" % [e])
	t.check(Q.inside(Rect2(0, 72, 1777, 928), Vector2(1494, 118)), "在安全区里")
	t.check(not Q.inside(Rect2(0, 72, 1777, 928), Vector2(1494, -169)), "在屏外")
