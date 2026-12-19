# MOD-611：开图时记有效尺寸 —— 独立视图副本（tools/mod_611_view.gd）对照宿主地图视图
extends RefCounted

const SIM := preload("res://core/run/mod_611/mod611_sim.gd")
const ED := preload("res://core/run/mod_611/mod611_editor.gd")


static func _make(rec: String) -> Control:
	var v := Mod611View.new()
	v.record = rec
	return v


static func _plain(_rec: String) -> Control:
	return MapView.new()


## 宿主：开图时尺寸已在（地图屏搭法），没记尺寸，第一次实际改窗口整图居中、跳走；之后保留
static func frame_host_first_resize_jumps(t: TestCase, root: Window) -> void:
	for m in SIM.maps():
		for v in ["直接", "拖动", "放大"]:
			var r := SIM.run(_make, root, m, "宿主", "已有尺寸", v)
			var s := SIM.summary(r)
			t.eq(r.last_at_open, Vector2.ZERO, "%s %s 开图后没记尺寸" % [m.name, v])
			t.check(not bool(s.first_ok) and (s.first.drift as Vector2).length() > 100.0, "%s %s 第一次改窗口跳走 %.0f" % [m.name, v, (s.first.drift as Vector2).length()])
			t.check(bool(s.later_ok), "%s %s 之后保留" % [m.name, v])


## 副本不记时和宿主一模一样（每步中央锚点、缩放相同）
static func frame_copy_matches_host(t: TestCase, root: Window) -> void:
	var m: Dictionary = SIM.maps()[0]
	for v in ["直接", "放大", "设置往返"]:
		var a := SIM.run(_plain, root, m, "宿主", "已有尺寸", v)
		var b := SIM.run(_make, root, m, "宿主", "已有尺寸", v)
		var same: bool = a.rows.size() == b.rows.size()
		for i in mini(a.rows.size(), b.rows.size()):
			same = same and (a.rows[i].after.anchor as Vector2).distance_to(b.rows[i].after.anchor) < 0.01 and is_equal_approx(float(a.rows[i].after.zoom), float(b.rows[i].after.zoom))
		t.check(same, "%s 副本与宿主逐步一致" % v)


## 开图记 / 就绪记：四种搭法、七种动作，首次和之后每次实际改窗口都对、没实际改尺寸的几步也对、点击都中
static func frame_records_keep(t: TestCase, root: Window) -> void:
	for rec in ["开图记", "就绪记"]:
		for m in SIM.maps():
			for setup in SIM.SETUPS:
				for v in SIM.VARIANTS:
					var s := SIM.summary(SIM.run(_make, root, m, rec, setup, v))
					t.check(bool(s.first_ok) and bool(s.later_ok) and bool(s.still_ok) and bool(s.hits_ok) and bool(s.same),
						"%s %s %s %s 首次 %s" % [rec, m.name, setup, v, s.first.get("got", "—")])


## 开图记在每条完成路径都记下了此刻的尺寸：当场开图（对准当前点 / 出生点取景）、延后到第一次 resized 再开、重新开图
static func frame_open_paths(t: TestCase, root: Window) -> void:
	var m: Dictionary = SIM.maps()[0]
	var want := {"已有尺寸": ["对准当前点"], "延后布局": ["对准当前点"], "出生点取景": ["出生点取景"], "重新开图": ["对准当前点", "对准当前点"]}
	for setup in SIM.SETUPS:
		var r := SIM.run(_make, root, m, "开图记", setup, "直接")
		var paths: Array = (r.opened as Array).map(func(x: Array) -> String: return x[0])
		t.eq(paths, want[setup], "%s 开图路径" % setup)
		t.eq(r.last_at_open, SIM.S0, "%s 开图后记的尺寸" % setup)


## 没实际改尺寸的几步单列：设同尺寸、安全区往返都有，且都判对
static func frame_still_steps(t: TestCase, root: Window) -> void:
	var r := SIM.run(_make, root, SIM.maps()[1], "开图记", "已有尺寸", "设置往返")
	var still: Array = (r.rows as Array).filter(func(x: Dictionary) -> bool: return not bool(x.changed))
	t.eq(still.size(), 5, "没实际改尺寸的几步")
	for row in still:
		t.check(bool(row.ok), "%s %s" % [row.step, row.got])


## 编辑器里的视图：fit 进图、尺寸由容器给（已记），改窗口时放大看局部保留中央、整图放得下居中，点击都中
static func frame_editor_view(t: TestCase, root: Window) -> void:
	var port := SubViewport.new()
	root.add_child(port)
	var ed: Control = load("res://ui/map_editor/map_editor.tscn").instantiate()
	port.add_child(ed)
	for v in ED.VARIANTS:
		var r := ED.run(ed, port, SIM.maps()[0].graph, v)
		t.check((r.last_at_fit as Vector2) != Vector2.ZERO, "%s 进图时已记尺寸" % v)
		for row in r.rows:
			var hit := true
			for c in row.clicks:
				hit = hit and int(c[0]) == int(c[1])
			t.check(bool(row.ok) and hit, "%s %s %s" % [v, row.step, row.got])
	port.queue_free()
