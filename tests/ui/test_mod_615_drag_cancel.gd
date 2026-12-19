# MOD-615：编辑器拖动取消和右键删路的输入顺序 —— 经窗口投递给实际编辑器，只动内存副本
extends RefCounted

const SURVEY := preload("res://core/run/mod_615/mod615_survey.gd")
const WALK := preload("res://core/run/mod_615/mod615_walk.gd")


static func _walk(root: Window) -> Array:
	var port := SubViewport.new()
	port.size = Vector2i(1600, 1000)
	root.add_child(port)
	var ed: Control = load("res://ui/map_editor/map_editor.tscn").instantiate()
	port.add_child(ed)
	WALK.settle(ed)
	WALK.settle(ed)
	return [WALK.new(ed, port), port]


static func _find(res: Array, name: String) -> Dictionary:
	for r in res:
		if r.case == name:
			return r
	return {}


## 取消不删不连、拖过门槛的视野弹回、后续正常输入只生效一次（左右键松开先后、拖出视图、Shift、中键、传送、交叉处都一样）；
## 唯一的例外是「按住左键右键两下」：第二下右键照常删路
static func frame_cancel_then_next_once(t: TestCase, root: Window) -> void:
	var wp := _walk(root)
	var res := SURVEY.run_all(wp[0])
	t.eq(res.size(), SURVEY.plans(Vector2.ZERO).size(), "情形数")
	for r in res:
		if r.case == "普通路 · 按住左键右键两下":
			continue
		t.check(bool(r.judge.ok), "%s：%s" % [r.case, "；".join(PackedStringArray(r.judge.bad))])
	var twice := _find(res, "普通路 · 按住左键右键两下")
	t.check(not bool(twice.judge.ok), "按住左键时第二下右键删了路")
	t.eq(SURVEY._changes(twice.cancel), ["删 " + String(twice.pick)], "删的就是视图在目标点命中的那条")
	(wp[1] as Node).queue_free()


## 拖动门槛：挪 6 像素还是候选，7 像素变拖动；右键取消后视野回到按下时
static func frame_slop_edge(t: TestCase, root: Window) -> void:
	var wp := _walk(root)
	var res := SURVEY.run_all(wp[0])
	var six := _find(res, "普通路 · 恰在阈值（6 像素）取消")
	var seven := _find(res, "普通路 · 刚过阈值（7 像素）取消")
	t.check(bool(six.cancel[1].left_down) and not bool(six.cancel[1].dragging), "6 像素仍是候选")
	t.check(bool(seven.cancel[1].dragging) and (seven.cancel[1].pan_moved as Vector2).is_equal_approx(Vector2(7, 0)), "7 像素变拖动、地图跟着挪")
	t.check((seven.cancel[2].pan_moved as Vector2).is_equal_approx(Vector2(-7, 0)) and not bool(seven.cancel[2].left_down), "右键取消弹回")
	(wp[1] as Node).queue_free()


## 传送与交叉处：视图在目标点命中哪条，后续右键就删哪条（交叉处命中的是普通路，不是后加的传送）
static func frame_portal_and_cross(t: TestCase, root: Window) -> void:
	var wp := _walk(root)
	var res := SURVEY.run_all(wp[0])
	var portal := _find(res, "传送 · 阈值后取消")
	t.check(String(portal.pick).contains("传送"), "传送点命中传送 %s" % portal.pick)
	t.eq(portal.judge.follow, ["删 " + String(portal.pick)], "后续删传送")
	var cross := _find(res, "交叉处 · 阈值前取消")
	t.check(not String(cross.pick).contains("传送"), "交叉处命中普通路 %s" % cross.pick)
	t.eq(cross.judge.follow, ["删 " + String(cross.pick)], "后续删命中的那条")
	(wp[1] as Node).queue_free()


## 只动内存副本：章节地图的边表不变
static func frame_read_only(t: TestCase, root: Window) -> void:
	var before := WALK.order(SURVEY.base_graph())
	var wp := _walk(root)
	SURVEY.run_all(wp[0])
	t.eq(WALK.order(SURVEY.base_graph()), before, "章节地图不变")
	(wp[1] as Node).queue_free()
