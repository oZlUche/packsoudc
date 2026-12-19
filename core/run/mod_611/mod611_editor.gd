## MOD-611：编辑器里的地图视图（只读：只换图、拖、滚轮、改窗口，不编辑）。编辑器从不调开图，进图靠 fit()；视图在横排容器里，
## 尺寸由容器排版给（无头时手动排两遍）。编辑器与它的子视口由调用方造好、注入（core 不认识界面）。
class_name Mod611Editor
extends RefCounted

const PROBE := preload("res://core/run/mod_611/mod611_probe.gd")
const SIZES := [Vector2i(1778, 1000), Vector2i(1600, 1000), Vector2i(1600, 1280), Vector2i(1600, 1000)]
const VARIANTS := ["直接", "拖动", "放大"]


static func settle(n: Node) -> void:
	if n is Container:
		n.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in n.get_children():
		settle(c)


## [param ed] = 已在 [param port] 里的编辑器；→ {rows, start, end, drift, last_at_fit}
static func run(ed, port: SubViewport, graph: MapGraph, variant: String) -> Dictionary:
	port.size = Vector2i(1600, 1000)
	settle(ed)
	settle(ed)
	ed.call("_set_graph", graph)
	var view = ed.get("_view")
	view.animate_moves = false
	view.fit()
	var p = PROBE.new(view)
	var last_at_fit: Vector2 = view.get("_last_size")
	match variant:
		"拖动":
			p.drag(Vector2(-180, 110))
		"放大":
			p.wheel((view.size as Vector2) * Vector2(0.6, 0.4), 3)
	var start: Dictionary = p.snap()
	var rows: Array = []
	for s in SIZES:
		var before: Dictionary = p.snap()
		port.size = s
		settle(ed)
		settle(ed)
		var after: Dictionary = p.snap()
		var j: Dictionary = p.judge(before, after)
		j.merge({"step": "窗口 %dx%d" % [s.x, s.y], "changed": (after.size as Vector2) != (before.size as Vector2), "from": before.size, "to": after.size,
			"before": before, "after": after, "clicks": p.neighbor_clicks()})
		rows.append(j)
	var end: Dictionary = p.snap()
	return {"rows": rows, "start": start, "end": end, "drift": ((end.anchor as Vector2) - (start.anchor as Vector2)) * float(end.zoom),
		"last_at_fit": last_at_fit, "variant": variant}
