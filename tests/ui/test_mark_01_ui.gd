extends RefCounted
## MARK-01 地图屏上的笔：右键插旗、连走途中的右键只停下；按住键拖和点；手柄；没用过就什么都不多。

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "mark01_ui"


static func _map(t: TestCase, root: Window) -> Array:
	S.cleanup(PREFIX)
	var game: Node = Setup._game(root, PREFIX, false)
	Card.prepare(t, game, &"marcus")
	return [game, game.base()]


static func frame_pen(t: TestCase, root: Window) -> void:
	t.begin("MARK-01 · 地图屏：没用过什么都不多；插旗拔旗换样子；拖着画、往回拖擦掉、逐个点；走一步自己擦；擦掉路线")
	var made := _map(t, root)
	var game: Node = made[0]
	var screen: Variant = made[1]
	var view: MapView = screen.map_view()
	var marks: MapMarks = screen.find_child("MapMarks", true, false)
	var run: RunState = game.flow.run
	t.check(not marks.bar.visible and run.pen.is_empty() and view.pen_bill.is_empty(), "没用过：没有小条，没有记号")
	var foot := run.travel.current_id
	var a: int = run.travel.available_moves()[0]
	view.press(view.positions()[a], MOUSE_BUTTON_RIGHT)
	t.eq(run.pen.flags, {a: 0}, "右键插旗")
	t.check(marks.bar.visible and not (marks.bar.find_child("Wipe", true, false) as Button).visible, "小条出来了，没画路没有「擦掉路线」")
	(marks.bar.find_child("Flag_2", true, false) as Button).pressed.emit()
	view.press(view.positions()[foot], MOUSE_BUTTON_RIGHT)
	t.eq(run.pen.flags, {a: 0, foot: 2}, "换了样子再插")
	view.press(view.positions()[foot], MOUSE_BUTTON_RIGHT)
	t.eq(run.pen.flags, {a: 0}, "再点拔掉")
	view.pen_pressed.emit(foot)
	view.pen_dragged.emit(a)
	view.pen_dragged.emit(foot)
	view.pen_dragged.emit(a)
	var b: int = MapNavigator.available_moves(run.map, a).filter(func(id: int) -> bool: return id != foot)[0]
	view.pen_dragged.emit(b)
	view.pen_released.emit()
	t.eq(run.pen.route, [foot, a, b] as Array[int], "从脚下拖出去；往回拖擦掉一步")
	t.eq((view.pen_bill["clock"] as Array).size(), 2, "算了两步")
	t.eq(run.travel.current_id, foot, "画路不走人")
	view.pen_pressed.emit(a)
	view.pen_released.emit()
	t.eq(run.pen.route, [foot, a, b, a] as Array[int], "接着点一个点，往后加一步")
	view.pen_pressed.emit(foot)
	view.pen_dragged.emit(a)
	view.pen_released.emit()
	t.eq(run.pen.route, [foot, a] as Array[int], "再从脚下拖 = 重画")
	var saved := RunSave.from_text(FileAccess.get_file_as_string(game.flow.save_path), run.items, run.enemies, run.sets)
	t.eq(saved.pen.to_dict() if saved != null else {}, run.pen.to_dict(), "画完就存了")
	(marks.bar.find_child("Wipe", true, false) as Button).pressed.emit()
	t.check(run.pen.route.is_empty() and view.pen_bill.is_empty(), "擦掉路线")
	marks.flag(a)
	t.check(not marks.bar.visible, "记号都没了，小条收起")
	game.free()
	S.cleanup(PREFIX)


static func frame_limits(t: TestCase, root: Window) -> void:
	t.begin("MARK-01 · 满了说一句；连走途中右键只停下；手柄挪点、插旗、画路、退一步、换旗")
	var made := _map(t, root)
	var game: Node = made[0]
	var screen: Variant = made[1]
	var view: MapView = screen.map_view()
	var marks: MapMarks = screen.find_child("MapMarks", true, false)
	var run: RunState = game.flow.run
	var ids := run.map.node_ids()
	for i in MapPen.FLAGS + 1:
		marks.flag(ids[i])
	t.eq(run.pen.flags.size(), MapPen.FLAGS, "最多六面")
	t.check(screen.notice_layer().lines().has(UiText.t("pen.full") % MapPen.FLAGS) or screen.notice_layer().pending().has(UiText.t("pen.full") % MapPen.FLAGS), "满了说一句")
	run.pen.flags.clear()
	screen._walk = [ids[1]] as Array[int]
	view.right_pressed.emit()
	view.press(view.positions()[ids[1]], MOUSE_BUTTON_RIGHT)
	t.check(not screen.walking() and run.pen.flags.is_empty(), "这一下只停住，不插旗")
	var foot := run.travel.current_id
	var a: int = run.travel.available_moves()[0]
	var dir: Vector2 = view.positions()[a] - view.positions()[foot]
	var button := (JOY_BUTTON_DPAD_RIGHT if dir.x > 0 else JOY_BUTTON_DPAD_LEFT) if absf(dir.x) >= absf(dir.y) else (JOY_BUTTON_DPAD_DOWN if dir.y > 0 else JOY_BUTTON_DPAD_UP)
	view.clear_hover()
	t.check(marks.pad(button) and view.hovered() >= 0 and view.hovered() != foot, "方向键停到那边的点上")
	view.point_at(a)
	marks.pad(JOY_BUTTON_X)
	t.eq(run.pen.flags, {a: 0}, "X 插旗")
	marks.pad(JOY_BUTTON_Y)
	t.eq(run.pen.route, [foot, a] as Array[int], "Y 画一步")
	marks.pad(JOY_BUTTON_RIGHT_SHOULDER)
	t.eq(run.pen.kind, 1, "右肩键换旗")
	marks.pad(JOY_BUTTON_LEFT_SHOULDER)
	t.check(run.pen.route.is_empty(), "左肩键退一步")
	t.check(not marks.pad(JOY_BUTTON_A), "别的键不占")
	for id in run.map.node_ids():
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			if not view.positions().has(view.next_node(id, d)):
				t.check(false, "挪到没有的点：%d" % id)
	t.check(InputKeys.keys_of(InputKeys.MAP_PEN) == ([KEY_D] as Array[Key]), "画路的键默认 D，能改")
	game.free()
	S.cleanup(PREFIX)
