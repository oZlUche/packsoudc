## 409（作者 2026-11-28「按推荐」）：左键开了头、还没落定时右键 = 这一下不算 —— 按钮按着没松、「再点一次」、框选、地图拖动 / 点 / 连走、滑条、浮窗、HUD 拖动
extends RefCounted

const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "rc409"


static func _mouse(pos: Vector2, button: MouseButton, pressed: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.position = pos
	e.global_position = pos
	e.button_index = button
	e.pressed = pressed
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed and button == MOUSE_BUTTON_LEFT else 0
	return e


static func _motion(pos: Vector2, rel: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	return e


static func frame_button_held(t: TestCase, root: Window) -> void:
	t.begin("409 第 1 条：左键按着按钮没松时右键 = 这一下不算；没取消照常按")
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	var b := Button.new()
	b.text = "按"
	b.position = Vector2(100, 100)
	b.size = Vector2(200, 60)
	var label := Label.new()     # 按钮上的字（不拦鼠标）也找得到按钮
	label.text = "字"
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_child(label)
	holder.add_child(b)
	var hits := [0]
	b.pressed.connect(func(): hits[0] += 1)
	var at := Vector2(200, 130)     # 事件按画布坐标送（push_input 第二个参数），不走窗口拉伸
	root.push_input(_motion(at, Vector2.ZERO), true)
	root.push_input(_mouse(at, MOUSE_BUTTON_LEFT, true), true)
	root.push_input(_mouse(at, MOUSE_BUTTON_LEFT, false), true)
	t.eq(hits[0], 1, "不取消：松开照常按")
	root.push_input(_mouse(at, MOUSE_BUTTON_LEFT, true), true)
	t.eq(RightCancel.button_of(label), b, "从字往上找到按钮")
	t.check(RightCancel.cancel_press(b), "按着时取消")
	root.push_input(_mouse(at, MOUSE_BUTTON_LEFT, false), true)
	t.eq(hits[0], 1, "取消之后松开不算")
	t.check(not b.disabled, "按钮还是亮的")
	root.push_input(_mouse(at, MOUSE_BUTTON_LEFT, true), true)
	root.push_input(_mouse(at, MOUSE_BUTTON_LEFT, false), true)
	t.eq(hits[0], 2, "下一次照常按")
	var stop := Panel.new()
	stop.mouse_filter = Control.MOUSE_FILTER_STOP
	b.add_child(stop)
	t.eq(RightCancel.button_of(stop), null, "中间隔着拦鼠标的控件：不算按在按钮上")
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	t.check(not RightCancel.cancel_press(b), "按下就生效的按钮：已经生效，不管")
	holder.queue_free()


static func run_two_step(t: TestCase) -> void:
	t.begin("409 第 2 条：「再点一次」等第二下时右键 = 立刻回弹")
	var done := [0]
	var a := ItemActions.make(&"sell", "出售", func(): done[0] += 1, true)
	var b := TipButton.make(a, TipButton.HALF)
	t.check(not b.disarm(), "没在等：右键不吃")
	b._on_pressed()
	t.check(b.confirming(), "第一下：等第二下")
	t.check(b.disarm(), "右键：回弹")
	t.check(not b.confirming() and b.text == "出售", "字回到「出售」")
	b._on_pressed()
	t.check(b.confirming(), "回弹之后再点还是第一下")
	b.free()


static func run_box_cancel(t: TestCase) -> void:
	t.begin("409 第 3 条：框着时右键 = 撤掉这个框")
	var v := InventoryView.new()
	v.box_press(Vector2(10, 10))
	v.box_motion(Vector2(200, 200))
	t.check(v.is_boxing(), "框着")
	v.box_cancel()
	t.check(not v.is_boxing(), "撤了")
	v.free()


static func frame_map(t: TestCase, root: Window) -> void:
	t.begin("409 第 4–6 条：地图拖着右键弹回、按在点上右键不走、连走途中右键停")
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.settings.ui_fades = false
	Support.pass_tutorials(flow)
	flow.begin(c.chapter, kit, 7, [] as Array[int], null)
	var map = game.base()
	var run: RunState = flow.run
	map.pick_spawn(run.map.entry_ids[0])
	var view: MapView = map._view
	view.zoom_at(view.size / 2.0, 2.0)     # 放大了才拖得动
	var pan0 := view.pan
	var from := view.size / 2.0
	view._gui_input(_mouse(from, MOUSE_BUTTON_LEFT, true))
	view._gui_input(_motion(from + Vector2(120, 40), Vector2(120, 40)))
	t.check(view.pan != pan0, "拖动了（%s → %s）" % [pan0, view.pan])
	view._gui_input(_mouse(from + Vector2(120, 40), MOUSE_BUTTON_RIGHT, true))
	t.eq(view.pan, pan0, "右键：视角弹回按下时")
	view._gui_input(_mouse(from + Vector2(120, 40), MOUSE_BUTTON_LEFT, false))
	t.eq(view.pan, pan0, "松开不再挪")
	# 按在隔壁点上、右键、松开 = 不走
	var here: int = run.travel.current_id
	var next: int = MapNavigator.available_moves(run.map, here)[0]
	var at := view.to_screen(view.positions()[next])
	view._gui_input(_mouse(at, MOUSE_BUTTON_LEFT, true))
	view._gui_input(_mouse(at, MOUSE_BUTTON_RIGHT, true))
	view._gui_input(_mouse(at, MOUSE_BUTTON_LEFT, false))
	t.eq(run.travel.current_id, here, "按在点上右键：这一下不走")
	view._gui_input(_mouse(at, MOUSE_BUTTON_LEFT, true))
	view._gui_input(_mouse(at, MOUSE_BUTTON_LEFT, false))
	t.check(run.travel.current_id == next or flow.screen != GameFlow.Screen.MAP, "不取消：照常走")
	# 连走途中右键
	map._walk = [here] as Array[int]
	t.check(map.walking(), "连走中")
	view.right_pressed.emit()
	t.check(not map.walking(), "右键：停")
	t.check(not map.stop_walk(), "不连走时右键什么也不做")
	game.queue_free()
	Support.cleanup(PREFIX)


static func frame_slider_window_hud(t: TestCase, root: Window) -> void:
	t.begin("409 第 7–9 条：滑条回原值、浮窗回原位、HUD 拖动回原位")
	var s := StoneSlider.new()
	s.min_value = 0.0
	s.max_value = 100.0
	s.value = 30.0
	s.size = Vector2(300, 40)
	root.add_child(s)
	s._gui_input(_mouse(Vector2(250, 20), MOUSE_BUTTON_LEFT, true))
	t.check(s.value != 30.0, "按下就改了值（%.1f）" % s.value)
	s._gui_input(_mouse(Vector2(250, 20), MOUSE_BUTTON_RIGHT, true))
	t.eq(s.value, 30.0, "右键：回原值")
	s._gui_input(_motion(Vector2(280, 20), Vector2(30, 0)))
	s._gui_input(_mouse(Vector2(280, 20), MOUSE_BUTTON_LEFT, false))
	t.eq(s.value, 30.0, "之后挪、松开都不改")
	s.queue_free()
	var w := HudWidget.new()
	w.position = Vector2(40, 40)
	root.add_child(w)
	w._dragging = true
	w._pos_from = w.global_position
	w.global_position = Vector2(400, 300)
	w.cancel_drag()
	t.eq(w.global_position, Vector2(40, 40), "HUD 小部件回原位")
	t.check(not w._dragging, "不再拖")
	w.queue_free()
