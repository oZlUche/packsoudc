## 独立输入窗口隔开正式拖放、快捷出售和合成。悬停只算当前候选，不提交。
extends Window

const Trial := preload("res://core/run/layout_trial.gd")
const DESIGN := Vector2i(1180, 740)
var trial: Trial
var grid := InventoryView.new()
var _run: RunState
var _list := VBoxContainer.new()
var _tray := ScrollContainer.new()
var _report: Label
var _hint: Label
var _details: Button
var _expanded := false
var _uid := 0
var _offset := Vector2i.ZERO
var _rotation := 0
var _members: Array[int] = []
var _last := []
var _cursors: Array[BoardCursor] = []
## 手停在哪儿（窗内坐标）
var _at := Vector2.ZERO
var _names := {}
## P04「试试留空」：演示模式（开窗前设）—— 草稿局（[EmptySlotDemo]）、没有「确认摆放」，换成「完成」；
## 关窗时回调 [member on_end]（真 = 这次成功改变过布局，[member LayoutTrial.changed_once]；按「完成」还是关窗不影响），宿主记体验状态、给来源提示
var demo := false
var on_end := Callable()
var _ended := false
## 演示时收尾那颗键的字（P07-0 大地试摆写「返回」）
var done_key := "trial.demo_done"
## 底部那一行操作键（子类在 [method _more_controls] 里往后加）
var controls: HBoxContainer = null
## 整块石板面板：按 [constant DESIGN] 排版，窗不够大时它自己缩（[WindowFit]）
var panel: Control = null


func start(run: RunState) -> void:
	_run = run
	trial = _make_trial(run)
	var grouped := {}
	for inst: ItemInstance in run.board.items() + run.storage.items():
		grouped.get_or_add(Names.of_item(inst), []).append(inst.uid)
	for title_text in grouped:
		var ids: Array = grouped[title_text]
		for i in ids.size():
			_names[ids[i]] = title_text if ids.size() == 1 else "%s · %d" % [title_text, i + 1]
	title = UiText.t(_title_key())
	transient = true
	exclusive = true
	unresizable = true
	var stone := PanelContainer.new()
	UiTheme.stone(stone, UiTheme.ART_STONE_SLATE, 0)
	add_child(stone)
	panel = stone
	var bg := Control.new()
	stone.add_child(bg)
	_hint = _label(bg, Vector2(26, 12), Vector2(1128, 60), 18)
	var area := Vector2(630, 400)
	var inside := area - Vector2.ONE * BoardFrame.box("player", false).content_margin_left * 2
	grid.cell_px = minf(66.0, minf(inside.x / run.board.size.x, inside.y / run.board.size.y))
	grid.inventory = trial.board
	grid.view_mode = InventoryView.VIEW_LINKS
	grid.box_select = true
	var frame := BoardFrame.wrap(grid, "player")
	bg.add_child(frame)
	frame.size = grid.size + Vector2.ONE * frame.inset() * 2
	frame.position = Vector2(22, 72) + (area - frame.size) * 0.5
	grid.grab_requested.connect(_grab)
	grid.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: quick(uid))
	_cursors = [] as Array[BoardCursor]
	BoardCursor.on(grid, TrialHand.new(self), _cursors)
	BoardCursor.on(_list, BoardHand.RowHand.new(_bench_keys, _pick_at, TrialHand.new(self), 1), _cursors)

	_label(bg, Vector2(26, 478), Vector2(625, 42), 17).text = UiText.t(_bench_key())
	_tray.position = Vector2(26, 523)
	_tray.size = Vector2(620, 116)
	bg.add_child(_tray)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tray.add_child(_list)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(682, 72)
	scroll.size = Vector2(475, 631)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(scroll)
	_report = _label(scroll, Vector2.ZERO, Vector2.ZERO, 18)
	_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls = UiTheme.hbox(14)
	controls.position = Vector2(26, 646)
	bg.add_child(controls)
	controls.add_child(UiTheme.make_stone_button(UiText.t("trial.undo"), _undo))
	_details = UiTheme.make_stone_button(UiText.t("trial.details"), _toggle)
	controls.add_child(_details)
	if demo:
		controls.add_child(UiTheme.make_stone_button(UiText.t(done_key), _finish, true))
	else:
		controls.add_child(UiTheme.make_stone_button(UiText.t("trial.cancel"), _close))
		controls.add_child(UiTheme.make_stone_button(UiText.t("trial.apply"), _apply, true))
		var bar := UiTheme.hbox(10)
		_hint.size.x = 635
		bar.position = Vector2(682, 14)
		bg.add_child(bar)
		bar.add_child(UiTheme.make_stone_button(_bp("记布局", "Remember"), _remember))
		bar.add_child(UiTheme.make_stone_button(_bp("复原", "Recall"), _recall.bind(false)))
		bar.add_child(UiTheme.make_stone_button(_bp("允许同款", "Allow same type"), _recall.bind(true)))
		_setup_gap(bg, scroll)     # LIVE-BPGAP-71：缺件追踪正式可用，出征背包打开试摆即有
	_more_controls(bg)
	close_requested.connect(_close)
	window_input.connect(_handle)
	_refresh()
	WindowFit.popup(self, DESIGN, panel)     # QA-Trial-Viewport P2：面板按 DESIGN 排、自己缩，画面与点击同一套变换


## P07-0：子类换掉试摆对象、标题、暂存栏字样，往窗口里加自己的键（默认 = 背包试摆 / 试试留空）
func _make_trial(run: RunState) -> Trial:
	return Trial.new(run, demo)


func _title_key() -> String:
	return "trial.demo_title" if demo else "trial.title"


func _bench_key() -> String:
	return "trial.demo_bench" if demo else "trial.bench"


func _more_controls(_bg: Control) -> void:
	pass


func _label(parent_node: Node, pos: Vector2, box: Vector2, px: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = box
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(label, px, Color("f6e8cd"))
	parent_node.add_child(label)
	return label


func _refresh() -> void:
	_refresh_gap()
	grid.inventory = trial.board
	grid.clear_preview()
	_hint.text = UiText.t("trial.hint")
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for uid in trial.bench():
		var b := UiTheme.make_stone_button(_name(uid), _pick.bind(uid))
		_list.add_child(b)
	_report.text = describe(trial.board)


func _pick(uid: int) -> void:
	_begin(uid, Vector2i.ZERO, [])


func _bench_keys() -> Array:
	return _list.get_children()


func _pick_at(i: int, twice: bool) -> void:
	var uid: int = trial.bench()[i]
	if twice:
		quick(uid)
	else:
		_pick(uid)


## 双击：棋盘上的收进暂存，暂存的放到第一个放得下的地方
func quick(uid: int) -> bool:
	if _uid != 0:
		_cancel_drag()
	var home := trial.board.get_item(uid)
	var ok := false
	if home != null:
		ok = trial.move(uid, home.origin, home.rotation, [], true)
	else:
		var spot := trial.board.find_first_fit(trial.item(uid).def)
		if spot["found"]:
			ok = trial.move(uid, spot["origin"], spot["rotation"])
		else:
			trial.reason = "trial.invalid"
	_refresh()
	if not ok:
		_hint.text = UiText.t(trial.reason)
	return ok


func _grab(_view: ContainerView, uid: int, pos: Vector2) -> void:
	if _uid != 0 or not trial.board.has_item(uid):
		return
	_begin(uid, grid.cell_at_local(pos) - trial.board.get_item(uid).origin, grid.group_for(uid))


func _begin(uid: int, offset: Vector2i, members: Array[int]) -> void:
	if _uid != 0:
		return
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_uid = uid
	_members = members
	_offset = offset
	_rotation = trial.board.get_item(uid).rotation if trial.board.has_item(uid) else trial.item(uid).rotation
	_last = []
	_hint.text = _name(uid) + "   " + UiText.t("trial.hint")


func _handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _uid == 0:
			_close()
		else:
			_cancel_drag()
		set_input_as_handled()
		return
	if _uid == 0:
		return
	if event is InputEventKey:
		if event.pressed and not event.echo and InputKeys.is_key_of(event, InputKeys.ROTATE_CW):
			_turn(1)
			set_input_as_handled()
		elif event.pressed and not event.echo and InputKeys.is_key_of(event, InputKeys.ROTATE_CCW):
			_turn(-1)
			set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		_hover(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_cancel_drag()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			_turn(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click and not trial.board.has_item(_uid):
			quick(_uid)
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_drop(event.position)
		set_input_as_handled()


## 拿着转一步，抓着的那一格跟着转
func _turn(step: int) -> void:
	if _uid == 0:
		return
	if not _members.is_empty():
		_hint.text = UiText.t("trial.group")
		return
	var span := trial.item(_uid).def.shape.size_rotated(_rotation)
	_offset = Vector2i(span.y - 1 - _offset.y, _offset.x) if step > 0 else Vector2i(_offset.y, span.x - 1 - _offset.x)
	_rotation = posmod(_rotation + step, 4)
	_hover(_at)


## 键盘、手柄在试摆棋盘上按格走
class TrialHand extends BoardHand.GridHand:
	var win

	func _init(p_win) -> void:
		super(p_win.grid, null, p_win._undo)
		win = p_win

	func holding() -> bool:
		return win._uid != 0

	func pick(c: Vector2i) -> void:
		var uid := view.uid_at_cell(c)
		if uid != GridInventory.EMPTY_UID:
			win._grab(view, uid, rect(c).get_center())
			hover(c)

	func hover(c: Vector2i) -> void:
		if holding():
			win._hover(at(c))

	func put(c: Vector2i) -> void:
		win._drop(at(c))

	func turn(step: int) -> void:
		win._turn(step)

	func cancel() -> void:
		win._cancel_drag()


func _hover(pos: Vector2) -> void:
	_at = pos
	var at := grid.cell_at_global(pos) - _offset
	var park := _tray.get_global_rect().has_point(pos)
	var on_board := grid.get_global_rect().has_point(pos)
	var key := [at, _rotation, park, on_board]
	if _last == key:
		return
	_last = key
	var candidate := trial.preview(_uid, at, _rotation, _members, park) if park or on_board else null
	grid.inventory = candidate if candidate != null else trial.board
	grid.clear_preview()
	if candidate == null:
		if on_board:
			grid.set_preview(trial.item(_uid).def.cells_rotated(_rotation), at, false)
		_hint.text = UiText.t(trial.reason if (on_board or park) else "trial.hint")
	else:
		_hint.text = _name(_uid) + "   " + UiText.t("trial.note")
	_report.text = describe(grid.inventory)


func _drop(pos: Vector2) -> void:
	var park := _tray.get_global_rect().has_point(pos)
	var why := ""
	if park or grid.get_global_rect().has_point(pos):
		if not trial.move(_uid, grid.cell_at_global(pos) - _offset, _rotation, _members, park):
			why = trial.reason
	_cancel_drag()
	if why != "":
		_hint.text = UiText.t(why)


func _cancel_drag() -> void:
	grid.mouse_filter = Control.MOUSE_FILTER_STOP
	_uid = 0
	InventoryView.set_focused(null, get_tree())
	_refresh()


func _undo() -> void:
	trial.undo()
	_refresh()


func _toggle() -> void:
	_expanded = not _expanded
	_details.text = UiText.t("trial.less" if _expanded else "trial.details")
	_report.text = describe(trial.board)


func _apply() -> void:
	if trial.confirm():
		_close()
	else:
		_hint.text = UiText.t(trial.reason)


## 演示：按「完成」
func _finish() -> void:
	_close()


func _end() -> void:
	if demo and not _ended:
		_ended = true
		if on_end.is_valid():
			on_end.call(trial != null and trial.changed_once)


## 演示开头那句：条件和差值（名字按当前语言取正式名）
func demo_hint() -> String:
	var n := func(id: StringName) -> String: return Names.of(_run.items.get_def(id))
	return UiText.t("trial.demo_hint") % [n.call(EmptySlotDemo.SHIELD), n.call(EmptySlotDemo.PACK), n.call(EmptySlotDemo.FILLER), n.call(EmptySlotDemo.SATCHEL)]


func _close() -> void:
	_end()
	InventoryView.set_focused(null, get_tree())
	hide()
	queue_free()


func _name(uid: int) -> String:
	return UiText.t("skill.fist") if uid == ItemInstance.NONE else _names.get(uid, "?")


func _link(key: Array) -> String:
	var prefix := UiText.t("trial." + key[0]) + "  "
	if key[0] == "set":
		return prefix + Names.of(_run.sets.get_def(key[1])) + " ×" + str(key[2])
	return prefix + _name(key[1]) + " ↔ " + _name(key[2])


static func arrow(a: float, b: float, suffix := "") -> String:
	var direction := "↑" if b > a else ("↓" if b < a else "=")
	return "%s%s  %s  %s%s" % [String.num(a, 4).trim_suffix(".0"), suffix, direction, String.num(b, 4).trim_suffix(".0"), suffix]


func _stats(lines: Array[String], heading: String, a: Dictionary, b: Dictionary, show_all: bool) -> void:
	var keys := a.duplicate()
	keys.merge(b)
	var rows: Array[String] = []
	for key in keys:
		var old := int(a.get(key, 0))
		var now := int(b.get(key, 0))
		if old == now and not show_all:
			continue
		var percent := BattleStats.is_percent(key)
		var scale := (100.0 if percent else 1.0) / StatMath.ONE
		rows.append(Glossary.stat_name(key) + "   " + arrow(old * scale, now * scale, "%" if percent else ""))
	if not rows.is_empty():
		lines.append("\n" + heading)
		lines.append_array(rows)


## P04：构筑三层（词条 / 孤王行囊 / 大地守护）在原布局和这一版之间变了的行：失去的「−」、新得的「+」，失效原因点名第二件或跨包
func _build_changes(lines: Array[String], target: GridInventory) -> void:
	var faith := _run.selected_faith
	var uids := {}
	for inst: ItemInstance in _run.board.items() + target.items():
		uids[inst.uid] = true
	for uid in uids:
		var before := _build_lines(_run.board, uid, faith)
		var after := _build_lines(target, uid, faith)
		for line in before:
			if not after.has(line):
				lines.append("− " + _name(uid) + "  " + line)
		for line in after:
			if not before.has(line):
				lines.append("+ " + _name(uid) + "  " + line)


func _build_lines(board: GridInventory, uid: int, faith: StringName) -> Array[String]:
	var out: Array[String] = []
	if not board.has_item(uid):
		return out
	for line in BuildTip.short_lines(BuildTip.rows(board.get_item(uid), board, [], faith)):
		out.append(Glossary.strip_bbcode(line))
	return out


func describe(target: GridInventory) -> String:
	var a := trial.original
	var b := trial.measure(target)
	var lines: Array[String] = []
	if demo:
		lines.append(demo_hint() + "\n")     # 演示的条件和差值放在右栏最上面（顶端那行只放操作，大字号也不压棋盘）
	for key in a.totals:
		lines.append(UiText.t("trial." + key) + "   " + arrow(a.totals[key], b.totals[key], "%" if key == "fill" else ""))
	var removed := trial.outgoing(target)
	var added := []
	for inst: ItemInstance in target.items():
		if not _run.board.has_item(inst.uid):
			added.append(inst.uid)
	for uid in removed:
		lines.append("− " + UiText.t("trial.out") + "  " + _name(uid))
	for uid in added:
		lines.append("+ " + UiText.t("trial.in") + "  " + _name(uid))
	for key in a.links:
		if not b.links.has(key):
			lines.append("− " + UiText.t("trial.lost") + "  " + _link(key))
	for key in b.links:
		if not a.links.has(key):
			lines.append("+ " + UiText.t("trial.new") + "  " + _link(key))
		elif _expanded:
			lines.append("= " + _link(key))
	_stats(lines, UiText.t("trial.unit"), a.unit, b.unit, _expanded)
	for uid in a.conditions:
		for line in a.conditions[uid]:
			if not b.conditions.get(uid, []).has(line):
				lines.append("− " + _name(uid) + "  " + line)
	for uid in b.conditions:
		for line in b.conditions[uid]:
			if not a.conditions.get(uid, []).has(line):
				lines.append("+ " + _name(uid) + "  " + line)
	_build_changes(lines, target)
	var pair := removed.size() == 1 and added.size() == 1
	var all: Dictionary = a.values.duplicate()
	all.merge(b.values)
	for uid in all:
		if pair and uid == added[0]:
			continue
		var replacement: int = added[0] if pair and uid == removed[0] else uid
		var heading := _name(uid) if replacement == uid else _name(uid) + " → " + _name(replacement)
		_stats(lines, heading, a.values.get(uid, {}), b.values.get(replacement, {}), _expanded or uid != replacement)
	lines.append("\n" + UiText.t("trial.note"))
	if _expanded:
		for inst: ItemInstance in target.items():
			var source: String = "demo_copy" if demo else _run.item_sources.get(str(inst.uid), {}).get("source", "found")
			lines.append("\n%s · %s %s" % [_name(inst.uid), UiText.t("trial.source"), UiText.t("trial." + source)])
			for line in b.conditions.get(inst.uid, []):
				if a.conditions.get(inst.uid, []).has(line):
					lines.append(line)
			var enchant := Forge.enchant_of(inst)
			if not enchant.is_empty():
				lines.append(Forge.sentence(enchant))
			if inst.def.growth != null:
				lines.append(ItemTooltip.growth_lines(inst, target)[0])
	return "\n".join(lines)


func _bp(zh: String, en: String) -> String:
	return en if UiText.lang == "en" else zh


func _remember() -> void:
	if _uid != 0:
		return
	if trial.remember_layout():
		if _gap_list != null:
			_run.remove_meta(&"bp_gap_71")
			_refresh_gap()
		_hint.text = _bp("已记住布局，读档或结束出征后清除。", "Layout saved until reload or expedition end.")
	else:
		_hint.text = _bp("不能记录空布局。", "Cannot remember an empty layout.")


func _recall(allow_same: bool) -> void:
	if _uid != 0:
		return
	if not _run.has_meta(&"trial_blueprint"):
		_hint.text = _bp("请先记住布局。", "Remember a layout first.")
	elif trial.recall_layout(allow_same):
		_refresh()
		_hint.text = _bp("布局已试摆，确认后生效。", "Preview ready. Apply to commit.")
	else:
		_hint.text = _bp("缺件或无法放置，布局未改。", "Missing items or invalid placement. No changes.")


var _gap_list: OptionButton
var _gap_mode: CheckButton
var _gap_note: Label
var _ghost: Control
var _rows: Array[Dictionary] = []


func _setup_gap(bg: Control, scroll: ScrollContainer) -> void:
	scroll.position.y += 142
	scroll.size.y -= 142
	_gap_mode = CheckButton.new()
	_gap_mode.text = _bp("缺位追踪 · 同款", "Track gaps · same type")
	_gap_mode.position = Vector2(682, 70)
	bg.add_child(_gap_mode)
	_gap_mode.toggled.connect(func(_on): _track_gap(_gap_list.selected))
	_gap_list = OptionButton.new()
	_gap_list.position = Vector2(682, 112)
	_gap_list.size = Vector2(465, 36)
	_gap_list.fit_to_longest_item = false
	bg.add_child(_gap_list)
	_gap_list.item_selected.connect(_track_gap)
	_gap_note = _label(bg, Vector2(682, 153), Vector2(465, 58), 17)
	_ghost = Control.new()
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(_ghost)
	_ghost.draw.connect(_draw_gap)


func _track_gap(index: int) -> void:
	if index >= 0 and index < _rows.size():
		_run.set_meta(&"bp_gap_71", {"uid": _rows[index].uid, "same": _gap_mode.button_pressed})
	_refresh_gap()


func _refresh_gap() -> void:
	if _gap_list == null:
		return
	var marker: Dictionary = _run.get_meta(&"bp_gap_71", {})
	_gap_mode.set_pressed_no_signal(marker.get("same", false))
	var stock := {}
	for inst in trial.board.items():
		stock[inst.uid] = inst
	for uid in trial.bench():
		stock[uid] = trial.item(uid)
	_rows = preload("res://core/run/blueprint_gap.gd").inspect_slots(
		_run.get_meta(&"trial_blueprint", []), stock, trial.board, _gap_mode.button_pressed)
	_gap_list.clear()
	_ghost.queue_redraw()
	_gap_mode.disabled = _rows.is_empty()
	_gap_note.text = _bp("请先记住布局。", "Remember a layout first.")
	var selected := -1
	var missing := {}
	for i in _rows.size():
		var row := _rows[i]
		var def := _run.items.get_def(row.kind)
		var status := _bp("已就位", "In place")
		if row.status == "missing":
			status = _bp("缺件", "Missing")
			missing[row.kind] = missing.get(row.kind, 0) + 1
		elif row.status == "ready":
			status = _bp("可补", "Ready") if trial.board.can_place_def(def, row.at, row.rot, row.actual) else _bp("位置冲突", "Blocked")
		if row.uid == marker.get("uid", 0) or (selected < 0 and row.status != "placed"):
			selected = i
		_gap_list.add_item("%s · %s (%d,%d) %d°" % [status, Names.of(def), row.at.x+1, row.at.y+1, row.rot*90])
	if not _rows.is_empty():
		_gap_list.select(maxi(0, selected))
		var amount: int = missing.get(_rows[_gap_list.selected].kind, 0)
		_gap_note.text = _bp("此款缺 %d 件 · 将实物摆到虚影处，再确认。", "Missing %d of this type · Place on outline, then apply.") % amount


func _draw_gap() -> void:
	if _gap_list.selected < 0:
		return
	var row := _rows[_gap_list.selected]
	if row.status == "placed":
		return
	for cell in _run.items.get_def(row.kind).cells_rotated(row.rot):
		var rect := Rect2(grid.cell_origin_px(row.at + cell), Vector2.ONE * grid.cell_px).grow(-3)
		_ghost.draw_rect(rect, Color("72ebf344"))
		_ghost.draw_rect(rect, Color("8efcff"), false, 3)
