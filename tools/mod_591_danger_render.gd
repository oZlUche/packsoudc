## MOD-591 危险区分级绘制时实际覆盖的节点和颜色（只读：不改绘制与地图视图，不改章节资产）：
##     xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_591_danger_render.gd -- --table [--shots <目录>]
## 无头跑（没有真实渲染）时只出分组、遮盖与该看见的颜色，像素那几列标「未测」。
## 退出 0 = 照原分组重拼的区块与绘制入口给的一样、独立画布上原次序每个取样点要么一致要么落在边缘带里，
## 且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const C := preload("res://core/run/mod_591/mod591_cases.gd")
const S := preload("res://core/run/mod_591/mod591_survey.gd")
const COL := preload("res://core/run/mod_591/mod591_colors.gd")
const CANVAS := preload("res://core/run/mod_591/mod591_canvas.gd")
const ZS := preload("res://ui/map/danger_zones.gd")
const SEED := 20265910
const VIEW := Vector2i(1280, 800)
## 缩放：fit() 给的整图缩放，再放大一档
const ZOOMS := [1.0, 1.6]
const WAIT := 4

static var all_ok := true

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _render := false
var _shots := ""
## 待办：{name, graph, zoom_k}
var _jobs: Array = []
var _job: Dictionary = {}
var _frames := 0
var _vp: SubViewport = null
var _view: MapView = null
var _pages: Array = []
var _lines: PackedStringArray = []
var _cvs: Array = []


func run() -> void:
	_files0 = _files()
	seed(SEED)
	_want = randi()
	_uid0 = ItemInstance._next_uid
	_render = DisplayServer.get_name() != "headless"
	var args := OS.get_cmdline_user_args()
	var at := args.find("--shots")
	if at >= 0 and at + 1 < args.size():
		_shots = args[at + 1]
		DirAccess.make_dir_recursive_absolute(_shots)
	for c in C.hand():
		for z in ZOOMS:
			_jobs.append({"name": c[0], "graph": c[1], "zk": z})
	for s in C.FREE_SEEDS:
		var g := C.free_map(s)
		for z in ZOOMS:
			_jobs.append({"name": "自由模式种子 %d" % s, "graph": g, "zk": z})
	_lines.append("# MOD-591 危险区分级绘制时实际覆盖的节点和颜色")
	_lines.append("")
	_lines.append("渲染：%s。视口 %d×%d，底色 %s（不铺底图），深色底图配色。每例先用真实地图视图（含路与图标）画，再在同尺寸独立画布上只用绘制入口画区块：原次序、反过来的次序、按节点等级分组。缩放 = 整图缩放 ×%s。" % [
		"有（%s）" % RenderingServer.get_video_adapter_name() if _render else "无（无头），像素列未测", VIEW.x, VIEW.y,
		COL.hex(UiPalette.bg()), " / ×".join(PackedStringArray(ZOOMS.map(func(x): return "%.1f" % x)))])


func tick(_delta: float) -> bool:
	if _done:
		return true
	if _job.is_empty():
		if _jobs.is_empty():
			_finish()
			return true
		_job = _jobs.pop_front()
		_start(_job)
		_frames = 0
		return false
	_frames += 1
	if _frames == 1:
		_view.fit()
		_view.zoom = _view.zoom * float(_job.zk)
		_view.center()
		_view.queue_redraw()
	elif _frames == 3:
		_analyze(_job)
	elif _frames == 3 + WAIT:
		_measure(_job)
		_vp.queue_free()
		for vp in _cvs:
			vp.queue_free()
		_cvs = []
		_job = {}
	return false


func _start(job: Dictionary) -> void:
	_vp = SubViewport.new()
	_vp.size = VIEW
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_view = MapView.new()
	_view.size = Vector2(VIEW)
	_view.animate_moves = false
	_vp.add_child(_view)
	_view.graph = job.graph


func _grab(vp: SubViewport) -> Image:
	if not _render:
		return null
	var img := vp.get_texture().get_image()
	return img if img != null and not img.is_empty() else null


## 同一视口尺寸上的独立画布（只画区块），过几帧再取图
func _canvas(shapes: Array, reverse: bool) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = VIEW
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cv = CANVAS.new()
	cv.size = Vector2(VIEW)
	cv.zs = ZS
	cv.shapes = shapes
	cv.bg = UiPalette.bg()
	cv.reverse = reverse
	vp.add_child(cv)
	root.add_child(vp)
	return vp


func _analyze(job: Dictionary) -> void:
	var g: MapGraph = job.graph
	var lay = _view.get("_layout")
	var pos: Dictionary = lay.positions(g, _view.canvas_rect())
	var screen := {}
	for id in pos:
		screen[id] = _view.to_screen(pos[id])
	job.screen = screen
	job.a = S.analyze(ZS, g, screen, MapView.NODE_RADIUS, UiPalette.bg(), false)
	_cvs = [_canvas(job.a.orig, false), _canvas(job.a.orig, true), _canvas(job.a.mine, false)]


func _measure(job: Dictionary) -> void:
	var a: Dictionary = job.a
	var screen: Dictionary = job.screen
	if not bool(a.same_entry):
		all_ok = false
	var full := _grab(_vp)
	var plain := _grab(_cvs[0])
	var rev := _grab(_cvs[1])
	var own := _grab(_cvs[2])
	var tag := "%s ×%.1f" % [job.name, float(job.zk)]
	if _shots != "":
		var stem := "%s_%s" % [_slug(job.name), ("z%.1f" % float(job.zk)).replace(".", "")]
		for pair in [["full", full], ["zones", plain], ["reversed", rev], ["by_level", own]]:
			if pair[1] != null:
				_save(pair[1], _shots.path_join("%s_%s.jpg" % [stem, pair[0]]), a.samples)
	var j_full := S.judge(a.samples, full, "want", true)
	var j_plain := S.judge(a.samples, plain, "want", false)
	var j_rev := S.judge(a.samples, rev, "want_rev", false)
	var j_own := S.judge(a.samples, own, "want_own", false)
	for v in j_plain:
		if v == "被图标遮挡" or v == "被路线遮挡" or v == "整片错色":
			all_ok = false
	_pages.append({"tag": tag, "name": job.name, "zk": job.zk, "a": a, "screen": screen, "zoom": _view.zoom,
		"j": [j_full, j_plain, j_rev, j_own], "px": S.pixels(a.samples, plain), "px_full": S.pixels(a.samples, full), "hand": not String(job.name).begins_with("自由")})


static func _slug(name: String) -> String:
	if name.begins_with("自由模式种子 "):
		return "free_" + name.substr(7)
	return {"中危高危贴邻（无区表）": "adjacent", "中危高危贴邻（带区表）": "adjacent_zones",
		"区外孤点": "outside", "无区表、同级不连通": "split_same", "中危高危叠放（长路）": "overlap"}.get(name, "case")


## 存图：取样点画个小十字（存出来的图上，不影响取样），缩到 960 宽
func _save(img: Image, path: String, samples: Array) -> void:
	var out := img.duplicate() as Image
	out.convert(Image.FORMAT_RGB8)
	for s in samples:
		var p: Vector2 = s.p
		for d in range(-3, 4):
			for q in [Vector2i(roundi(p.x) + d, roundi(p.y)), Vector2i(roundi(p.x), roundi(p.y) + d)]:
				if q.x >= 0 and q.y >= 0 and q.x < out.get_width() and q.y < out.get_height() and d != 0:
					out.set_pixelv(q, Color(0.1, 0.9, 1.0) if s.kind == "外沿" else Color(1, 1, 1))
	out.resize(960, int(960.0 * out.get_height() / out.get_width()), Image.INTERPOLATE_LANCZOS)
	out.save_jpg(path, 0.85)


static func _count(list: Array) -> String:
	var d := {}
	for v in list:
		d[v] = int(d.get(v, 0)) + 1
	var keys: Array = d.keys()
	keys.sort()
	return "、".join(PackedStringArray(keys.map(func(k): return "%s %d" % [k, int(d[k])])))


static func _cov(list: Array) -> String:
	if list.is_empty():
		return "—"
	return " → ".join(PackedStringArray(list.map(func(x): return "%d号%s%s" % [int(x[0]), "高" if int(x[1]) >= 2 else "中", "·内" if bool(x[2]) else ""])))


static func _ids(a: Array) -> String:
	return ", ".join(PackedStringArray(a.map(func(x): return str(x)))) if not a.is_empty() else "—"


func _finish() -> void:
	for pg in _pages:
		var a: Dictionary = pg.a
		var au: Dictionary = a.audit
		_lines.append("")
		_lines.append("## %s（视图缩放 %.3f）" % [pg.tag, float(pg.zoom)])
		_lines.append("")
		var lv := func(shapes: Array) -> String:
			var m := 0
			var h := 0
			for s in shapes:
				if int(s.level) >= 2:
					h += 1
				else:
					m += 1
			return "中 %d 块 / 高 %d 块" % [m, h]
		_lines.append("- 原分组 %d 组（%s）；按节点等级 %d 组（%s）。照原分组重拼与绘制入口一致：%s。" % [(a.drawn as Array).size(), lv.call(a.orig),
			(a.own as Array).size(), lv.call(a.mine), "是" if bool(a.same_entry) else "否"])
		_lines.append("- 漏画的危险点：%s；画错级的点：%s；等级 0 却画了：%s。自交的外缘 %d 块、内圈 %d 个。" % [_ids(au.dropped), _ids(au.wrong), _ids(au.extra),
			int(a.cross.outer), int(a.cross.inner)])
		var j: Array = pg.j
		_lines.append("- 取样 %d 点。完整视图：%s；独立画布原次序：%s；反次序：%s；按节点等级：%s。" % [(a.samples as Array).size(),
			_count(j[0]), _count(j[1]), _count(j[2]), _count(j[3])])
		if bool(pg.hand) and float(pg.zk) == 1.0:
			_lines.append("")
			_lines.append("| 点 | 节点等级 | 区表 | 原来画成 | 按等级 | 原区块遮盖（先后） | 按等级遮盖 |")
			_lines.append("|---:|---:|---|---|---|---|---|")
			for r in au.rows:
				_lines.append("| %d | %d | %s | %s | %s | %s | %s |" % [int(r.id), int(r.danger), str(r.zone) if int(r.zone) >= 0 else "—",
					["没画", "中危", "高危"][int(r.drawn)], ["—", "中危", "高危"][int(r.own)],
					_cov(a.cover_orig[r.id]), _cov(a.cover_own[r.id])])
		_lines.append("")
		_lines.append("| 点 | 取样 | 屏幕坐标 | 原区块遮盖 | 该看见（原 / 反次序 / 按等级） | 实得（完整 / 画布） | 完整视图 | 独立画布 | 反次序 | 按等级 |")
		_lines.append("|---:|---|---|---|---|---|---|---|---|---|")
		var shown := 0
		for i in (a.samples as Array).size():
			var s: Dictionary = a.samples[i]
			var interesting: bool = bool(pg.hand) or j[1][i] != "一致" or j[2][i] != "一致" or j[3][i] != "一致" \
				or (s.want as Color) != (s.want_own as Color) or (s.want as Color) != (s.want_rev as Color)
			if not interesting or (not bool(pg.hand) and shown >= 12):
				continue
			if s.kind == "图标" and not bool(pg.hand) and j[1][i] == "一致":
				continue
			shown += 1
			_lines.append("| %s | %s | (%d, %d) | %s | %s / %s / %s | %s / %s | %s | %s | %s | %s |" % [("%d–%d" % [int(s.id), int(s.to)]) if s.has("to") else str(s.id), s.kind, roundi(s.p.x), roundi(s.p.y),
				_cov(s.cover), COL.hex(s.want), COL.hex(s.want_rev), COL.hex(s.want_own), pg.px_full[i], pg.px[i], j[0][i], j[1][i], j[2][i], j[3][i]])
		if shown == 0:
			_lines.append("| — | 全部一致 | | | | | | | | |")
	print("\n".join(_lines))
	seed(SEED)
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out
