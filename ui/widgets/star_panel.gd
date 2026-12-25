## 背包窗右栏的【星轨】页（docs/plans/2026-12-17-astrologer.md「右侧常驻星图」）：已生效的、差一枚的、其他，三段从上往下。
##
## 摆成了的写效果，可以停用；差一枚的写效果和缺哪种元素；别的只画次序和名字，停上去看效果。
## 停在前两段的一行上，棋盘上那几件亮起来（[signal pointed]）。底由 [BagWindow] 画，数据读 [method StarHint.chart]
class_name StarPanel
extends MarginContainer

## 停上去的那行：{uids, cell, letter}；离开 = 空
signal pointed(row: Dictionary)
## 按了停用 / 恢复
signal flipped(id: String)

const PAD := 12
const HEAD_PX := 15
const NAME_PX := 16
const TEXT_PX := 14
const DIM := 0.62

## 悬浮窗（宿主给；没有就不开）
var tip: HoverTip = null
var _box: VBoxContainer = null
var _shown: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	UiTheme.set_tone(self, UiTheme.TONE_DARK)
	theme = UiTheme.bright_text_theme()     # 窗是浅底，这一页压在深石板上
	UiTheme.margins(self, PAD, PAD, PAD, PAD)
	var scroll := UiTheme.vscroll()
	add_child(scroll)
	var room := UiTheme.margins(MarginContainer.new(), 0, 0, 8, 0)     # 给滚动条让开
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(room)
	_box = UiTheme.vbox(6)
	room.add_child(_box)
	visibility_changed.connect(_leave)


## 按现在的摆法重排；没变就不动，免得停着的那行闪
func refresh(run: RunState) -> void:
	var now := StarHint.chart(run)
	if now == _shown:
		return
	_shown = now
	_leave()
	UiTheme.clear_children(_box)
	_head("star.page_on")
	if (now["on"] as Array).is_empty():
		_box.add_child(UiTheme.make_wrapped(UiText.t("star.page_empty"), TEXT_PX, Color(UiPalette.FG, DIM), 0.0))
	for row: Dictionary in now["on"]:
		_add_full(row)
	if not (now["near"] as Array).is_empty():
		_head("star.page_near")
		for row: Dictionary in now["near"]:
			_add_full(row)
	_head("star.page_rest")
	for row: Dictionary in now["rest"]:
		_add_short(row)


## 测试看：[param part]（on / near / rest）里的次序
func ids(part: String) -> Array:
	return (_shown.get(part, []) as Array).map(func(r: Dictionary) -> String: return r["id"])


func _head(key: String) -> void:
	var l := UiTheme.make_label(UiText.t(key), HEAD_PX, UiTheme.STONE_BRASS)
	_box.add_child(l)


## 次序和名字一行（右头是停用键，或缺的元素），效果写在下面
func _add_full(row: Dictionary) -> void:
	var cell := UiTheme.vbox(2)
	cell.name = "Star" + String(row["id"])
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	_box.add_child(cell)
	var top := _title(row, int(row.get("at", -1)))
	cell.add_child(top)
	if row.has("letter"):
		top.add_child(UiTheme.make_label(UiText.t("star.page_lack") % StarColumns.element_name(row["letter"]), TEXT_PX, UiPalette.star_color(row["letter"]).lightened(0.35)))
	else:
		top.add_child(_key(row))
	var text := UiTheme.rich_block(0.0, TEXT_PX, Glossary.bonus_numbers(String(row["text"])))
	text.mouse_filter = Control.MOUSE_FILTER_PASS
	cell.add_child(text)
	if int(row["wait"]) > 0:
		cell.add_child(UiTheme.make_label(UiText.t("star.page_wait") % int(row["wait"]), TEXT_PX, UiPalette.FG))
	if row["off"] or row.has("letter") or int(row["wait"]) > 0:
		cell.modulate.a = DIM + 0.13
	var lit := {"uids": row["uids"]}
	if row.has("cell"):
		lit.merge({"cell": row["cell"], "letter": row["letter"]})
	if not (row["uids"] as Array).is_empty():
		cell.mouse_entered.connect(func() -> void: pointed.emit(lit))
		cell.mouse_exited.connect(func() -> void: pointed.emit({}))


## 别的：一行次序加名字，效果停上去看；停用过的留着恢复键
func _add_short(row: Dictionary) -> void:
	var line := _title(row, -1)
	line.name = "Star" + String(row["id"])
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	if row["off"]:
		line.add_child(_key(row))
	else:
		line.modulate.a = DIM
	_box.add_child(line)
	line.mouse_entered.connect(func() -> void:
		if tip != null:
			tip.show_text("%s\n%s" % [row["name"], Glossary.bonus_numbers(String(row["text"]))], line.get_global_rect().position + Vector2(size.x * scale.x, 0.0)))
	line.mouse_exited.connect(func() -> void:
		if tip != null:
			tip.release())


## 次序、名字，右头再接字或键；一行放不下就落到下一行
func _title(row: Dictionary, miss: int) -> HFlowContainer:
	var line := HFlowContainer.new()
	UiTheme.spacing(line, 6)
	var order := UiTheme.rich_line(ItemTooltip.star_order(row["id"], miss), NAME_PX, UiPalette.FG)
	order.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(order)
	var called := UiTheme.make_label(String(row["name"]), NAME_PX)
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	called.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # 英文名长的折一行
	var font := called.get_theme_font("font")
	var px := called.get_theme_font_size("font_size")
	for word in called.text.split(" "):     # 至少放得下最长的那个词，不从词中间断开
		called.custom_minimum_size.x = maxf(called.custom_minimum_size.x, ceilf(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x))
	line.add_child(called)
	return line


func _key(row: Dictionary) -> Button:
	var b := UiTheme.make_menu_link(UiText.t("star.turn_on" if row["off"] else "star.turn_off"), func() -> void: flipped.emit(row["id"]))
	b.name = "Flip"
	return b


func _leave() -> void:
	pointed.emit({})
	if tip != null:
		tip.release()
