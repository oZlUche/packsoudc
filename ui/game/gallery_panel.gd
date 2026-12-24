## GALLERY-01：后勤「陈列室」页。左边是地台（[code]gallery_floor.gd[/code]）和底座柜，右边是铭牌和出征墙。
## 只摆、只看：没有属性，不碰出征
extends HBoxContainer

signal changed()
signal said(text: String, warn: bool)

const Gallery := preload("res://core/meta/gallery.gd")
const Floor := preload("res://ui/game/gallery_floor.gd")
const Pick := preload("res://ui/game/statue_pick.gd")
const Sheet := preload("res://ui/game/gallery_sheet.gd")
const Picture := preload("res://ui/widgets/seven_carriers.gd")
const INK := Color("2e2219")
const CELL := 78.0
const SHELF_TILE := 74.0
const PLATE_W := 400.0
const HOOK := Vector2(136, 92)
## 出征墙多一种「信仰转折」要万神院多少声望
const TURN_REP := 150

var flow: GameFlow = null
var floor_view: Floor = null
var cabinet: PanelContainer = null
var selected := 0
var map_filter := ""
var kind_filter := ""
var turn_mode := false
var portrait_mode := false     # FAIR-01：墙上看画像
## RULE-RUN-01：墙上现在挂的是规矩那一面
var rule_mode := false
var _shelf: HFlowContainer
var _filters: HBoxContainer
var _plate: VBoxContainer
var _wall: VBoxContainer
var _plaque: PanelContainer


func setup(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "GalleryPanel"
	UiTheme.spacing(self, 20)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := UiTheme.vbox(10)
	add_child(left)
	floor_view = Floor.new()
	floor_view.setup(flow.meta.gallery, flow.items, CELL)
	left.add_child(BoardFrame.wrap(floor_view, "plain", true))
	var near: Array[BoardCursor] = []
	BoardCursor.on(floor_view, Floor.Hand.new(floor_view), near)
	floor_view.picked.connect(select)
	floor_view.moved.connect(func(id: int, at: Vector2i, rot: int) -> void: _done(flow.place_statue(id, at, rot), id))
	floor_view.shelved.connect(func(id: int) -> void: _done(flow.shelve_statue(id), id))
	floor_view.fight_opened.connect(open_fight)
	cabinet = _paper("Cabinet")
	cabinet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(cabinet)
	floor_view.cabinet = cabinet
	var col := UiTheme.vbox(6)
	cabinet.add_child(col)
	_filters = UiTheme.hbox(8)
	col.add_child(_filters)
	var scroll := UiTheme.vscroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_shelf = UiTheme.hflow(6)
	_shelf.name = "Shelf"
	_shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_shelf)
	var right := UiTheme.vbox(12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	var p := _paper("Plate")
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(p)
	var plate_scroll := UiTheme.vscroll()
	p.add_child(plate_scroll)
	_plate = UiTheme.vbox(4)
	_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate_scroll.add_child(_plate)
	var w := _paper("Wall")
	right.add_child(w)
	_wall = UiTheme.vbox(8)
	w.add_child(_wall)
	_plaque = _paper("Plaque")
	right.add_child(_plaque)
	refresh()


static func _paper(p_name: String) -> PanelContainer:
	var p := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 34, 12, 34, 12)
	UiTheme.set_tone(p, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	p.name = p_name
	return p


func refresh() -> void:
	if flow == null or flow.meta == null or _shelf == null:
		return
	floor_view.gallery = flow.meta.gallery
	if selected != 0 and flow.meta.gallery.statue(selected).is_empty():
		selected = 0
	floor_view.selected = selected
	floor_view.queue_redraw()
	_fill_shelf()
	_fill_plate()
	_fill_wall()
	_fill_plaque()


## TRACE-01：六张图的那处都修好了，多一块木牌：六个地名、修好的日子
func _fill_plaque() -> void:
	UiTheme.clear_children(_plaque)
	var rows := MendedPlaces.plaque(flow.meta)
	_plaque.visible = not rows.is_empty()
	if rows.is_empty():
		return
	var col := UiTheme.vbox(4)
	_plaque.add_child(col)
	col.add_child(_title(UiText.t("gallery.plaque")))
	for r: Array in rows:
		var line := UiTheme.hbox(8)
		var place := UiTheme.make_label(map_name(String(r[0])), 17, INK)
		place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(place)
		line.add_child(UiTheme.make_label(String(r[1]), 15, LedgerView.INK_DIM))
		col.add_child(line)


func select(id: int) -> void:
	selected = id
	floor_view.selected = id
	floor_view.queue_redraw()
	_fill_plate()


#region 底座柜
func shelved() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in flow.meta.gallery.statues:
		if not Gallery.placed(s) and (map_filter == "" or s["map"] == map_filter) and (kind_filter == "" or s["kind"] == kind_filter):
			out.append(s)
	return out


func _fill_shelf() -> void:
	UiTheme.clear_children(_filters)
	UiTheme.clear_children(_shelf)
	_filters.add_child(_title(UiText.t("gallery.cabinet")))
	var maps: Array[String] = []
	for s in flow.meta.gallery.statues:
		if not maps.has(s["map"]):
			maps.append(s["map"])
	if not maps.has(map_filter):
		map_filter = ""
	_filters.add_child(_drop("MapFilter", [""] + maps, map_filter, func(k: String) -> String: return UiText.t("gallery.all_maps") if k == "" else map_name(k), func(k: String) -> void: map_filter = k))
	_filters.add_child(_drop("KindFilter", ["", Gallery.ENEMY, Gallery.ITEM] + ([Gallery.TROPHY] if not flow.meta.trophies.is_empty() else []), kind_filter,
		func(k: String) -> String: return UiText.t({"": "gallery.all_kinds", Gallery.ENEMY: "gallery.enemies", Gallery.ITEM: "gallery.items", Gallery.TROPHY: "gallery.trophies"}[k]), func(k: String) -> void: kind_filter = k))
	for s in shelved():
		_shelf.add_child(_tile(s))
	if flow.meta.gallery.statues.is_empty():
		_shelf.add_child(UiTheme.make_wrapped(UiText.t("gallery.empty"), 18, INK, 460.0))


func _drop(p_name: String, keys: Array, now: String, text: Callable, on_pick: Callable) -> OptionButton:
	var ob := OptionButton.new()
	ob.name = p_name
	for k in keys:
		ob.add_item(text.call(k))
	ob.select(maxi(0, keys.find(now)))
	ob.focus_mode = Control.FOCUS_NONE
	UiTheme.dress_wood_option(ob)
	ob.item_selected.connect(func(i: int) -> void:
		on_pick.call(keys[i])
		_fill_shelf.call_deferred())
	return ob


func _tile(s: Dictionary) -> Control:
	var pic := Pick.StatuePic.new()
	pic.setup(s, flow.items)
	pic.name = "Statue_%d" % int(s["id"])
	pic.custom_minimum_size = Vector2(SHELF_TILE, SHELF_TILE)
	pic.mouse_filter = Control.MOUSE_FILTER_PASS
	pic.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	pic.tooltip_text = Floor.title(s)
	pic.gui_input.connect(_tile_input.bind(pic, s))
	return pic


## 柜里的一座：拖到地台上，或点一下自己找空位
func _tile_input(event: InputEvent, pic: Control, s: Dictionary) -> void:
	if event is InputEventMouse:
		var at: Vector2 = floor_view.get_global_transform().affine_inverse() * (pic.get_global_transform() * event.position)
		if event is InputEventMouseMotion:
			floor_view.drag_to(at)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				floor_view.grab(s, at, Vector2(Gallery.shape_of(s).size_rotated(int(s["rot"]))) * CELL * 0.5)
			elif not floor_view.drop():
				put(int(s["id"]))
			pic.accept_event()


func put(id: int) -> void:
	_done(flow.put_statue(id), id)
#endregion


#region 铭牌
static func _title(text: String) -> Label:
	var l := UiTheme.make_label(text, 24, INK)
	l.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	return l


func map_name(id: String) -> String:
	var ch := flow.chapter_of(StringName(id))
	return Names.of(ch) if ch != null else id


## 铭牌的字：[[项目, 数], …]。当时没记下的整行不出
func plate_rows(s: Dictionary) -> Array:
	var out: Array = []
	if s["kind"] == Gallery.ITEM:
		out.append(["gallery.quality", UiText.t("gallery.rarity_%d" % clampi(int(s.get("rarity", 0)), 0, 5))])
		var def := flow.items.get_def(StringName(String(s["ref"])))
		if def != null and s.has("affixes"):
			var inst := ItemInstance.create(def)
			inst.state[ItemAffixes.KEY] = s["affixes"]
			var lines: Array[Dictionary] = []
			BuildTip._affix_rows(inst, null, lines)
			for row in lines:
				out.append(["gallery.affix", row["text"]])
	if s["map"] != "":
		out.append(["gallery.map", map_name(s["map"])])
	var diff := _diff_name(String(s["diff"]))
	if diff != "":
		out.append(["gallery.diff", diff])
	var who := flow.character_of(StringName(String(s["char"])))
	if who != null:
		out.append(["gallery.char", Names.of(who)])
	if s["kind"] == Gallery.TROPHY:     # TROPHY-01
		out.append(["gallery.brought", UiText.t("gallery.brought_v") % Trophies.count(flow.meta, StringName(String(s["ref"])))])
	if s.has("dmg"):
		out.append(["gallery.dmg", str(int(s["dmg"]))])
	if s.has("sec"):
		out.append(["gallery.sec", UiText.t("gallery.sec_v") % float(s["sec"])])
	if s.has("last"):
		out.append(["gallery.last", Floor.title(s, "last_names")])
	if s.has("nth"):
		out.append(["gallery.nth", UiText.t("gallery.nth_v") % int(s["nth"])])
	return out


func _fill_plate() -> void:
	UiTheme.clear_children(_plate)
	var s: Dictionary = flow.meta.gallery.statue(selected)
	if s.is_empty():
		_plate.add_child(_title(UiText.t("gallery.title")))
		_plate.add_child(UiTheme.make_wrapped(UiText.t("gallery.hint"), 18, INK, PLATE_W))
		if Trophies.all_home(flow.meta):
			var picture := Picture.new()     # TROPHY-01：七件都带回过
			picture.name = "SevenCarriers"
			_plate.add_child(picture)
		return
	var head := UiTheme.make_wrapped(Floor.title(s), 24, UiPalette.rarity_color(int(s.get("rarity", 0)), UiTheme.TONE_LIGHT) if s["kind"] == Gallery.ITEM else INK, PLATE_W)
	head.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	head.name = "Head"
	_plate.add_child(head)
	for row in plate_rows(s):
		var line := UiTheme.hbox(12)
		var k := UiTheme.make_label(UiText.t(row[0]), 17, LedgerView.INK_DIM)
		k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(k)
		var v := UiTheme.make_wrapped(row[1], 17, INK, 200.0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(v)
		_plate.add_child(line)
	if s["ref"] == String(TrophyModule.SLAB):
		_plate.add_child(UiTheme.make_wrapped(UiText.pick(Trophies.SLAB_LINE), 17, LedgerView.INK_DIM, PLATE_W))
	var keys := UiTheme.hflow(8)
	_plate.add_child(keys)
	if has_fight(s):
		keys.add_child(_key("Fight", "gallery.watch", open_fight.bind(selected)))
	if Gallery.placed(s):
		keys.add_child(_key("Turn", "gallery.turn", turn))
		keys.add_child(_key("Shelve", "gallery.shelve", func() -> void: _done(flow.shelve_statue(selected), selected)))


func _key(p_name: String, text: String, on: Callable) -> Button:
	var b := UiTheme.make_stone_button(UiText.t(text), on, true, Vector2(100, 40), 17)
	KeyWalk.risky(b)
	b.name = p_name
	return b


func turn() -> void:
	if not floor_view.turn_placed(selected):
		said.emit(UiText.t("gallery.no_turn"), true)


func has_fight(s: Dictionary) -> bool:
	return s.has("replay") and RunReplays.count(flow.gallery_dir(s["replay"])) > 0


## 看打赢它的那一场；没存下回放的只翻到它的铭牌
func open_fight(id: int) -> void:
	select(id)
	var s: Dictionary = flow.meta.gallery.statue(id)
	if has_fight(s) and ReplayBookScreen.opener.is_valid():
		ReplayBookScreen.opener.call("", flow.gallery_dir(s["replay"]))
#endregion


#region 出征墙
func turns_open() -> bool:
	return Pantheon.rep(flow.meta) >= TURN_REP


func _fill_wall() -> void:
	UiTheme.clear_children(_wall)
	var head := UiTheme.hbox(8)
	_wall.add_child(head)
	head.add_child(_title(UiText.t("gallery.wall")))
	turn_mode = turn_mode and turns_open()
	rule_mode = rule_mode and rules_open()
	portrait_mode = portrait_mode and not flow.meta.gallery.portraits.is_empty()
	var pages: Array = ["Bags"]
	if turns_open():
		pages.append("Turns")
	if rules_open():
		pages.append("Rules")
	if not flow.meta.gallery.portraits.is_empty():
		pages.append("Portraits")     # FAIR-01
	if pages.size() > 1:
		for page: String in pages:
			var b := UiTheme.make_stone_button(UiText.t({"Bags": "gallery.bags", "Turns": "gallery.turns", "Rules": "rule.wall", "Portraits": "gallery.portraits"}[page]), func() -> void:
				turn_mode = page == "Turns"
				rule_mode = page == "Rules"
				portrait_mode = page == "Portraits"
				_fill_wall.call_deferred(), true, Vector2(96, 36), 16)
			b.name = page
			b.toggle_mode = true
			b.set_pressed_no_signal(page == ("Turns" if turn_mode else "Rules" if rule_mode else "Portraits" if portrait_mode else "Bags"))
			head.add_child(b)
	if rule_mode:
		var wall := RuleWall.new()
		wall.name = "RuleWall"
		_wall.add_child(wall)
		wall.show_marks(flow.meta.rule_marks, mark_text, func(r: StringName) -> bool: return RuleMarks.is_full(flow.meta, r, flow.characters))
		return
	var rows := _portrait_rows() if portrait_mode else Gallery.wall(flow.meta.history)
	if turn_mode:
		rows = rows.filter(func(r: Dictionary) -> bool: return r.has("turn"))
	if rows.is_empty():
		_wall.add_child(UiTheme.make_wrapped(UiText.t("gallery.wall_empty"), 17, INK, PLATE_W))
		return
	var g := UiTheme.grid(4, 6)
	g.name = "Hooks"
	_wall.add_child(g)
	for i in rows.size():
		var b := UiTheme.make_stone_button("", open_turn.bind(rows[i]) if turn_mode else open_depart.bind(rows[i]), false, HOOK)
		b.name = "Hook_%d" % i
		b.tooltip_text = _where(rows[i])
		if turn_mode:
			var ids: Array = rows[i]["turn"]
			var l := UiTheme.make_wrapped(card_name(ids[0]) + ("\n" + card_name(ids[-1]) if ids.size() > 1 else ""), 14, INK, HOOK.x - 12.0)
			l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.clip_contents = true
			b.add_child(l)
		else:
			var pic := BagPic.new()
			pic.grid = depart_board(rows[i])
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
			b.add_child(pic)
		g.add_child(b)


## 画像（大集上画的，新的在前）排成和出征墙一样的行
func _portrait_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Dictionary in flow.meta.gallery.portraits:
		out.push_front({"depart": p["pack"], "character": p["who"], "portrait": true})
	return out.slice(0, Gallery.WALL)


## RULE-RUN-01：能立规矩了才有这一面
func rules_open() -> bool:
	return RuleRunModule.open_for(flow.meta)


func mark_text(r: Dictionary) -> String:
	var who := flow.character_of(StringName(String(r["who"])))
	return UiText.t("rule.mark") % [Names.of(who) if who != null else String(r["who"]), map_name(String(r["map"])), int(r["steps"])]


## 难度的名字；466：契约难度记成「pact:点数」，写「难度 N 点」
func _diff_name(id: String) -> String:
	if id.begins_with(String(Pact.ID) + ":"):
		return UiText.t("records.pact_points") % int(id.get_slice(":", 1))
	var diff := flow.difficulty_of(StringName(id))
	return Names.of(diff) if diff != null else ""


func _where(r: Dictionary) -> String:
	if r.has("portrait"):
		var sitter := flow.character_of(StringName(String(r["character"])))
		return Names.of(sitter) if sitter != null else String(r["character"])
	var parts: Array[String] = [map_name(String(r.get("chapter", "")))]
	var diff := _diff_name(Pact.record_id(StringName(String(r.get("difficulty", ""))), int(r.get("pact_points", 0))))
	if diff != "":
		parts.append(diff)
	var who := flow.character_of(StringName(String(r.get("character", ""))))
	if who != null:
		parts.append(Names.of(who))
	return " · ".join(parts)


static func card_name(id: String) -> String:
	return DamageMeter.label(DamageMeter.EFFECT, "card:" + id)


## 那一次出发时的背包（只给看：照记录另摆一份，包先铺。删掉的道具就空着）
func depart_board(r: Dictionary) -> GridInventory:
	var d: Dictionary = r["depart"]
	var bagged: bool = d["rows"].any(func(row: Array) -> bool:
		var def := flow.items.get_def(StringName(String(row[0])))
		return def != null and def.is_bag)
	var grid := GridInventory.new(Vector2i(int(d["size"][0]), int(d["size"][1])), 0, bagged)
	for bags: bool in [true, false]:
		for row in d["rows"]:
			var def := flow.items.get_def(StringName(String(row[0])))
			if def != null and def.is_bag == bags:
				grid.place(ItemInstance.create(def, int(row[3])), Vector2i(int(row[1]), int(row[2])), int(row[3]))
	return grid


func open_depart(r: Dictionary) -> void:
	var view := InventoryView.make(depart_board(r), UiPalette.cjk_font())
	view.cell_px = 60.0
	view.select_mode = true
	_sheet(r, BoardFrame.wrap(view))


func open_turn(r: Dictionary) -> void:
	var col := UiTheme.vbox(6)
	var ids: Array = r["turn"]
	for i in ids.size():
		col.add_child(UiTheme.make_label("%d  %s" % [i + 1, card_name(ids[i])], 19, INK))
	var scroll := UiTheme.vscroll()
	scroll.custom_minimum_size = Vector2(460, minf(520.0, 40.0 * ids.size()))
	scroll.add_child(col)
	_sheet(r, scroll)


func _sheet(r: Dictionary, content: Control) -> void:
	var host: Node = self
	while host.get_parent() is Control:
		host = host.get_parent()
		if host is GameScreen:
			break
	Sheet.open(host as Control, _where(r), content)


## 挂着的小图：格子和道具都缩小画
class BagPic extends Control:
	var grid: GridInventory = null

	func _draw() -> void:
		if grid == null:
			return
		var px := floorf(minf(size.x / grid.size.x, size.y / grid.size.y))
		var at := ((size - Vector2(grid.size) * px) * 0.5).floor()
		draw_rect(Rect2(at, Vector2(grid.size) * px), Color(BoardFrame.BROWN_PAD))
		for bags: bool in [true, false]:
			for inst: ItemInstance in grid.items():
				if inst.def.is_bag != bags:
					continue
				var a := at + Vector2(inst.origin) * px
				var c := UiPalette.rarity_color(inst.rarity(), UiTheme.TONE_DARK)
				ItemPainter.draw_item(self, inst.def.cells_rotated(inst.rotation), a, px, Color(c.darkened(0.6), 0.35 if bags else 1.0), Color(c, 0.7))
				if not bags:
					ItemPainter.draw_art(self, inst.def, inst.rotation, a, px)
#endregion


func _done(why: String, id: int) -> void:
	if why != "":
		said.emit(why, true)
	else:
		selected = id
	refresh.call_deferred()     # 事件来自柜里那一格时，它还没处理完
	changed.emit()
