## FAIR-01：后勤「大集」页（规则在 [CampFair]，只有大集开着才列）。左边六个摊子，右边是正看着的那个。
## 每做一件事都经 [method GameFlow.fair_step] 当场存盘
extends HBoxContainer

signal said(text: String, warn: bool)
signal gifted(defs: Array)

const Ground := preload("res://ui/widgets/ring_ground.gd")
const STALL_KEY := Vector2(276, 56)
const TALK_W := 640.0
const TILE := Vector2(112, 116)
const TILES_W := 760.0
const TILES_H := 420.0
const GROUND_CELL := 72.0
const LIFT_CELL := 58.0
const PILE := Vector2i(8, 8)
const PILE_CELL := 40.0

var flow: GameFlow = null
var font: Font = null
var stall := ""
## 正挑着的（[method _tiles] 的键）
var picks: Array = []
var drag: DragLayer = null
var board: GridInventory = null
var pile: GridInventory = null
var ground: Control = null
var _views: Array[InventoryView] = []
var _list: VBoxContainer
## 什么时候散、下一回什么时候来
var _when: VBoxContainer
var _card: StonePanel
var _body: VBoxContainer


func setup(p_flow: GameFlow, p_font: Font) -> void:
	flow = p_flow
	font = p_font
	name = "FairPanel"
	UiTheme.spacing(self, 20)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := StoneKit.slate(16)
	left.name = "Stalls"
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(left)
	_list = UiTheme.vbox(10)
	var col := UiTheme.vbox(12)
	left.add_child(col)
	col.add_child(_list)
	_when = UiTheme.vbox(2)
	_when.name = "When"
	col.add_child(_when)
	_card = StoneKit.slate(20)
	_card.name = "Stall"
	_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(_card)
	drag = DragLayer.new()     # 抬重的自己一层：样品碰不到营地里真的东西
	drag.label_font = font
	drag.top_level = true
	drag.drop_filter = func(_inst: ItemInstance, target: ItemContainer) -> bool: return target == board or target == pile
	drag.drag_finished.connect(func(_uid: int, _dropped: bool) -> void: _lifted.call_deferred())
	add_child(drag)
	drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resync()


func resync() -> void:
	if flow == null or flow.meta == null or drag.is_dragging():
		return
	var here := CampFair.stalls(flow.meta)
	if not here.has(stall):
		stall = here[0] if not here.is_empty() else ""
	picks = []
	_fill()


func show_stall(id: String) -> void:
	if drag.is_dragging():
		return
	stall = id
	picks = []
	_fill()


func _fill() -> void:
	UiTheme.clear_children(_list)
	for id: String in CampFair.stalls(flow.meta):
		var row := UiTheme.vbox(2)
		row.name = id
		_list.add_child(row)
		var b := UiTheme.make_stone_button(UiText.t("fair.name_" + id), show_stall.bind(id), false, STALL_KEY, 20)
		b.name = "Key"
		b.toggle_mode = true
		b.set_pressed_no_signal(id == stall)
		row.add_child(b)
		var mark := UiTheme.make_label(UiText.t("fair.done") if CampFair.done(flow.meta, id) else "", 15, StoneKit.DIM)
		mark.name = "Done"
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(mark)
	UiTheme.clear_children(_when)
	if not CampFair.stalls(flow.meta).is_empty():
		for text: String in [UiText.t("fair.leaves"), UiText.t("fair.again") % CampFair.runs_left(flow.meta)]:
			var l := UiTheme.make_label(text, 15, StoneKit.DIM)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_when.add_child(l)
	for v in [board, pile]:
		if v != null and v.changed.is_connected(_lifted_soon):
			v.changed.disconnect(_lifted_soon)
	for v in _views:
		drag.unregister_view(v)
	_views.clear()
	board = null
	pile = null
	ground = null
	UiTheme.clear_children(_card)
	_body = UiTheme.vbox(14)
	_card.add_child(_body)
	if stall == "":
		_body.add_child(_talk(UiText.t("fair.gone"), StoneKit.DIM))
		return
	_body.add_child(StoneKit.head(UiText.t("fair.name_" + stall)))
	call("_show_" + stall)


#region 一步
## 做一件事：成了重画这一页，多出来的东西报出去；没成说一句
func act(step: Callable, got: Callable = Callable()) -> bool:
	var why := flow.fair_step(step)
	if why != "":
		said.emit(why, true)
		return false
	picks = []
	_fill()
	if got.is_valid():
		var defs: Array = got.call()
		if not defs.is_empty():
			gifted.emit(defs)
	return true


func _res() -> Dictionary:
	return CampFair.result(flow.meta, stall)


func _done() -> bool:
	return CampFair.done(flow.meta, stall)


func _def(id: Variant) -> ItemDef:
	return flow.items.get_def(StringName(String(id)))


func _talk(text: String, color: Color = StoneKit.TEXT, size_px: int = 19) -> Label:
	return UiTheme.make_wrapped(text, size_px, color, TALK_W)


func _key(text: String, step: Callable, key_name: String = "Go") -> Button:
	var b := UiTheme.make_stone_button(text, step, true, Vector2(170, 48), 19)
	b.name = key_name
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


## 图和名字；还没画图的只有名字
func _face(def: ItemDef, note: String = "", ink: Color = StoneKit.TEXT) -> VBoxContainer:
	var col := UiTheme.vbox(2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var art := ItemPainter.art_of(def, 56.0)
	if art != null:
		var pic := UiTheme.picture(art, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		pic.custom_minimum_size = Vector2(56, 52)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(pic)
	for text: String in [Names.of(def), note]:
		if text != "":
			var l := UiTheme.make_label(text, 14, ink if text != note else StoneKit.GOLD)
			l.name = "Name" if text != note else "Note"
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.custom_minimum_size.x = TILE.x - 12.0
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(l)
	return col


## 一格一件、点着挑：[param rows] = [{key, def}…]，挑满 [param want] 件再点新的就顶掉最早那件；[param numbered] = 标上先后
func _tiles(rows: Array, want: int, numbered: bool = false) -> void:
	if rows.is_empty():
		_body.add_child(_talk(UiText.t("fair.none"), StoneKit.DIM))
		return
	var box := UiTheme.vscroll()
	box.name = "Tiles"
	var flowing := UiTheme.hflow(8)
	flowing.name = "Flow"
	flowing.custom_minimum_size.x = TILES_W
	box.add_child(flowing)
	var lines := ceili(rows.size() / floorf(TILES_W / (TILE.x + 8.0)))
	box.custom_minimum_size = Vector2(TILES_W + 16.0, minf(TILES_H, lines * (TILE.y + 8.0)))
	for i in rows.size():
		var row: Dictionary = rows[i]
		var b := UiTheme.make_stone_button("", _pick.bind(row["key"], want), false, TILE)
		b.name = "Tile_%d" % i
		b.toggle_mode = true
		b.set_pressed_no_signal(picks.has(row["key"]))
		b.tooltip_text = Names.of(row["def"])
		var face := _face(row["def"], str(picks.find(row["key"]) + 1) if numbered and picks.has(row["key"]) else "", StoneKit.TEXT if picks.has(row["key"]) else LedgerView.INK_LABEL)
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		b.add_child(face)
		flowing.add_child(b)
	_body.add_child(box)


func _pick(key: Variant, want: int) -> void:
	if picks.has(key):
		picks.erase(key)
	else:
		if picks.size() >= want:
			picks.remove_at(0)
		picks.append(key)
	var held := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var at := String(held.name) if held is Button and String(held.name).begins_with("Tile_") else ""
	var scroll := _body.get_node_or_null("Tiles") as ScrollContainer
	var down := scroll.scroll_vertical if scroll != null else 0
	_fill()
	scroll = _body.get_node_or_null("Tiles") as ScrollContainer
	if scroll != null:
		scroll.set_deferred("scroll_vertical", down)
		if at != "":
			(scroll.get_node("Flow/" + at) as Control).grab_focus()


## 挑齐了才点得动
func _ready_key(text: String, step: Callable, want: int) -> void:
	var b := _key(text, step)
	b.disabled = picks.size() != want
	_body.add_child(b)
#endregion


#region 磨刀的
func _show_grind() -> void:
	if _done():
		var r := _res()
		var def := _def(r["def"])
		_body.add_child(_face(def))
		_body.add_child(_talk(_roll_text(def, r["src"], r["old"]), StoneKit.DIM))
		_body.add_child(_talk(_roll_text(def, r["src"], r["new"]), StoneKit.GOLD, 22))
		return
	_body.add_child(_talk(UiText.t("fair.about_grind")))
	var rows: Array = []
	for inst: ItemInstance in flow.meta.warehouse.items():
		if range((ItemAffixes.of(inst).get("rolls", []) as Array).size()).any(func(s: int) -> bool: return CampFair.why_not_grind(flow.meta, inst.uid, s, flow.items) == ""):
			rows.append({"key": inst.uid, "def": inst.def})
	_tiles(rows, 1)
	var inst := flow.meta.warehouse.get_item(picks[0]) if not picks.is_empty() else null
	if inst == null:
		return
	var data := ItemAffixes.of(inst)
	for slot in (data["rolls"] as Array).size():
		var line := UiTheme.hbox(14)
		line.name = "Roll_%d" % slot
		var b := _key(UiText.t("fair.grind_go"), grind.bind(slot))
		b.disabled = CampFair.why_not_grind(flow.meta, inst.uid, slot, flow.items) != ""
		line.add_child(b)
		var l := UiTheme.make_label(_roll_text(inst.def, String(data.get("src", "")), data["rolls"][slot]), 19, StoneKit.TEXT)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(l)
		_body.add_child(line)


func grind(slot: int) -> void:
	var uid: int = picks[0]
	act(func() -> String: return CampFair.grind(flow.meta, uid, slot, flow.items))


func _roll_text(def: ItemDef, src: String, roll: Dictionary) -> String:
	return AffixRefresh.line_text(def, src, String(roll.get("id", "")), int(roll.get("value", 0)))
#endregion


#region 称重的、换种子的、收旧书的
func _show_weigh() -> void:
	if _done():
		var r := _res()
		_body.add_child(_talk(UiText.t("fair.weigh_yes") % CampFair.WEIGH_PAY if r["ok"] else UiText.t("fair.weigh_no"), StoneKit.GOLD if r["ok"] else StoneKit.TEXT))
		var line := UiTheme.hbox(12)
		line.name = "Top"
		for row: Array in r["top"]:
			line.add_child(_face(_def(row[0]), str(int(row[1]))))
		_body.add_child(line)
		return
	_body.add_child(_talk(UiText.t("fair.about_weigh") % CampFair.WEIGH_PAY))
	var kinds := CampFair.weigh_kinds(flow.meta)
	if kinds.size() < 3:
		_body.add_child(_talk(UiText.t("fair.weigh_few"), StoneKit.DIM))
		return
	_tiles(kinds.map(func(d: ItemDef) -> Dictionary: return {"key": String(d.id), "def": d}), 3, true)
	_ready_key(UiText.t("fair.weigh_go"), func() -> void:
		var three := picks.duplicate()
		act(func() -> String: return CampFair.weigh(flow.meta, three)), 3)


func _show_seeds() -> void:
	if _done():
		_body.add_child(_face(_def(_res()["def"])))
		return
	_body.add_child(_talk(UiText.t("fair.about_seeds") % CampFair.SEEDS_IN))
	if CampFair.unsown(flow.meta).is_empty():
		_body.add_child(_talk(UiText.t("fair.seeds_all"), StoneKit.DIM))
		return
	_tiles(CampFair.seed_stock(flow.meta).map(func(i: ItemInstance) -> Dictionary: return {"key": i.uid, "def": i.def}), CampFair.SEEDS_IN)
	_ready_key(UiText.t("fair.swap_go"), func() -> void:
		var three := picks.duplicate()
		act(func() -> String: return CampFair.swap_seeds(flow.meta, three, flow.items), func() -> Array: return [_def(_res()["def"])]), CampFair.SEEDS_IN)


func _show_books() -> void:
	if _done():
		var r := _res()
		var line := UiTheme.hbox(12)
		for id in r["inputs"]:
			line.add_child(_face(_def(id)))
		_body.add_child(line)
		_body.add_child(_talk(UiText.t("fair.books_got") % [Names.of(_def(r["inputs"][0])), Names.of(_def(r["inputs"][1])), Names.of(_def(r["output"]))], StoneKit.GOLD))
		return
	_body.add_child(_talk(UiText.t("fair.about_books") % CampFair.BOOKS_IN))
	if CampFair.unknown_recipes(flow.meta, flow.items).is_empty():
		_body.add_child(_talk(UiText.t("fair.books_all"), StoneKit.DIM))
		return
	_tiles(CampFair.paper_stock(flow.meta).map(func(p: Dictionary) -> Dictionary: return {"key": p, "def": _def(p["def"])}), CampFair.BOOKS_IN)
	_ready_key(UiText.t("fair.swap_go"), func() -> void:
		var two := picks.duplicate()
		act(func() -> String: return CampFair.swap_books(flow.meta, two, flow.items)), CampFair.BOOKS_IN)
#endregion


#region 画像的
func _show_portrait() -> void:
	if _done():
		_body.add_child(_talk(UiText.t("fair.portrait_got") % _who(_res()["who"]), StoneKit.GOLD))
		return
	_body.add_child(_talk(UiText.t("fair.about_portrait")))
	var line := UiTheme.hflow(10)
	line.name = "Sitters"
	line.custom_minimum_size.x = TALK_W
	_body.add_child(line)
	for who: String in CampFair.sitters(flow.meta):
		if flow.character_of(StringName(who)) != null:
			line.add_child(_key(_who(who), func() -> void: act(func() -> String: return CampFair.paint(flow.meta, who)), "Sit_" + who))
	if line.get_child_count() == 0:
		line.add_child(_talk(UiText.t("fair.portrait_none"), StoneKit.DIM))


func _who(id: String) -> String:
	var c := flow.character_of(StringName(id))
	return Names.of(c) if c != null else id
#endregion


#region 套圈的
func _show_rings() -> void:
	var left := CampFair.RINGS - CampFair.rings_laid(flow.meta).size()
	_body.add_child(_talk(UiText.t("fair.about_rings") % [CampFair.RING_COST, CampFair.RINGS]))
	ground = Ground.make(flow.meta, flow.items, font, GROUND_CELL)
	ground.live = CampFair.rings_paid(flow.meta) and not _done()
	ground.laid.connect(func(at: Vector2i) -> void: lay.call_deferred(at))
	_body.add_child(ground.frame)
	if _done():
		_body.add_child(_talk(UiText.t("fair.rings_got") % (_res()["got"] as Array).size(), StoneKit.GOLD))
	elif ground.live:
		_body.add_child(_talk(UiText.t("fair.rings_left") % left, StoneKit.GOLD))
	else:
		_body.add_child(_key(UiText.t("fair.rings_buy"), func() -> void: act(func() -> String: return CampFair.buy_rings(flow.meta))))


func lay(at: Vector2i) -> void:
	var before := CampFair.ringed(CampFair.lumps(flow.meta, flow.items), CampFair.rings_laid(flow.meta))
	act(func() -> String: return CampFair.lay_ring(flow.meta, at, flow.items), func() -> Array:
		return CampFair.ringed(CampFair.lumps(flow.meta, flow.items), CampFair.rings_laid(flow.meta)).filter(
			func(id: String) -> bool: return not before.has(id)).map(func(id: String) -> ItemDef: return _def(id)))
#endregion


#region 抬重的
func _show_lift() -> void:
	_body.add_child(_talk(UiText.t("fair.about_lift") % [CampFair.LIFT_WEIGHT, CampFair.LIFT_MOVES]))
	var st := CampFair.lift_state(flow.meta)
	if CampFair.lift_moves(flow.meta) == 0:
		var packs := UiTheme.hbox(10)
		packs.name = "Packs"
		_body.add_child(packs)
		for i in CampFair.PACKS.size():
			var b := UiTheme.make_stone_button(UiText.t("fair.lift_pack") % [CampFair.PACKS[i].x, CampFair.PACKS[i].y],
				func() -> void: act(func() -> String: return CampFair.lift_choose(flow.meta, i)), false, Vector2(110, 44), 19)
			b.name = "Pack_%d" % i
			b.toggle_mode = true
			b.set_pressed_no_signal(int(st.get("pack", -1)) == i)
			packs.add_child(b)
	var row := UiTheme.hbox(20)
	_body.add_child(row)
	pile = GridInventory.new(PILE, 2, false)
	if not st.is_empty():
		board = CampFair.lift_board(flow.meta, flow.items)
		_board_view(row, board, LIFT_CELL, "Pack")
	for inst in CampFair.lift_samples(flow.meta, flow.items):
		if board == null or not board.has_item(inst.uid):
			pile.try_add(inst, true)
	_board_view(row, pile, PILE_CELL, "Pile")
	BoardCursor.on_grids(_views, drag)     # 每挪一下都算步数，没有【撤回】
	if st.is_empty():
		return
	var now := _talk(UiText.t("fair.lift_now") % [CampFair.lift_weight(board), CampFair.LIFT_WEIGHT, CampFair.lift_gaps(board), CampFair.LIFT_MOVES - CampFair.lift_moves(flow.meta)])
	now.name = "Now"
	_body.add_child(now)
	if _done():
		_body.add_child(_talk(UiText.t("fair.lift_yes" if _res()["ok"] else "fair.lift_no"), StoneKit.GOLD if _res()["ok"] else StoneKit.DIM, 22))
		if _res()["ok"]:
			_body.add_child(_face(_def(_res()["def"])))


func _board_view(row: Control, grid: GridInventory, cell: float, v_name: String) -> void:
	var v := InventoryView.make(grid, font)
	v.name = v_name
	v.cell_px = cell
	row.add_child(v)
	BoardFrame.wrap(v, "", true)
	if CampFair.done(flow.meta, "lift") or board == null:
		v.select_mode = true
		return
	drag.register_view(v)
	_views.append(v)
	v.item_double_clicked.connect(quick_move)
	grid.changed.connect(_lifted_soon)


func _lifted_soon() -> void:
	if not drag.is_dragging():
		_lifted.call_deferred()


## 包里的摆法变了：算一下挪动，当场存
func _lifted() -> void:
	if board == null or drag.is_dragging() or stall != "lift" or _done():
		return
	var rows := CampFair.lift_rows(board)
	if rows == CampFair.lift_state(flow.meta)["rows"]:
		return
	act(func() -> String: return CampFair.lift_move(flow.meta, rows, flow.items), func() -> Array: return [_def(_res()["def"])] if bool(_res().get("ok", false)) else [])
	if CampFair.lift_state(flow.meta)["rows"] != rows:     # 没存上：照记录摆回去
		_fill()


## 双击：堆里的上包，包里的回堆
func quick_move(view: ContainerView, uid: int) -> bool:
	var from := view.container()
	var inst := from.get_item(uid)
	if inst == null or board == null:     # 包还没选
		return false
	var ok := InventoryService.transfer_auto(from, uid, pile if from == board else board)
	if not ok and from == pile:
		said.emit(UiText.t("setup.no_room_bag") % Names.of(inst.def), true)
	return ok
#endregion


#region 说书的、卖糖的、空摊子
func _show_tale() -> void:
	if _done():
		_body.add_child(_talk(CampFair.tale_text(flow.meta), StoneKit.TEXT, 21))
	else:
		_body.add_child(_key(UiText.t("fair.tale_go"), func() -> void: act(func() -> String: return CampFair.hear(flow.meta))))


func _show_sugar() -> void:
	_body.add_child(_talk(UiText.t("fair.about_sugar") % [CampFair.SUGAR_COST, CampFair.SUGAR_FIGHTS, CampFair.SUGAR_STAMINA]))
	if _done():
		_body.add_child(_talk(UiText.t("fair.sugar_got"), StoneKit.GOLD))
	else:
		_body.add_child(_key(UiText.t("fair.sugar_go"), func() -> void: act(func() -> String: return CampFair.buy_sugar(flow.meta))))


func _show_coin() -> void:
	if _done():
		_body.add_child(_talk(UiText.t("fair.coin_took" if _res()["take"] else "fair.coin_left")))
		return
	_body.add_child(_talk(UiText.t("fair.about_coin")))
	var line := UiTheme.hbox(12)
	_body.add_child(line)
	for row in [["fair.coin_take", true, "Take"], ["fair.coin_add", false, "Add"]]:
		line.add_child(_key(UiText.t(row[0]), func() -> void: act(func() -> String: return CampFair.touch_coin(flow.meta, row[1])), row[2]))
#endregion
