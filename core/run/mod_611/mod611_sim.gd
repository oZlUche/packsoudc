## MOD-611：模拟开图与改尺寸（直接改宿主控件的尺寸，视图铺满宿主，和地图屏的搭法一样：先设铺满再加进树）。同步跑，不等帧。
## 每个情形：照搭法开图 → 照动作动一下 → 一趟改尺寸（中间夹一次没实际改尺寸的设置与一次安全区往返）。
## 视图由调用方按记法造好（core 不认识界面）：make_view.call(记法) → 视图。
class_name Mod611Sim
extends RefCounted

const PROBE := preload("res://core/run/mod_611/mod611_probe.gd")

const S0 := Vector2(1600, 1000)     # 设计尺寸 16:10
const WIDE := Vector2(1778, 1000)     # 16:9 的档位在铺开模式下的视口
const TALL := Vector2(1600, 1280)     # 5:4
## 设置往返：读数层变高（文字放大）再回来 —— 视图尺寸不变、安全区变
const INSET := Rect2(0, 96, 0, 150)
## 一趟：["size", 尺寸] 改尺寸；["same"] 把尺寸设成现在的（没实际改）；["inset", 矩形] 改安全区
const TRIP := [["size", WIDE], ["same"], ["size", S0], ["inset", INSET], ["inset", Rect2()], ["size", TALL], ["size", S0]]
const RECORDS := ["宿主", "开图记", "就绪记"]
const SETUPS := ["已有尺寸", "延后布局", "出生点取景", "重新开图"]
const VARIANTS := ["直接", "展开途中", "拖动", "放大", "空格锁定", "缩到整图", "设置往返"]


## → {rows, start, end, drift（整趟回到 S0 后中央锚点的屏幕漂移）, opened（开图时记下的尺寸）, last_at_open}
static func run(make_view: Callable, parent: Node, m: Dictionary, record: String, setup: String, variant: String) -> Dictionary:
	var host := Control.new()
	host.size = Vector2.ZERO if setup == "延后布局" else S0
	parent.add_child(host)
	var view = make_view.call(record)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(view)
	view.animate_moves = false
	view.graph = m.graph
	view.skin = m.skin
	view.current_id = int(m.current)
	view.open_at(0.0, (m.graph as MapGraph).entry_ids.duplicate() if setup == "出生点取景" else [])
	if setup == "延后布局":
		host.size = S0
	var p = PROBE.new(view)
	if setup == "重新开图":
		host.size = WIDE
		host.size = S0
		p.drag(Vector2(-200, 120))
		view.open_at(0.0)
	var last_at_open: Vector2 = view.get("_last_size")
	match variant:
		"拖动":
			p.drag(Vector2(-260, 140))
		"放大":
			p.wheel(S0 * Vector2(0.7, 0.35), 3)
		"展开途中":
			view.node_front = 0.0
		"空格锁定":
			view.lock_on_player = true
		"缩到整图":
			p.wheel(S0 / 2.0, -30)
	var start: Dictionary = p.snap()
	var rows: Array = []
	var trip: Array = TRIP.duplicate()
	if variant == "设置往返":
		trip = [["inset", INSET], ["inset", Rect2()]] + trip     # 开图后先进设置改文字大小、再回来，之后才改窗口
	for step in trip:
		var before: Dictionary = p.snap()
		match step[0]:
			"size":
				host.size = step[1]
			"same":
				host.size = host.size
			"inset":
				view.content_inset = step[1]
		if variant == "空格锁定":
			view.pan = view.focus_pan(int(m.current))     # 按住空格时每帧把自己摆回正中（_process 那一段）
		var after: Dictionary = p.snap()
		var j: Dictionary = p.judge(before, after, int(m.current) if variant == "空格锁定" else -1)
		var changed: bool = (after.size as Vector2) != (before.size as Vector2)
		j.merge({"step": _step_name(step), "changed": changed, "from": before.size, "to": after.size, "before": before, "after": after,
			"clicks": p.neighbor_clicks()})
		rows.append(j)
	var end: Dictionary = p.snap()
	var opened: Array = view.get("opened") if view.get("opened") != null else []
	host.queue_free()
	return {"rows": rows, "start": start, "end": end, "drift": ((end.anchor as Vector2) - (start.anchor as Vector2)) * float(end.zoom),
		"opened": opened, "last_at_open": last_at_open, "record": record, "setup": setup, "variant": variant}


static func _step_name(step: Array) -> String:
	match step[0]:
		"size":
			var s: Vector2 = step[1]
			return "改尺寸 %dx%d" % [int(s.x), int(s.y)]
		"same":
			return "设同尺寸"
	return "安全区上 %d 下 %d" % [int((step[1] as Rect2).position.y), int((step[1] as Rect2).size.y)]


## 两张图：自由模式种子 31（同心环）与钟表沙漏种子 31（格阵），章节资产只读
static func maps() -> Array:
	var out: Array = []
	for path in ["res://data/chapters/free_mode.tres", "res://data/chapters/clockwork_hourglass.tres"]:
		var ch := load(path) as ChapterDef
		var g := ch.map_source.resolve(31)
		out.append({"name": "自由模式种子 31" if path.contains("free") else "钟表沙漏种子 31（格阵）", "graph": g,
			"skin": ch.map_skin, "current": g.entry_ids[0] if not g.entry_ids.is_empty() else g.node_ids()[0]})
	return out


## 一次的小结：首次实际改尺寸那步、之后实际改尺寸各步、没实际改尺寸各步
static func summary(r: Dictionary) -> Dictionary:
	var first := {}
	var later: Array = []
	var still: Array = []
	for row in r.rows:
		if not bool(row.changed):
			still.append(row)
		elif first.is_empty():
			first = row
		else:
			later.append(row)
	var later_ok := true
	for row in later:
		later_ok = later_ok and bool(row.ok)
	var still_ok := true
	for row in still:
		still_ok = still_ok and bool(row.ok)
	var hits_ok := true
	for row in r.rows:
		for c in row.clicks:
			hits_ok = hits_ok and int(c[0]) == int(c[1])
	return {"first": first, "first_ok": bool(first.get("ok", false)), "later_ok": later_ok, "still_ok": still_ok, "hits_ok": hits_ok,
		"same": bool(first.get("ok", false)) == later_ok}
