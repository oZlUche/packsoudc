## 251 补充一 §10.2：铁匠铺格子区里的一格配方。补充二 补图（UI替换美术 10-25 15:14，对照 smithy_cats/grid_sheet.png）：
## 格子区是一块深铁框（`smithy/grid_frame` 九宫格，四边 22，铆钉 + 浅纸内衬），里面固定 5 列 × 2 行铺满、格线 #8a7a62 一像素（只画格与格之间）；
## 一格 = 道具图居中（不要灰卡）+ 底下一块纸名牌（格宽 − 40，#efe6d2，粗墨字 20，最多两行，全文见提示）。不能打的（[member lit] 假）：名牌 #cfc8b6、字 #5a5145、图压灰；
## 选中的描一圈 #d4401c 三像素。点一下发 [signal clicked]（铁匠铺展开 / 收起下方铁砧）；打完 [method flash] 亮一下。
## 导航稿（作者 12-21）：名牌多一行工钱。不满一屏的空位用 [method blank] 补（只有格线）
class_name RecipeCell
extends Control

signal clicked(cell: RecipeCell)

const FRAME := "smithy/grid_frame"
const FRAME_EDGE := 22
const WOOD_FRAME := "kit/unify/wood_board"
const WOOD_META := &"wood_shelf"
const WOOD_SEAM := Color("5e3d24")
const NICHE := Color("4a2f1b")
const NICHE_SHADE := Color("2f1c0f")
const NICHE_LIP := Color("b07a45")
const BRASS_PLATE := Color("d2aa5a")
const NOTE_PAPER := Color("efe6d2")
const LINE := Color("8a7a62")
## 名牌：比格窄这么多、多高、离格底多远（原尺寸；整页按 k 缩）
const PLATE_INSET := 40.0
const PLATE_H := 28.0
const PLATE_GAP := 12.0
const PLATE := Color("efe6d2")
const PLATE_OFF := Color("cfc8b6")
const INK := Color("2e2219")
const INK_OFF := Color("5a5145")
const NAME_SIZE := 20
const SUB_SIZE := 16
## 细线宽。小窗口下整屏缩到 0.7 左右，1 像素宽的线会有几条画不出来（CHK-1225-08）
const LINE_W := 1.5
const SELECT := Color("d4401c")
const SELECT_W := 3.0
## 压灰的道具图
const DIM := Color(0.5, 0.5, 0.5, 0.75)
## 道具图占名牌上面那块的多少
const ART_FILL := 0.78

var recipe_id: StringName = &""
var def: ItemDef = null
var title := ""
## 导航稿：名牌第二行 —— 大类（「全部」里才写）与工钱（金币 + 数字）；-1 = 不写这一行
var kind := ""
var wage := -1
var lit := true:
	set(v):
		lit = v
		queue_redraw()
var selected := false:
	set(v):
		selected = v
		queue_redraw()
## 右边 / 下边画不画格线（最右一列、最下一行贴着铁框，不画）
var line_right := true
var line_bottom := true
var _k := 1.0
var _glow := Color.WHITE


## [param size_px]：这一格多大；[param k]：整页缩放（1 = 底图原尺寸）
static func make(p_id: StringName, p_def: ItemDef, p_name: String, size_px: Vector2, k: float = 1.0) -> RecipeCell:
	var c := RecipeCell.new()
	c.recipe_id = p_id
	c.def = p_def
	c.title = p_name
	c._k = maxf(0.4, k)
	c.custom_minimum_size = size_px
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return c


## 空位：只有格线，不接点
static func blank(size_px: Vector2) -> RecipeCell:
	var c := RecipeCell.new()
	c.custom_minimum_size = size_px
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 补充二：铁匠铺的格子区（深铁框九宫格）
## 界面统一（作者 12-25）：[param wood] = 营地的木板架，木纹平铺不拉伸，里面的格子画成木格和铜名牌
static func shelf(wood: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	var edge := [FRAME_EDGE, FRAME_EDGE, FRAME_EDGE, FRAME_EDGE]
	var box := UiTheme.nine_box(UiTheme.art_cached(WOOD_FRAME if wood else FRAME), edge, edge)
	if wood and box != null:
		box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		p.set_meta(WOOD_META, true)
	p.add_theme_stylebox_override("panel", box)
	UiTheme.set_tone(p, UiTheme.TONE_LIGHT)
	return p


## 格子区的框边多厚（自己坐标；里面铺格就从这里往里算）
static func shelf_edge(shelf_panel: PanelContainer) -> float:
	var box := shelf_panel.get_theme_stylebox("panel")
	return box.get_margin(SIDE_LEFT) if box != null else 0.0


## 格与格之间不留空（格线由格子自己画）
static func space(grid: GridContainer) -> void:
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)


func is_blank() -> bool:
	return recipe_id == &""


## 名牌那块（自己坐标）
func plate_rect() -> Rect2:
	var w := maxf(24.0, size.x - PLATE_INSET * _k)
	var h := minf(maxf(PLATE_H * _k, size.y - 2.0 * PLATE_GAP * _k), UiPalette.cjk_font_bold().get_height(UiTheme.sz(NAME_SIZE)) * 2.0 + 8.0) + _sub_h()
	return Rect2(Vector2((size.x - w) * 0.5, size.y - PLATE_GAP * _k - h), Vector2(w, h))


## 第二行多高
func _sub_h() -> float:
	return UiPalette.cjk_font().get_height(UiTheme.sz(SUB_SIZE)) + 2.0 if wage >= 0 else 0.0


## 道具图那块（自己坐标；名牌上面那块按图的比例缩进去、居中）
func art_rect() -> Rect2:
	var area := Rect2(Vector2.ZERO, Vector2(size.x, plate_rect().position.y)).grow(-PLATE_GAP * _k * 0.5)
	var n := def.shape.size_rotated(0) if def != null and def.shape != null else Vector2i.ONE
	var aspect := float(n.x) / float(n.y)
	var w := minf(area.size.x, area.size.y * aspect) * ART_FILL
	var r := Rect2(Vector2.ZERO, Vector2(w, w / aspect))
	r.position = area.get_center() - r.size * 0.5
	return r


## 打完：亮一下再回去
func flash() -> void:
	if not is_inside_tree():
		return
	_glow = Color(1.6, 1.4, 1.1)
	var tw := create_tween()
	tw.tween_method(_set_glow, _glow, Color.WHITE, 0.45)


func _set_glow(c: Color) -> void:
	_glow = c
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not is_blank():
		accept_event()
		clicked.emit(self)


## 是不是摆在木板架上
func _on_wood() -> bool:
	var n := get_parent()
	for i in 4:
		if n == null:
			return false
		if n.has_meta(WOOD_META):
			return true
		n = n.get_parent()
	return false


func _draw() -> void:
	var wood := _on_wood()
	if line_right:
		draw_rect(Rect2(size.x - LINE_W, 0, LINE_W, size.y), WOOD_SEAM if wood else LINE)
	if line_bottom:
		draw_rect(Rect2(0, size.y - LINE_W, size.x, LINE_W), WOOD_SEAM if wood else LINE)
	if is_blank():
		return
	if wood:     # 木格：一块凹进去的深木，上沿一道暗影，下面一条亮木搁板
		var top := PLATE_GAP * _k
		var niche := Rect2(Vector2(PLATE_INSET * _k * 0.5, top), Vector2(size.x - PLATE_INSET * _k, plate_rect().position.y - top * 2.0))
		draw_rect(niche, NICHE)
		draw_rect(Rect2(niche.position, Vector2(niche.size.x, 5.0 * _k)), NICHE_SHADE)
		draw_rect(niche, INK, false, 2.0)
		draw_rect(Rect2(niche.position.x - 6.0 * _k, niche.end.y, niche.size.x + 12.0 * _k, 5.0 * _k), NICHE_LIP)
		draw_rect(Rect2(niche.position.x - 6.0 * _k, niche.end.y, niche.size.x + 12.0 * _k, 5.0 * _k), INK, false, 1.5)
	var tint := (Color.WHITE if lit else DIM) * _glow
	var ar := art_rect()
	var tex := ItemPainter.art_of(def, ar.size.y / maxf(1.0, float(def.shape.size_rotated(0).y)) if def != null and def.shape != null else ItemPainter.ART_CELL)
	if tex != null:
		draw_texture_rect(tex, ar, false, tint)
	elif def != null and wood:     # 还没有图的：钉一张纸条，不画色块
		var note := ar.grow(-ar.size.x * 0.14)
		draw_rect(note, NOTE_PAPER if lit else NOTE_PAPER.darkened(0.18))
		draw_rect(note, INK, false, 1.5)
		draw_circle(Vector2(note.get_center().x, note.position.y + 6.0 * _k), 3.0 * _k, UiKit.BRONZE)
	elif def != null:
		draw_rect(ar.grow(-ar.size.x * 0.1), ItemPainter.body_color(def) * tint)
	var pr := plate_rect()
	draw_rect(pr, INK)
	draw_rect(pr.grow(-LINE_W), (BRASS_PLATE if wood else PLATE) if lit else PLATE_OFF)
	var room := pr.size.x - 8.0 * _k
	var caption := name_paragraph(room)
	caption.draw(get_canvas_item(), Vector2(pr.position.x + 4.0 * _k, pr.get_center().y - (caption.get_size().y + _sub_h()) * 0.5), INK if lit else INK_OFF)
	if wage >= 0:
		_draw_sub(pr, pr.get_center().y + (caption.get_size().y - _sub_h()) * 0.5)
	if selected:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-SELECT_W * 0.5), SELECT, false, SELECT_W)


## 第二行居中：大类、金币小图、工钱
func _draw_sub(pr: Rect2, y: float) -> void:
	var f := UiPalette.cjk_font()
	var fs := UiTheme.sz(SUB_SIZE)
	var ink := INK if lit else INK_OFF
	var left := kind + "　" if kind != "" else ""
	var lw := f.get_string_size(left, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var num := str(wage)
	var nw := f.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := pr.get_center().x - (lw + fs + 4.0 + nw) * 0.5
	var base := y + f.get_ascent(fs)
	draw_string(f, Vector2(x, base), left, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	CoinLabel.draw_coin(self, Rect2(Vector2(x + lw, y + (f.get_height(fs) - fs) * 0.5), Vector2(fs, fs)))
	draw_string(f, Vector2(x + lw + fs + 4.0, base), num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## 最多两行，长名称省略后由已有全文提示补全；字号不随场景缩回小字。
func name_paragraph(width: float) -> TextParagraph:
	var paragraph := TextParagraph.new()
	paragraph.width = maxf(1.0, width)
	paragraph.alignment = HORIZONTAL_ALIGNMENT_CENTER
	paragraph.max_lines_visible = 2
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	paragraph.add_string(title, UiPalette.cjk_font_bold(), UiTheme.sz(NAME_SIZE))
	return paragraph
