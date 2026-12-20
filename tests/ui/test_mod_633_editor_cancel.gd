# MOD-633：地图编辑器取消后的按键释放与失焦恢复 —— 挡的规矩（纯逻辑）+ 实际编辑器里原入口与副本吃同一串输入
extends RefCounted

const LATCH := preload("res://core/run/mod_633/mod633_latch.gd")
const SURVEY := preload("res://core/run/mod_633/mod633_survey.gd")
const WALK := preload("res://core/run/mod_633/mod633_walk.gd")
const VIEW := preload("res://tools/mod_633_view.gd")


static func _held() -> RefCounted:
	var l: RefCounted = LATCH.new()
	l.call("cancelled")
	return l


## 取消后：同一次按住里的右键按下、松开都吞掉；左键松开撤挡（这一下也吞）；之后右键放行
static func run_latch_right_swallowed_until_left_up(t: TestCase) -> void:
	var l := _held()
	t.check(String(l.call("judge", LATCH.RIGHT, true, 3)) != "", "右键按下吞")
	t.check(String(l.call("judge", LATCH.RIGHT, false, 1)) != "", "右键松开吞")
	t.check(bool(l.get("held")), "还挡着")
	t.check(String(l.call("judge", LATCH.LEFT, false, 0)) != "", "左键松开吞")
	t.check(not bool(l.get("held")), "左键松开后撤挡")
	t.eq(String(l.call("judge", LATCH.RIGHT, true, 2)), "", "撤挡后右键放行")
	t.eq(int(l.get("swallowed")), 3, "吞了三下")


## 松开丢了：任一事件的掩码里没有左键就撤挡，这一下照常放行（不锁死）
static func run_latch_lost_release_opens(t: TestCase) -> void:
	var l := _held()
	t.eq(String(l.call("judge", 0, false, 0)), "", "掩码空的移动放行")
	t.check(not bool(l.get("held")), "撤挡")
	l = _held()
	t.eq(String(l.call("judge", LATCH.RIGHT, true, 2)), "", "掩码里没左键的右键按下直接放行")
	t.check(not bool(l.get("held")), "撤挡")


## 中键、滚轮、移动照常放行，挡照旧；又一次左键按下撤挡
static func run_latch_middle_and_motion_pass(t: TestCase) -> void:
	var l := _held()
	t.eq(String(l.call("judge", LATCH.MIDDLE, true, 5)), "", "中键按下放行")
	t.eq(String(l.call("judge", 0, false, 5)), "", "移动放行")
	t.eq(String(l.call("judge", LATCH.MIDDLE, false, 1)), "", "中键松开放行")
	t.check(bool(l.get("held")), "挡照旧")
	t.eq(String(l.call("judge", LATCH.LEFT, true, 1)), "", "又一次左键按下放行")
	t.check(not bool(l.get("held")), "撤挡")


## 失焦不撤挡；回焦时左键已放开就撤，仍按着就照旧；没挡着时失焦回焦什么也不动
static func run_latch_focus(t: TestCase) -> void:
	var l := _held()
	l.call("focus_out")
	t.check(bool(l.get("held")) and bool(l.get("away")), "失焦照旧挡着")
	l.call("focus_in", true)
	t.check(bool(l.get("held")) and not bool(l.get("away")), "回焦仍按着：照旧")
	l.call("focus_out")
	l.call("focus_in", false)
	t.check(not bool(l.get("held")), "回焦时已放开：撤挡")
	var idle: RefCounted = LATCH.new()
	idle.call("focus_out")
	idle.call("focus_in", false)
	t.check(not bool(idle.get("held")) and not bool(idle.get("away")) and (idle.get("notes") as Array).is_empty(), "没挡着：不动")


static func _walk(root: Window, as_copy: bool) -> Array:
	var port := SubViewport.new()
	port.size = Vector2i(1600, 1000)
	root.add_child(port)
	var make := func() -> Node:
		var ed: Control = load("res://ui/map_editor/map_editor.tscn").instantiate()
		port.add_child(ed)
		WALK.settle(ed)
		if as_copy:
			VIEW.install(ed)
		WALK.settle(ed)
		WALK.settle(ed)
		return ed
	return [WALK.new(make.call(), port, make), port]


static func _find(res: Array, name: String) -> Dictionary:
	for r in res:
		if r.case == name:
			return r
	return {}


## 副本：除观察项外，每个情形取消期不删不连、后续恰好删一条 / 连一条、后续不吞（不锁死）
static func frame_copy_all_cases(t: TestCase, root: Window) -> void:
	var wp := _walk(root, true)
	var res := SURVEY.judge(SURVEY.run_all(wp[0]))
	t.eq(res.size(), SURVEY.plans(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO).size(), "情形数")
	for j in res:
		if j.case in SURVEY.WATCH:
			continue
		t.check(bool(j.ok), "%s：取消期 %s，后续删 %s 连 %s%s" % [j.case, str(j.cancel), str(j.removed), str(j.added), "，后续被吞" if j.lock else ""])
	(wp[1] as Node).queue_free()


## 原入口：同一串输入下，按住左键时第二下右键、失焦切回仍按着、中键介入都会在取消期删路
static func frame_original_deletes(t: TestCase, root: Window) -> void:
	var wp := _walk(root, false)
	var res := SURVEY.judge(SURVEY.run_all(wp[0]))
	for name in ["普通路 · 取消后第二下右键", "传送 · 取消后第二下右键", "交叉处 · 取消后第二下右键", "普通路 · 失焦切回仍按着", "普通路 · 中键介入"]:
		var j := _find(res, name)
		t.eq((j.cancel as Array).size(), 1, "原入口 %s 取消期删了一条" % name)
	t.check(String(_find(res, "传送 · 取消后第二下右键").cancel[0]).contains("传送"), "传送点删的是传送")
	t.check(not String(_find(res, "交叉处 · 取消后第二下右键").cancel[0]).contains("传送"), "交叉处删的是普通路")
	t.check(bool(_find(res, "普通路 · 松开丢了").ok), "原入口丢了松开也不锁死")
	(wp[1] as Node).queue_free()


## 观察项：中键先清候选、重开时左键仍按着，副本与原入口一样会删（挡只管右键取消之后）
static func frame_watch_cases(t: TestCase, root: Window) -> void:
	var wp := _walk(root, true)
	var res := SURVEY.judge(SURVEY.run_all(wp[0]))
	for name in SURVEY.WATCH:
		t.eq((_find(res, name).cancel as Array).size(), 1, "%s：副本也删" % name)
	(wp[1] as Node).queue_free()


## 副本就地换视图：同位置、同开关；只动内存副本，章节地图不变
static func frame_install_and_read_only(t: TestCase, root: Window) -> void:
	var before := WALK.order(SURVEY.base_graph())
	var wp := _walk(root, true)
	var w = wp[0]
	var v = w.view
	t.check(v is VIEW, "视图换成副本")
	t.check(bool(v.show_backdrop) and bool(v.show_routes) and bool(v.show_free_slots), "开关照旧")
	t.eq((v as Node).get_parent().get_child_count(), 3, "侧栏、视图、信息栏三栏")
	t.eq((v as Node).get_index(), 1, "在原位置")
	SURVEY.run_all(w)
	t.eq(WALK.order(SURVEY.base_graph()), before, "章节地图不变")
	(wp[1] as Node).queue_free()
