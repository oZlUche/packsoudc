## QA-Faithless-Scout (L1-07 display, acceptance skill-yield-core): the pre-battle Hiding Place line. When it works it reads
## in body ink; when it does not it names the reason in warn ink. Pointing at it or focusing it marks one qualifying 2x2
## on the player's board (the first by the judge order), gone on leave; several blocks add the "any one will do" line.
## Dragging hides the marks and a drop works them out again. No block, no marks. The marks ignore the mouse and never
## reach the save. The own card shows its kind and the bag-with-a-free-2x2 icon (#1545's way of wiring card art)
extends RefCounted

const F := preload("res://tests/ui/test_p07_andreus_scout_run_flow.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _rect_of(view: InventoryView, at: Vector2i) -> Rect2:
	return Rect2(view.cell_origin_px(at), Vector2.ONE * 2.0 * view.cell_px)


static func _shown(note: P07AndreusScoutRunNote) -> Array:
	var m := note.marks()
	var at: Variant = note.marked().get("at", null)
	return [m != null and m.visible, at, note.many.visible]


static func frame_hide_note_marks(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Scout L1-07 · 战前藏身一行：生效正文字色；指向 / 聚焦才在同包标一块 2×2（多块取首块并写「任一块即可」）；拖动让位、放下重算；没有合格块不标；不进存档")
	var got := F._take_hide(t, root, "qa_note")
	if got.is_empty():
		return
	var g: Node = got["g"]
	var run: RunState = got["run"]
	var flow: GameFlow = g.flow
	var id := F._node(run)
	t.check(id >= 0 and Support.walk_to(flow, id, GameFlow.Screen.PREBATTLE), "走到战前屏")
	var pre = g.overlay()
	var note: P07AndreusScoutRunNote = pre.hide_note() if pre != null and pre.screen == GameFlow.Screen.PREBATTLE else null
	t.not_null(note, "有藏身那一行")
	if note == null:
		L4._free(g)
		return
	var view: InventoryView = pre._inv.board_view
	var drag: DragLayer = pre._inv.drag_layer()
	t.eq([note.focus_mode, note.mouse_filter, note.marks() != null and note.marks().get_parent() == view, note.marks().mouse_filter if note.marks() != null else -1],
		[Control.FOCUS_ALL, Control.MOUSE_FILTER_STOP, true, Control.MOUSE_FILTER_IGNORE], "这一行能指向、能拿焦点；标记层挂在自己的棋盘上，不接鼠标（不挡拖放）")
	# Start: no 2x2 in any bag -> warn ink, and even when asked there is nothing to mark
	t.eq([note.line.theme_type_variation, note.line.text], [UiTheme.LABEL_WARN, P07AndreusScoutRun.tx("w_no_block")], "起手：提醒色写原因")
	note.grab_focus()
	t.eq(_shown(note), [false, null, false], "起手聚焦：没有合格块，不画假位置")
	note.release_focus()
	F._clear_block(t, run, "qa_note")
	t.eq([note.line.theme_type_variation, note.line.text], [&"", P07AndreusScoutRun.tx("w_ready")], "留出 2×2：正文字色写生效")
	t.eq(_shown(note), [false, null, false], "没指向、没聚焦：不标（不常亮）")
	var before := JSON.stringify(run.to_dict())
	note.mouse_entered.emit()
	t.eq(_shown(note), [true, F.HOLE, false], "指向：标出右包 (4,1) 那一块；只有一块，不写「任一块」")
	t.eq(note.marks().get("rect"), _rect_of(view, F.HOLE), "标记框正好是那 2×2 四格")
	t.eq(JSON.stringify(run.to_dict()), before, "标记不进这一趟的存档")
	note.mouse_exited.emit()
	t.eq(_shown(note), [false, null, false], "移开：标记消失")
	note.grab_focus()
	t.eq([note.has_focus(), _shown(note)], [true, [true, F.HOLE, false]], "键盘聚焦：同样标出那一块")
	var ale := ItemInstance.create(F._inert(flow.items))
	t.check(run.board.place(ale, F.HOLE, 0), "空位里放一件")
	t.eq([_shown(note), note.line.text], [[false, null, false], P07AndreusScoutRun.tx("w_no_block")], "填掉一格：标记跟着没了，改写原因")
	run.board.remove(ale.uid)
	t.eq(_shown(note), [true, F.HOLE, false], "拿走：重算，又标出来")
	drag.drag_started.emit(0)
	t.eq(_shown(note), [false, null, false], "拖动开始：标记让位给放置反馈")
	t.check(run.board.place(ale, F.HOLE, 0), "拖动中途那一格被占")
	drag.drag_finished.emit(0, true)
	t.eq(_shown(note), [false, null, false], "放下：按放下后的摆法重算（被占，不标）")
	drag.drag_started.emit(0)
	run.board.remove(ale.uid)
	drag.drag_finished.emit(0, true)
	t.eq(_shown(note), [true, F.HOLE, false], "再拖走、放下：重算后又标出来")
	var knife := F._at(run, F.KNIFE_AT)
	if knife != null:
		var at := knife.origin
		var rot := knife.rotation
		run.board.remove(knife.uid)
		var spots := P07AndreusScoutRun.spots(run.board)
		t.check(spots.size() > 1, "右包小刀也拿走：不止一块")
		t.eq(_shown(note), [true, spots[0]["at"], true], "多块：只标判定顺序第一块，并写「任一块即可，每战一次」")
		t.eq(note.many.text, P07AndreusScoutRun.tx("w_many"), "「任一块」那一行")
		run.board.place(knife, at, rot)
	else:
		t.check(false, "右包小刀还在")
	note.release_focus()
	t.eq(_shown(note), [false, null, false], "失去焦点：标记消失")
	L4._free(g)
	Support.cleanup(F.PREFIX)


static func frame_hide_card_face(t: TestCase, _root: Window) -> void:
	t.begin("QA-Faithless-Scout L1-07 · 藏身牌面：圆章放同包四格图标，写「常驻」；中英两语")
	var lang := UiText.lang
	for l in ["zh", "en"]:
		UiText.lang = l
		var card := P07FaithlessRunCards.make(P07AndreusScoutRun.HIDE, func() -> void: pass)
		var icon := card.find_child("Icon", true, false) as TextureRect
		var kind := card.find_child("Kind", true, false) as Label
		t.eq([icon != null and icon.texture != null, kind.text if kind != null else ""], [true, "常驻" if l == "zh" else "Passive"], "%s：圆章有图，写常驻" % l)
		t.check(P07AndreusScoutRun.tx("w_many") != "w_many" and P07AndreusScoutRun.tx("w_many") != "", "%s：「任一块」有字" % l)
		card.free()
	UiText.lang = lang
	t.check(UiTheme.has_art(P07FaithlessRun.card_icon(P07AndreusScoutRun.HIDE)), "图在 level/faithless_01P3")
