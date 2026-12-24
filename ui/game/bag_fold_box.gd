## 改包（TECH-FOLD-01 折角、TECH-TUNE-01 配重扣与衬板、STRAP-01 穿带）：开局整理背包时盖在页面上的一块。一只包四种里选一种，研究过几种上面就有几页。
##
## - 折角：点一个角、再点一格外侧
## - 配重：看现在哪两件在配重、减几；Ⅲ 级能选留着不减重
## - 衬板：点包里一件带方向的，再点「转箭头」
## - 穿带：点一件跨在两只包上的，算进这只包。有加成的包只有这一页
##
## 样子是棋盘的副本（[method GridInventory.layout_copy]），真棋盘到 [method confirm] 才动；成不成、为什么都问 [BagFold]、[BagTune]、[BagStrap]
class_name BagFoldBox
extends Control

signal closed

const CELL_MAX := 60.0
const RING := Color("e0b040")
const FREE := Color(0.36, 0.72, 0.36, 0.55)
const TAKEN := Color(0.72, 0.3, 0.26, 0.5)
const MOVED := Color("7fb4e8")
const ARROW := Color("f2c94c")

var board: GridInventory
var bag: ItemInstance
## 折角几级
var level := 0
## 三种各研究到几级
var levels: Dictionary = {}
## 现在看着哪一页（[constant BagTune.KINDS]）
var mode := BagTune.FOLD
## 配重页：Ⅲ 级「留着」选没选
var spare := false
## 衬板页、穿带页：点着哪一件；衬板转几下（0 = 没转）
var lined := -1
var turn := 0
## 现在看着的折法（同 [method BagFold.moves_of]）
var moves: Array = []
## 点起来的角；(-1, -1) = 没点
var picked := NONE
## 折成之后叫（存档、刷新）
var done := Callable()
var view: InventoryView
var note: Label
var ok_key: Button
var reset_key: Button
## 「转箭头」/「留着」那颗
var extra_key: Button
var tab_keys: Dictionary = {}
var _host: CenterContainer
var _marks: Control
var _tabs: HBoxContainer
var _font: Font

const NONE := Vector2i(-1, -1)


static func open(host: Control, p_board: GridInventory, uid: int, p_levels: Dictionary, font: Font, on_done: Callable = Callable()) -> BagFoldBox:
	var it := p_board.get_item(uid) if p_board != null else null
	var kinds := pages(it, p_levels)
	if host == null or kinds.is_empty():
		return null
	var b := BagFoldBox.new()
	b.name = "BagFoldBox"
	b.board = p_board
	b.bag = it
	b.levels = p_levels
	b.level = int(p_levels.get(BagTune.FOLD, 0))
	b.mode = BagTune.kind_of(it) if kinds.has(BagTune.kind_of(it)) else String(kinds[0])
	b._load()
	b.done = on_done
	b._font = font
	host.add_child(b)
	return b


## 这种包有没有哪一页能开（研究过、包也对）
static func offers(def: ItemDef, p_levels: Dictionary) -> bool:
	return BagTune.KINDS.any(func(k: String) -> bool:
		return int(p_levels.get(k, 0)) > 0 and (BagStrap.bag_def_ok(def) if k == BagTune.STRAP else BagFold.plain_def(def)))


## 这一只现在能开哪几页
static func pages(it: ItemInstance, p_levels: Dictionary) -> Array[String]:
	var plain := it != null and BagFold.bag_why(it) == ""
	return BagTune.KINDS.filter(func(k: String) -> bool:
		return int(p_levels.get(k, 0)) > 0 and (BagStrap.bag_ok(it) if k == BagTune.STRAP else plain))


## 穿带那一句：哪件算在哪只包里；[param it] 空 = 松着
static func strap_text(b: GridInventory, it: ItemInstance) -> String:
	if it == null:
		return UiText.t("strap.loose")
	return UiText.t("strap.on") % [Names.of_item(it), Names.of_item(b.get_item(b.bag_of(it.uid)))]


## 原因写成一句（[param r] = [method BagFold.check] 的结果）
static func why_text(r: Dictionary) -> String:
	if bool(r["ok"]):
		return ""
	var page := String(r.get("page", "fold"))     # 穿带的原因和折角的有重名，自己带着哪一页
	if [BagTune.X_LINE, BagTune.X_TURN, BagTune.X_LIMIT].has(r["why"]):
		page = "tune"
	var t := UiText.t("%s.why_%s" % [page, r["why"]])
	var it := r.get("item") as ItemInstance
	return t % (Names.of(it.def) if it != null else UiText.t("fold.something")) if "%s" in t else t


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 120     # 盖住这一页的引导气泡
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mid)
	var paper := UiTheme.panel(PanelContainer.new(), 24, UiTheme.PANEL_PARCHMENT)
	UiTheme.set_tone(paper, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	mid.add_child(paper)
	var col := UiTheme.vbox(12)
	paper.add_child(col)
	var title := UiTheme.make_label(UiText.t("tune.title") % Names.of(bag.def), 24, UiTheme.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var kinds := pages(bag, levels)
	if kinds.size() > 1:
		_tabs = UiTheme.hbox(10)
		_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(_tabs)
		for k: String in kinds:
			tab_keys[k] = null
	_host = CenterContainer.new()
	col.add_child(_host)
	note = UiTheme.make_wrapped("", 16, UiTheme.INK, 420.0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.custom_minimum_size.y = 48.0
	col.add_child(note)
	var keys := UiTheme.hbox(12)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	extra_key = UiTheme.make_stone_button("", extra, false, Vector2.ZERO, 18)
	keys.add_child(extra_key)
	reset_key = UiTheme.make_stone_button(UiText.t("fold.reset"), reset, false, Vector2.ZERO, 18)
	keys.add_child(reset_key)
	keys.add_child(UiTheme.make_stone_button(UiText.t("fold.cancel"), close, false, Vector2.ZERO, 18))
	ok_key = UiTheme.make_stone_button(UiText.t("fold.confirm"), confirm, true, Vector2.ZERO, 18)
	keys.add_child(ok_key)
	_show()


## 翻到一页，从这只包现在的样子看起
func _load() -> void:
	picked = NONE
	moves = BagFold.moves_of(bag) if mode == BagTune.FOLD else []
	spare = BagTune.wants_spare(bag)
	var it := BagTune.lined_item(board, bag)
	lined = it.uid if it != null else -1
	turn = BagTune.turn_of(it)
	if mode == BagTune.STRAP:
		var able := BagStrap.candidates(board, bag, int(levels[mode]))
		it = BagStrap.item_of(board, bag)
		if it == null and able.size() == 1:
			it = able[0]     # 只有一件能系：替玩家先点上
		lined = it.uid if it != null else -1


#region 动作
func turn_to(kind: String) -> void:
	if not pages(bag, levels).has(kind):
		return
	mode = kind
	_load()
	_show()


## 「转箭头」：在能转的几种里轮着换；「留着」：选上 / 取消
func extra() -> void:
	if mode == BagTune.BALLAST:
		spare = not spare
	elif mode == BagTune.LINING and lined >= 0:
		var all := BagTune.turns_for(board.get_item(lined).def, int(levels[mode]))
		turn = all[(all.find(turn) + 1) % all.size()] if not all.is_empty() else 0
	_show()


## 点棋盘上的一格：没挪的角 = 拿起来，挪出去的那格 = 放回去，拿着角时点外侧 = 挪过去
func press(cell: Vector2i) -> void:
	if mode == BagTune.LINING or mode == BagTune.STRAP:
		_pick_item(cell)
		return
	if mode != BagTune.FOLD:
		return
	var p := BagFold.bag_cell(bag, cell)
	for m in moves:
		if m[1] == p:
			_try(_without(m[0]))
			return
	if picked != NONE and p != picked:
		var next := _with(picked, p)
		if BagFold.shape_why(_size(), next, level) == "":
			_try(next)
			return
	if BagFold.corners(_size()).has(p) and not _gone(p):
		picked = NONE if picked == p else p
		_show()
		return
	if picked != NONE:
		_show(UiText.t("fold.why_spot"))


## 折回原样 / 卸下这一种（马上生效，不用再确认）
func reset() -> void:
	if mode == BagTune.FOLD:
		_try([])
		return
	if BagTune.kind_of(bag) == mode:
		_finish(BagTune.clear(board, bag))


func confirm() -> bool:
	return _finish(_apply_to(board, bag))


## 把现在选的装到 [param b] 上的这只包（真棋盘和样子走同一条）
func _apply_to(b: GridInventory, target: ItemInstance) -> Dictionary:
	match mode:
		BagTune.BALLAST:
			return BagTune.set_ballast(b, target, int(levels[mode]), spare)
		BagTune.LINING:
			return BagTune.set_lining(b, target, b.get_item(lined), turn, int(levels[mode]))
		BagTune.STRAP:
			return BagStrap.apply(b, target, b.get_item(lined), int(levels[mode]))
	if target.state.has(BagTune.KEY) and not moves.is_empty():
		var r := BagFold.check(b, target, moves, level)
		if not r["ok"]:
			return r
		BagTune.clear(b, target)
	return BagFold.apply(b, target, moves, level)


func _pick_item(cell: Vector2i) -> void:
	var it := board.get_item(board.cell_uid(cell)) if board.in_bounds(cell) and board.cell_uid(cell) != GridInventory.EMPTY_UID else null
	if it == null:
		return
	lined = it.uid
	turn = 0
	if mode == BagTune.STRAP:
		var why := BagStrap.why_not(board, bag, it, int(levels[mode]))
		if why != "":
			lined = -1
			_show(why_text({"ok": false, "why": why, "item": it, "page": "strap"}))
			return
		_show()
		return
	var all := BagTune.turns_for(it.def, int(levels[mode]))
	if board.bag_of(it.uid) != bag.uid or all.is_empty():
		lined = -1
		_show(why_text({"ok": false, "why": BagTune.X_LINE, "item": it}))
		return
	turn = all[0]
	_show()


func _finish(r: Dictionary) -> bool:
	if not r["ok"]:
		_show(why_text(r))
		return false
	if done.is_valid():
		done.call()
	close()
	return true


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
#endregion


## 现在能点的外侧格 → 挪过去会怎样（[method BagFold.check]）；没拿着角 = 空
func spots() -> Dictionary:
	var out := {}
	if picked == NONE:
		return out
	for p in BagFold.targets(_size(), picked, level, _others()):
		out[BagFold.board_cell(bag, p)] = BagFold.check(board, bag, _with(picked, p), level)
	return out


func _size() -> Vector2i:
	return BagFold.size_of(bag)


func _gone(corner: Vector2i) -> bool:
	return moves.any(func(m: Array) -> bool: return m[0] == corner)


func _without(corner: Vector2i) -> Array:
	return moves.filter(func(m: Array) -> bool: return m[0] != corner)


## 再挪一个角时留着的那些；到了这一级的上限就换掉原来那个
func _others() -> Array:
	return moves if moves.size() < BagFold.MAX_MOVES[level] else moves.slice(1)


func _with(corner: Vector2i, to: Vector2i) -> Array:
	return _others() + [[corner, to]]


func _try(next: Array) -> void:
	var r := BagFold.check(board, bag, next, level)
	if r["ok"]:
		moves = next
		picked = NONE
	_show(why_text(r))


func _show(why: String = "") -> void:
	var draft := board.layout_copy()
	if mode == BagTune.FOLD or mode == BagTune.BALLAST or turn > 0 or (mode == BagTune.STRAP and lined >= 0):
		var r := _apply_to(draft, draft.get_item(bag.uid))
		if not r["ok"] and why == "":
			why = why_text(r)
	UiTheme.clear_children(_host)
	view = InventoryView.make(draft, _font, true)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(view)
	BoardFrame.wrap(view)
	BoardFrame.brown(view)
	view.cell_px = minf(CELL_MAX, floorf(480.0 / maxf(1.0, draft.size.y)))
	_marks = Control.new()
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_STOP
	_marks.draw.connect(_draw_marks)
	_marks.gui_input.connect(_on_input)
	view.add_child(_marks)
	note.text = why if why != "" else _hint(draft)
	note.add_theme_color_override("font_color", UiTheme.INK_CRIMSON if why != "" else UiTheme.INK)
	if _tabs != null:
		UiTheme.clear_children(_tabs)
	for k: String in tab_keys:     # 现在这页的那颗用深色
		tab_keys[k] = UiTheme.make_stone_button(UiText.t("tune.tab_" + k), turn_to.bind(k), k == mode, Vector2.ZERO, 18)
		_tabs.add_child(tab_keys[k])
	reset_key.text = UiText.t("fold.reset" if mode == BagTune.FOLD else "tune.off")
	reset_key.disabled = moves.is_empty() if mode == BagTune.FOLD else BagTune.kind_of(bag) != mode
	extra_key.visible = (mode == BagTune.BALLAST and int(levels[mode]) >= BagTune.MAX_LEVEL) or mode == BagTune.LINING
	extra_key.text = UiText.t("tune.turn" if mode == BagTune.LINING else ("tune.spare_off" if spare else "tune.spare_on"))
	extra_key.disabled = mode == BagTune.LINING and (lined < 0 or BagTune.turns_for(board.get_item(lined).def, int(levels[mode])).size() < 2)
	ok_key.disabled = why != "" or _same()


## 选的和这只包现在的一样
func _same() -> bool:
	if mode == BagTune.FOLD:
		return moves == BagFold.moves_of(bag)
	if mode == BagTune.BALLAST:
		return BagTune.kind_of(bag) == mode and spare == BagTune.wants_spare(bag)
	if mode == BagTune.STRAP:
		return lined < 0 or (BagStrap.is_main(bag) and BagStrap.item_of(board, bag) == board.get_item(lined))
	var it := BagTune.lined_item(board, bag)
	return turn == 0 or (it != null and it.uid == lined and BagTune.turn_of(it) == turn)


func _hint(draft: GridInventory) -> String:
	if mode == BagTune.FOLD:
		return UiText.t("fold.pick_spot" if picked != NONE else "fold.pick_corner")
	if mode == BagTune.LINING:
		return UiText.t("tune.pick_item") if lined < 0 else UiText.t("tune.lined") % Names.of(board.get_item(lined).def)
	if mode == BagTune.STRAP:
		return UiText.t("strap.pick") if lined < 0 else strap_text(draft, draft.get_item(lined))
	return ballast_text(draft, draft.get_item(bag.uid))


## 配重扣现在怎样写成一句（悬浮窗同一句）
static func ballast_text(b: GridInventory, target: ItemInstance) -> String:
	var r := BagTune.ballast_of(b, target)
	if r.is_empty() or (r["pair"] as Array).is_empty():
		return UiText.t("tune.few")
	var names := [Names.of((r["pair"][0] as ItemInstance).def), r["weights"][0], Names.of((r["pair"][1] as ItemInstance).def), r["weights"][1]]
	if bool(r["spare"]):
		return UiText.t("tune.pair_spare") % names
	var t := UiText.t("tune.pair") % (names + [r["cut"]])
	return t + UiText.t("tune.tilt") if r["why"] == BagTune.X_TILT else t


func _on_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		press(view.cell_at_local(mb.position))
		_accept()
	elif mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and picked != NONE:
		picked = NONE
		_show()
		_accept()


func _accept() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _draw_marks() -> void:
	if mode == BagTune.BALLAST:
		for it: ItemInstance in BagTune.ballast_of(view.inventory as GridInventory, view.inventory.get_item(bag.uid)).get("pair", []):
			_ring_item(it)
		return
	if mode == BagTune.STRAP:
		for it in BagStrap.candidates(board, bag, int(levels[mode])):     # 能点的描细边，点着的描粗
			_ring_item(it, RING if it.uid != lined else MOVED)
		return
	if mode == BagTune.LINING:
		if lined >= 0:
			_ring_item(board.get_item(lined))
			_draw_arrows((view.inventory as GridInventory).get_item(lined))
		return
	var around := spots()
	for c in around:
		_marks.draw_rect(_cell(c).grow(-3.0), FREE if around[c]["ok"] else TAKEN)
	for p in BagFold.corners(_size()):
		if not _gone(p):
			_marks.draw_rect(_cell(BagFold.board_cell(bag, p)).grow(-3.0), RING, false, 5.0 if p == picked else 2.0)
	for m in moves:
		_marks.draw_rect(_cell(BagFold.board_cell(bag, m[1])).grow(-3.0), MOVED, false, 3.0)


func _cell(c: Vector2i) -> Rect2:
	return Rect2(view.cell_origin_px(c), Vector2.ONE * view.cell_px)


func _ring_item(it: ItemInstance, color: Color = MOVED) -> void:
	for c in it.cells():
		_marks.draw_rect(_cell(it.origin + c).grow(-3.0), color, false, 3.0)


## 这件的箭头朝哪几格：每格画一个背着它的三角
func _draw_arrows(it: ItemInstance) -> void:
	var mine := it.cells()
	for m: Array in InventoryView.marker_offsets(it.def, it.rotation):
		var at: Vector2i = m[0]
		if not view.inventory.in_bounds(it.origin + at):
			continue
		for d in BagTune.DIRS:
			if not mine.has(at - d):
				continue
			var mid := _cell(it.origin + at).get_center()
			var out := Vector2(d) * view.cell_px * 0.24
			var side := out.orthogonal() * 0.9
			_marks.draw_colored_polygon([mid + out, mid - out * 0.5 + side, mid - out * 0.5 - side], ARROW)
			_marks.draw_polyline([mid + out, mid - out * 0.5 + side, mid - out * 0.5 - side, mid + out], Color(0.12, 0.08, 0.05), 2.0, true)
			break
