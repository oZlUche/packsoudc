## DAILY-01：点开【今天的路】或【这周的路】—— 左边是这一趟的背包，右边是谁、去哪、守什么、头一次撤离给什么；
## 底下一排是最近几次的分，点一格左边换成那一次最后的背包，右边换成那次的分是怎么来的。
class_name RoadSheet
extends ColorRect

signal closed()

const WarehousePanelScript := preload("res://ui/game/warehouse_panel.gd")
const SIDE_W := 380.0
const BOARD_BOX := Vector2(620, 440)
const CELL_MAX := 72.0
const TILE := Vector2(96, 58)

var flow: GameFlow = null
var kind: StringName = SameRoad.DAY
var plan: Dictionary = {}
## 正看着哪一次（空 = 这一趟带什么）
var looking := ""
var go_key: ScrollKey = null
var copy_key: Button = null
var _board_at: CenterContainer = null
var _side: VBoxContainer = null
var _tiles: HBoxContainer = null


static func open(host: Control, p_flow: GameFlow, p_kind: StringName) -> RoadSheet:
	var s := RoadSheet.new()
	s.flow = p_flow
	s.kind = p_kind
	s.plan = p_flow.road_plan(p_kind)
	s.name = "RoadSheet"
	s.color = NoticeModal.SHADE
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.z_index = 30
	s.add_to_group(NoticeModal.GROUP)
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(s)
	s._build()
	return s


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame := OverlayFrame.new(20)
	frame.set_title(UiText.t("road.name_" + String(kind)))
	frame.add_slot(KeyWalk.aside(UiTheme.make_stone_button(UiText.t("meta.close"), close)))
	center.add_child(frame)
	var col := UiTheme.vbox(16)
	frame.content.add_child(col)
	var row := UiTheme.hbox(24)
	col.add_child(row)
	_board_at = CenterContainer.new()
	_board_at.custom_minimum_size = BOARD_BOX
	row.add_child(_board_at)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 22, 18, 22, 18)
	row.add_child(paper)
	_side = UiTheme.vbox(12)
	_side.custom_minimum_size.x = SIDE_W
	paper.add_child(_side)
	_tiles = UiTheme.hbox(8)
	_tiles.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_tiles)
	var keys := UiTheme.hbox(20)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	go_key = ScrollKey.primary(UiText.t("road.go"), go)
	go_key.name = "RoadGo"
	keys.add_child(go_key)
	show_past("")
	ModalFocus.open(self)


## 换着看：空 = 这一趟带什么，不然是那一次的记录
func show_past(key: String) -> void:
	looking = key
	copy_key = null
	for box: Container in [_board_at, _side, _tiles]:
		UiTheme.clear_children(box)
	var row := SameRoad.best(flow.meta, kind, key) if key != "" else {}
	if row.is_empty():
		looking = ""
		_board_at.add_child(board_view(SameRoad.start_board(plan, flow.character_of(plan["character"]), flow.items)))
		_fill_plan()
	else:
		_board_at.add_child(board_view(SameRoad.board_of(row, flow.items)))
		_side.add_child(UiTheme.make_label(key, 20, LedgerRows.INK_LABEL))
		_side.add_child(score_rows(row))
		copy_key = copy_button(flow, kind, key, row)
		_side.add_child(copy_key)
		_side.add_child(UiTheme.make_stone_button(UiText.t("road.back"), show_past.bind(""), false, Vector2.ZERO, 16))
	_fill_tiles()


func _fill_plan() -> void:
	var who := flow.character_of(plan["character"])
	var chapter := flow.chapter_of(plan["chapter"])
	var top := UiTheme.hbox(14)
	_side.add_child(top)
	top.add_child(PortraitSlot.new(72, Nameplate.character_face(who.id)))
	var names := UiTheme.vbox(4)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(names)
	names.add_child(UiTheme.make_label(Names.of(who), 22, LedgerRows.INK_LABEL))
	names.add_child(UiTheme.make_wrapped(Names.of(chapter) + UiText.t("setup.sep") + _scale_name(chapter), 17, LedgerRows.INK_LABEL, SIDE_W - 90.0))
	for rule: StringName in plan["rules"]:
		_side.add_child(UiTheme.rich_block(SIDE_W, 16, "[b]%s[/b]\n%s" % [BoardVow.name_of(rule), BoardVow.text_of(rule)]))
	var got := SameRoad.paid(flow.meta, kind, plan["key"])
	var prize := UiTheme.vbox(6)
	prize.name = "Prize"
	prize.modulate.a = 0.55 if got else 1.0
	_side.add_child(prize)
	prize.add_child(UiTheme.make_label(UiText.t("road.prize_got" if got else "road.prize"), 17, LedgerRows.INK_LABEL))
	var line := UiTheme.hbox(12)
	prize.add_child(line)
	line.add_child(CoinLabel.make(int(SameRoad.GOLD[kind]), 20, LedgerRows.INK_LABEL))
	var rare := flow.items.get_def(plan["rare"])
	if rare != null:
		line.add_child(_icon(rare))
		line.add_child(UiTheme.make_label(Names.of(rare), 18, LedgerRows.INK_LABEL))


func _icon(def: ItemDef) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = ItemPainter.art_of(def, 40.0)
	icon.custom_minimum_size = Vector2(40, 40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.visible = icon.texture != null
	return icon


func _scale_name(chapter: ChapterDef) -> String:
	for o in chapter.map_source.scale_options():
		if o["id"] == plan["scale"]:
			return String(o["display_name"])
	return ""


## 最近几次，旧的在左
func _fill_tiles() -> void:
	var keys := SameRoad.recent(kind, SameRoad.today())
	keys.reverse()
	for key in keys:
		var row := SameRoad.best(flow.meta, kind, key)
		var text := key.substr(5) + "\n" + (str(int(row["total"])) if not row.is_empty() else "—")
		var b := UiTheme.make_stone_button(text, show_past.bind(key), key == looking, TILE, 16)
		b.name = "Past_" + key
		b.disabled = row.is_empty()
		_tiles.add_child(b)


## 背包，画得下就 [constant CELL_MAX] 一格
static func board_view(board: GridInventory, room: Vector2 = BOARD_BOX) -> Control:
	var view := InventoryView.make(board, UiPalette.cjk_font())
	view.name = "RoadBag"
	var pad := Vector2.ONE * 40.0
	var fit := (room - pad) / Vector2(board.size)
	view.cell_px = minf(CELL_MAX, floorf(minf(fit.x, fit.y)))
	var frame := WarehousePanelScript.framed(view, "RoadFrame")
	BoardFrame.mark(view, frame)
	return frame


## 这个分怎么来的，一行一笔；最下面是总分
static func score_rows(row: Dictionary) -> LedgerRows:
	var out := LedgerRows.new()
	out.font_size = 18
	out.custom_minimum_size.x = SIDE_W
	for part in ["value", "clock", "vitality"]:
		out.add_row(UiText.t("road.part_" + part), str(int(row[part])))
	if bool(row["boss"]):
		out.add_row(UiText.t("road.part_boss"), "×%.1f" % SameRoad.BOSS_MULT)
	out.add_row(UiText.t("road.steps") % int(row["steps"]), UiText.t("road.score") % int(row["total"]))
	return out


static func copy_button(p_flow: GameFlow, p_kind: StringName, key: String, row: Dictionary) -> Button:
	var b := UiTheme.make_stone_button(UiText.t("road.copy"), func(): DisplayServer.clipboard_set(SameRoad.share_text(p_kind, key, row, p_flow.items)), false, Vector2.ZERO, 16)
	b.name = "RoadCopy"
	b.pressed.connect(func(): b.text = UiText.t("road.copied"))
	return b


func go() -> void:
	if flow.start_road(kind):
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	ModalFocus.close(self)
	queue_free()
	closed.emit()
