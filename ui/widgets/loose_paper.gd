## ENDS-01 手头的事：出征第三页地图上方的一张纸，最多五行，排成两列；一行 = 图标、名字、下一步，右头一颗小叉收起。
## 超过五行、或者有收起的，最后一格是【看全部】。一件都没有时整张纸不出现（[method fill] 里藏）
class_name LoosePaper
extends PanelContainer

signal picked(row: Dictionary)
signal hovered(row: Dictionary)     # 空 = 移开了
signal put_away(id: String, off: bool)
signal asked_all()

const INK := Color("3b2a1a")
const SOFT := Color("6d573d")
const ICON := 24.0
const FONT := 17
const GAP := 6
const NPC_ART := "res://assets/portraits/npcs/npc_%s.png"

## 查道具图用
var items: ItemDatabase = null
var grid: GridContainer = null
var title: Label = null


func _init() -> void:
	name = "LoosePaper"
	UiTheme.panel_margins(self, UiTheme.PANEL_SUMMARY_NOTE, 20, 12, 14, 14)
	var col := UiTheme.vbox(4)
	add_child(col)
	title = UiTheme.label(Label.new(), 19, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	grid = UiTheme.grid(2, GAP)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.gaps(grid, 8, 2)
	col.add_child(grid)


## [param rows] = 纸上的（[method LooseEnds.paper]），[param total] = 一共几件（收起的也算）
func fill(rows: Array[Dictionary], total: int) -> void:
	visible = total > 0
	UiTheme.clear_children(grid)
	title.text = UiText.t("ends.title")
	for row in rows:
		grid.add_child(line(row, false))
	if total > rows.size():
		var all := Button.new()
		all.name = "All"
		all.flat = true
		all.text = UiText.t("ends.all") % total
		UiTheme.on_paper(all, FONT)
		all.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		all.pressed.connect(asked_all.emit)
		grid.add_child(all)


## 一行。[param off] = 收起着的（只在【看全部】里），右头那颗换成放回来
func line(row: Dictionary, off: bool) -> Control:
	var box := UiTheme.hbox(0)
	box.name = "Row_" + String(row["id"]).replace(":", "_")
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var key := RowKey.new(row, icon_of(row["art"], items))
	key.disabled = row["done"] or (row["map"] == &"" and row["tab"] == "")
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key.pressed.connect(func() -> void: picked.emit(row))
	for on: Signal in [key.mouse_entered, key.focus_entered]:
		on.connect(func() -> void: hovered.emit(row))
	for out: Signal in [key.mouse_exited, key.focus_exited]:
		out.connect(func() -> void: hovered.emit({}))
	box.add_child(key)
	if not row["done"]:
		var tip := UiText.t("ends.on" if off else "ends.off")
		var put := TurnKey.new(off)
		put.name = "Put"
		put.tooltip_text = tip
		put.pressed.connect(func() -> void: put_away.emit(row["id"], not off))
		box.add_child(put)
	return box


## 图标：道具图、那一方的纹章、头像、页签图；没有图的留空一格，行照样对齐
static func icon_of(art: Dictionary, items: ItemDatabase) -> Texture2D:
	if art.has("item"):
		var tex := ItemPainter.art_of(items.get_def(art["item"])) if items != null else null
		return tex if tex != null else UiTheme.art_cached("home/tabs/tab_warehouse")
	if art.has("faction"):
		var emblem := UiTheme.art("commission/emblem_" + String(art["faction"]))
		return emblem if emblem != null else UiTheme.art_cached("home/tabs/tab_commissions")
	if art.has("npc"):
		return EventImage.load_texture(NPC_ART % art["npc"])
	return UiTheme.art_cached("home/tabs/tab_" + String(art.get("tab", "expedition")))


## 名字和下一步画在一颗平的键上：名字深、下一步浅；放不下先缩字、再省略，全文在悬浮字里；做完的划一道线
class RowKey:
	extends Button

	var row: Dictionary = {}
	var _tex: Texture2D = null

	func _init(p_row: Dictionary, tex: Texture2D) -> void:
		row = p_row
		flat = true
		_tex = tex
		tooltip_text = said()
		custom_minimum_size = Vector2(200, maxf(ICON, UiTheme.sz(FONT) + 8.0) + 4.0)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			s.connect(queue_redraw)

	func said() -> String:
		return row["name"] + (" · " + row["next"] if row["next"] != "" else "")

	func _draw() -> void:
		if (is_hovered() or has_focus()) and not disabled:
			draw_rect(Rect2(Vector2.ZERO, size), Color(SOFT, 0.16))
		var mid := size.y * 0.5
		if _tex != null:
			var k := ICON / maxf(_tex.get_width(), _tex.get_height())
			var sz := _tex.get_size() * k
			draw_texture_rect(_tex, Rect2(Vector2(2 + (ICON - sz.x) * 0.5, mid - sz.y * 0.5), sz), false, Color(1, 1, 1, 0.5 if row["done"] else 1.0))
		var font := get_theme_font("font")
		var fs := UiTheme.sz(FONT)
		var x := ICON + 10.0
		var room := size.x - x - 4.0
		while fs > 13 and font.get_string_size(said(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 1
		var y := mid - font.get_height(fs) * 0.5 + font.get_ascent(fs)
		var head: String = row["name"]
		var w := minf(room, font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		draw_string(font, Vector2(x, y), head, HORIZONTAL_ALIGNMENT_LEFT, room, fs, SOFT if row["done"] else INK)
		if row["done"]:
			draw_line(Vector2(x - 3, mid + 1), Vector2(x + w + 3, mid + 1), INK, 2.0, true)
		elif row["next"] != "" and room - w > 20.0:
			var tail := TextLine.new()
			tail.add_string(" · " + String(row["next"]), font, fs)
			tail.width = room - w
			tail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			tail.draw(get_canvas_item(), Vector2(x + w, y - tail.get_line_ascent()), SOFT)


## 行尾的小键：叉 = 收起；收起着的画一个加号 = 放回来
class TurnKey:
	extends Button

	var _plus := false

	func _init(plus: bool) -> void:
		_plus = plus
		flat = true
		custom_minimum_size = Vector2(ICON, ICON)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			s.connect(queue_redraw)

	func _draw() -> void:
		var c := size * 0.5
		var ink := INK if is_hovered() or has_focus() else Color(SOFT, 0.7)
		var a := Vector2(5, 0) if _plus else Vector2(4, 4)
		draw_line(c - a, c + a, ink, 2.0, true)
		draw_line(c - a.orthogonal(), c + a.orthogonal(), ink, 2.0, true)
