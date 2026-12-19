## MOD-595：模拟改尺寸（直接改宿主控件的尺寸，视图铺满宿主，和地图屏的搭法一样：先设铺满再加进树）。
## 同步跑，不等帧。每个情形：开图稳定 → 照情形动一下（拖 / 放大 / 锁定 / 转场） → 尺寸来回切几趟。
class_name Mod595Sim
extends RefCounted

const PROBE := preload("res://core/run/mod_595/mod595_probe.gd")

const S0 := Vector2(1600, 1000)     # 设计尺寸 16:10
const WIDE := Vector2(1778, 1000)     # 16:9 的档位在铺开模式下的视口
const TALL := Vector2(1600, 1280)     # 5:4
const SAME := Vector2(1920, 1200)     # 同宽高比（只在模拟里会改视图尺寸）
const TRIP := [WIDE, S0, TALL, S0, WIDE, S0]
const VARIANTS := ["直接", "拖动", "放大", "空格锁定", "转场中", "同宽高比", "缩到最小", "拖到纸边"]
## 搭法：照地图屏（先设铺满再加进树，视图的 resized 在接上之前就发过了）/ 加进树之后宿主又改过一次尺寸
const MODES := ["地图屏搭法", "已有尺寸"]


## [param make_view] 造一个新视图；[param parent] 在树里；[param chapter] 取地图底图名；返回 {rows, start, end}
static func run(make_view: Callable, parent: Node, graph: MapGraph, skin: StringName, current: int, variant: String, mode: String = "地图屏搭法") -> Dictionary:
	var host := Control.new()
	host.size = S0
	parent.add_child(host)
	if mode == "已有尺寸":
		host.size = S0 + Vector2(0, 1)
	var view = make_view.call()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(view)
	if mode == "已有尺寸":
		host.size = S0
	view.animate_moves = false
	view.graph = graph
	view.skin = skin
	view.current_id = current
	view.open_at(0.0)
	var p = PROBE.new(view)
	match variant:
		"拖动":
			p.drag(Vector2(-260, 140))
		"放大":
			p.wheel(S0 * Vector2(0.7, 0.35), 3)
		"转场中":
			view.node_front = 0.0
		"缩到最小":
			p.wheel(S0 / 2.0, -30)
		"拖到纸边":
			p.drag(Vector2(3000, 2000))
	var start: Dictionary = p.snap()
	var rows: Array = []
	var trip: Array = [SAME, S0, SAME, S0] if variant == "同宽高比" else TRIP
	for s in trip:
		var before: Dictionary = p.snap()
		host.size = s
		if variant == "空格锁定":
			view.pan = view.focus_pan(current)     # 按住空格时每帧把自己摆回正中（_process 那一段）
		var after: Dictionary = p.snap()
		var j: Dictionary = p.judge(before, after, current if variant == "空格锁定" else -1)
		j.merge({"from": before.size, "to": after.size, "before": before, "after": after, "clicks": p.neighbor_clicks()})
		rows.append(j)
	var end: Dictionary = p.snap()
	host.queue_free()
	return {"rows": rows, "start": start, "end": end, "drift": ((end.anchor as Vector2) - (start.anchor as Vector2)) * float(end.zoom),
		"current": current, "variant": variant, "mode": mode}


## 两张图：自由模式种子 31（同心环）与钟表沙漏（格阵），章节资产只读
static func maps() -> Array:
	var out: Array = []
	for path in ["res://data/chapters/free_mode.tres", "res://data/chapters/clockwork_hourglass.tres"]:
		var ch := load(path) as ChapterDef
		var g := ch.map_source.resolve(31)
		out.append({"name": "自由模式种子 31" if path.contains("free") else "钟表沙漏种子 31（格阵）", "graph": g,
			"skin": ch.map_skin, "current": g.entry_ids[0] if not g.entry_ids.is_empty() else g.node_ids()[0]})
	return out
