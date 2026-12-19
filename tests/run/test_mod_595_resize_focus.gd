# MOD-595：地图首次切换分辨率时视野是否保留 —— 用独立模拟对照真实 MapView
extends RefCounted

const SIM := preload("res://core/run/mod_595/mod595_sim.gd")


static func _make() -> Control:
	return MapView.new()


static func _run(root: Window, m: Dictionary, variant: String, mode: String) -> Dictionary:
	return SIM.run(_make, root, m.graph, m.skin, int(m.current), variant, mode)


## 地图屏搭法：视图开图时没记过尺寸，第一次改尺寸被判成「首次尺寸：整图居中」，之后每次保留中央
static func frame_first_resize_recenters(t: TestCase, root: Window) -> void:
	for m in SIM.maps():
		for v in ["直接", "拖动", "放大"]:
			var r := _run(root, m, v, "地图屏搭法")
			var rows: Array = r.rows
			t.eq(bool(r.start.last == Vector2.ZERO), true, "%s %s 开图时没记尺寸" % [m.name, v])
			t.eq(String(rows[0].got), "首次尺寸：整图居中", "%s %s 第一次改尺寸" % [m.name, v])
			t.check((rows[0].drift as Vector2).length() > 100.0, "%s %s 第一次改尺寸漂移明显" % [m.name, v])
			for i in range(1, rows.size()):
				t.check(bool(rows[i].ok), "%s %s 第 %d 次改尺寸保留" % [m.name, v, i + 1])


## 已有尺寸：同样的往返全部保留中央、往返不累计漂移
static func frame_known_size_keeps_anchor(t: TestCase, root: Window) -> void:
	for m in SIM.maps():
		for v in ["直接", "拖动", "放大", "转场中", "同宽高比"]:
			var r := _run(root, m, v, "已有尺寸")
			for row in r.rows:
				t.check(bool(row.ok), "%s %s %s" % [m.name, v, row.got])
			t.check((r.drift as Vector2).length() < 1.0, "%s %s 往返不漂移" % [m.name, v])


## 空格锁定：每次改尺寸后都把自己摆回正中
static func frame_lock_recenters_on_self(t: TestCase, root: Window) -> void:
	for m in SIM.maps():
		var r := _run(root, m, "空格锁定", "已有尺寸")
		for row in r.rows:
			t.eq(String(row.got), "锁定回正", "%s 锁定" % m.name)


## 改尺寸后点正中最近的点与邻点都点中想点的点
static func frame_clicks_hit(t: TestCase, root: Window) -> void:
	for m in SIM.maps():
		for md in SIM.MODES:
			var r := _run(root, m, "拖动", md)
			for row in r.rows:
				for c in row.clicks:
					t.eq(int(c[1]), int(c[0]), "%s %s 点击" % [m.name, md])
