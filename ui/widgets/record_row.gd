## 261：对局记录的一行 —— 一块能点的石账行（226 那种行样：浅底墨字、行底一道淡墨线），几栏按比例排开，结局那栏撤离绿 / 战败红；
## 字由这里画（不是 Label），长文换行并增加行高
class_name RecordRow
extends Button

const FONT_SIZE := 20
const PAD_X := 10.0
## 各栏占的宽度比例（第几局 · 时间 · 章节 · 角色 · 结局 · 分（269）· 值 · 步数）
const WEIGHTS := [0.08, 0.10, 0.22, 0.11, 0.15, 0.09, 0.16, 0.09]
const OUTCOME_COL := 4
const INK := Color("2e2219")
const LINE := Color(0.18, 0.13, 0.10, 0.35)
const HOVER := Color(1, 1, 1, 0.18)

var columns: Array = []
var outcome_color := INK


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP


func setup(p_columns: Array, p_outcome_color: Color) -> void:
	tooltip_text = " · ".join(p_columns)
	columns = p_columns
	outcome_color = p_outcome_color
	_reflow()
	queue_redraw()


## 第 [param i] 栏在本行里的矩形
func column_rect(i: int) -> Rect2:
	var x := 0.0
	for k in i:
		x += size.x * float(WEIGHTS[k])
	return Rect2(Vector2(x, 0), Vector2(size.x * float(WEIGHTS[i]), size.y))


## 列宽保持对应关系，长文换行；不把大字号缩回小字。
func column_size(_i: int) -> int:
	return UiTheme.sz(FONT_SIZE)


func _paragraph(i: int) -> TextParagraph:
	var paragraph := TextParagraph.new()
	paragraph.width = maxf(1.0, column_rect(i).size.x - 2.0 * PAD_X)
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(String(columns[i]), UiPalette.cjk_font(), column_size(i))
	return paragraph


func _reflow() -> void:
	if size.x < 100.0:
		return
	var height := 44.0
	for i in mini(columns.size(), WEIGHTS.size()):
		height = maxf(height, _paragraph(i).get_size().y + 16.0)
	custom_minimum_size.y = height


func _draw() -> void:
	if is_hovered():
		draw_rect(Rect2(Vector2.ZERO, size), HOVER)
	for i in mini(columns.size(), WEIGHTS.size()):
		var r := column_rect(i)
		var paragraph := _paragraph(i)
		paragraph.draw(get_canvas_item(), Vector2(r.position.x + PAD_X, (size.y - paragraph.get_size().y) * 0.5), UiPalette.for_tone(outcome_color, UiTheme.TONE_LIGHT) if i == OUTCOME_COL else INK)
	if has_focus():
		draw_rect(Rect2(Vector2.ONE * 2, size - Vector2.ONE * 4), Color("806011"), false, 3.0)
	draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), LINE, 1.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_reflow()
	if what == NOTIFICATION_MOUSE_ENTER or what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_RESIZED:
		queue_redraw()
