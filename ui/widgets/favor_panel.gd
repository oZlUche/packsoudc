## 380 / 382 / 388（作者定 A：加神恩区）：状态界面右边一栏「神恩」—— 奉神时才出现。
##
## 从上往下：神像行（徽记、神名、核心机制一句话）；「信仰质变 N」和拿到的质变牌（按拿的先后，不画空槽、不写上限）；
## 「信仰强化」和拿到的这位神的基础牌（角上写层数）。作者 2027-01-02：都画成选牌那张牌面的等比缩小版，质变一行三张、强化一行四张，
## 一屏放不下时滚轮往下翻。底是深石板（报告 385）；停在一张上开悬浮窗：牌名和效果。数据读 [method LevelModule.quals] / [method LevelModule.god_cards]
class_name FavorPanel
extends Control

const W := 320.0
const PAD := 14.0
const EMBLEM := 44.0
const Mini := preload("res://ui/widgets/card_mini.gd")
const QUAL_COLS := 3
const CARD_COLS := 4
const GAP := 10.0
## 石板边框
const EDGE := 5.0
const WHEEL := 48.0
const HEAD_PX := 15
const NAME_PX := 18
const LINE_PX := 12

## 悬浮窗（宿主给；没有就不开）
var tip: HoverTip = null
var level: LevelModule = null
var faith: FaithDef = null
## 每一张：{rect（页上的位置）, id, count, qual, card}
var _slots: Array[Dictionary] = []
var _quals_top := 0.0
var _cards_top := 0.0
var _core_lines: Array[String] = []
var _hover := -1
## 牌那一段：神像行不动，底下放不下时滚轮往下翻
var _view: Control
var _page: Control
var _page_top := 0.0
var _page_h := 0.0
var _scroll := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(W, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UiTheme.set_tone(self, UiTheme.TONE_DARK)
	mouse_exited.connect(_unhover)
	_view = Control.new()
	_view.name = "View"
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_page = Control.new()
	_page.name = "Page"
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	_view.add_child(_page)
	resized.connect(_place)


## 按这一局重算（开窗、拿了牌、改信都叫它）。奉的神没有 = 藏起来
func refresh(run: RunState) -> void:
	level = LevelModule.of(run)
	faith = run.active_faith() if run != null else null
	visible = faith != null and level != null
	for s in _slots:
		(s["card"] as Control).free()
	_slots.clear()
	_hover = -1
	_core_lines.clear()
	if not visible:
		return
	var regular := UiPalette.cjk_font()
	var y := PAD + EMBLEM + 6.0
	var core := faith.core_text()
	if core != "":
		_core_lines = CharacterCard.wrap_lines(core, regular, LINE_PX, W - PAD * 2.0, 3)
		y += _core_lines.size() * (LINE_PX + 4.0) + 4.0
	_page_top = y + 10.0
	_quals_top = 0.0
	y = _quals_top + 24.0
	var qs := level.quals()
	for q: Dictionary in qs:
		_slots.append({"id": q["shown"], "count": 1, "qual": true})
	y = _lay(0, QUAL_COLS, y) if not qs.is_empty() else y + 22.0     # 「还没有质变牌」一行
	_cards_top = y + 6.0
	y = _cards_top + 24.0
	var from := _slots.size()
	for c: Dictionary in level.god_cards():
		_slots.append({"id": c["id"], "count": int(c["count"]), "qual": false})
	y = _lay(from, CARD_COLS, y)
	_page_h = y
	custom_minimum_size = Vector2(W, 0)
	_place()
	queue_redraw()


## 牌那一段摆在神像行下面，翻到的位置夹在能翻的范围里
func _place() -> void:
	_view.position = Vector2(0, _page_top)
	_view.size = Vector2(W, maxf(0.0, size.y - _page_top - EDGE))
	_scroll = clampf(_scroll, 0.0, maxf(0.0, _page_h - _view.size.y))
	_page.position.y = -_scroll
	_page.size = Vector2(W, _page_h)
	_page.queue_redraw()


## 从第 [param from] 张起排成 [param cols] 列，返回排完以后的高度
func _lay(from: int, cols: int, top: float) -> float:
	var wide := floorf((W - PAD * 2.0 - GAP * (cols - 1)) / cols)
	var step := Vector2(wide, roundf(wide * Mini.RATIO)) + Vector2.ONE * GAP
	for i in range(from, _slots.size()):
		var s := _slots[i]
		var mini_card := Mini.new(level, StringName(s["id"]), wide, bool(s["qual"]), int(s["count"]))
		var at := i - from
		mini_card.position = Vector2(PAD + (at % cols) * step.x, top + floorf(float(at) / cols) * step.y)
		s["rect"] = Rect2(mini_card.position, mini_card.size)
		s["card"] = mini_card
		_page.add_child(mini_card)
	return top + ceili(float(_slots.size() - from) / cols) * step.y


## 测试看：几格（质变 + 神的牌）
func slot_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for s in _slots:
		out.append(StringName(s["id"]))
	return out


func slot_rect(i: int) -> Rect2:
	return _shown(_slots[i]["rect"]) if i >= 0 and i < _slots.size() else Rect2()


## 页上的位置换成面板里看得见的那一块
func _shown(r: Rect2) -> Rect2:
	return Rect2(r.position + Vector2(0, _page_top - _scroll), r.size).intersection(Rect2(_view.position, _view.size))


## 第 i 格的悬浮窗：牌名、效果
func tip_text(i: int) -> String:
	if i < 0 or i >= _slots.size() or level == null:
		return ""
	var cid := StringName(_slots[i]["id"])
	var def: RunBuffDef = level.run_state().buff_defs.get(cid, null)
	var head := Names.of(def) if def != null else String(cid)
	if int(_slots[i]["count"]) > 1:
		head += "  ×%d" % int(_slots[i]["count"])
	var raw := level.card_text_full(cid)
	return head + "\n" + Glossary.mark_rich(Glossary.bonus_numbers(raw), CardTerms.found_in(raw, level, cid))     # 作者 12-05：关键词标出来，钉住后停上去开说明


## 第 i 格悬浮窗里认得的关键词（`{id: {"name", "text"}}`）
func tip_terms(i: int) -> Dictionary:
	if i < 0 or i >= _slots.size() or level == null:
		return {}
	var cid := StringName(_slots[i]["id"])
	return CardTerms.dict(CardTerms.found_in(level.card_text(cid), level, cid))


## KEYS-01：每张牌一处，停上去出说明；翻到外面的也算，走过去时 [method key_show] 翻进来
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s in _slots:
		out.append(Rect2((s["rect"] as Rect2).position + Vector2(0, _page_top - _scroll), (s["rect"] as Rect2).size))
	return out


func key_show(i: int) -> void:
	if i < 0 or i >= _slots.size():
		return
	var r: Rect2 = _slots[i]["rect"]
	_scroll = clampf(_scroll, r.end.y + GAP - _view.size.y, r.position.y - GAP)
	_place()


func slot_at(local: Vector2) -> int:
	for i in _slots.size():
		if _shown(_slots[i]["rect"]).has_point(local):
			return i
	return -1


func _draw() -> void:
	var slate := UiTheme.art_box(UiTheme.ART_STONE_SLATE)
	if slate != null:
		draw_style_box(slate, Rect2(Vector2.ZERO, size))
	if faith == null or level == null:
		return
	var regular := UiPalette.cjk_font()
	var bold := UiPalette.cjk_font_bold()
	var fg := UiPalette.FG
	var dim := Color(fg, 0.7)
	# 神像行
	var emblem := UiTheme.art_cached("faith/" + String(faith.id))
	if emblem != null:
		draw_texture_rect(emblem, Rect2(PAD, PAD, EMBLEM, EMBLEM), false)
	draw_arc(Vector2(PAD, PAD) + Vector2.ONE * EMBLEM * 0.5, EMBLEM * 0.5 + 1.0, 0.0, TAU, 40, UiTheme.STONE_BRASS, 1.5, true)
	draw_string(bold, Vector2(PAD + EMBLEM + 10.0, PAD + EMBLEM * 0.5 + NAME_PX * 0.35), Names.of(faith), HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_PX, fg)
	var y := PAD + EMBLEM + 6.0
	for line in _core_lines:
		y += LINE_PX + 4.0
		draw_string(regular, Vector2(PAD, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_PX, dim)


## 两段标题；放不下时右边一道细滑条
func _draw_page() -> void:
	if faith == null or level == null:
		return
	var bold := UiPalette.cjk_font_bold()
	var nq := level.quals().size()
	_head(UiText.t("favor.quals") % nq, _quals_top, bold)
	if nq == 0:
		_page.draw_string(UiPalette.cjk_font(), Vector2(PAD, _quals_top + 38.0), UiText.t("favor.none"), HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_PX, Color(UiPalette.FG, 0.7))
	if not level.god_cards().is_empty():
		_head(UiText.t("favor.cards"), _cards_top, bold)
	if _page_h > _view.size.y:
		var tall := _view.size.y * _view.size.y / _page_h
		_page.draw_rect(Rect2(W - 9.0, _scroll + _scroll * _view.size.y / _page_h, 3.0, tall), Color(UiTheme.STONE_BRASS, 0.8))


func _head(text: String, top: float, f: Font) -> void:
	_page.draw_string(f, Vector2(PAD, top + 14.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, HEAD_PX, Color(UiPalette.FG, 0.7))
	_page.draw_line(Vector2(PAD, top + 18.5), Vector2(W - PAD, top + 18.5), Color(UiTheme.STONE_BRASS, 0.5), 1.0)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and _page_h > _view.size.y:
		_scroll += WHEEL if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -WHEEL
		_place()
		_unhover()
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm == null:
		return
	var at := slot_at(mm.position)
	if at == _hover:
		return
	_point(at)
	if tip == null:
		return
	if at < 0:
		tip.release()
	else:
		tip.show_text(tip_text(at), get_global_transform() * mm.position, null, tip_terms(at), get_global_transform() * slot_rect(at))


func _point(i: int) -> void:
	for at: int in [_hover, i]:
		if at >= 0 and at < _slots.size():
			(_slots[at]["card"] as Mini).light(at == i)
	_hover = i


func _unhover() -> void:
	_point(-1)
	if tip != null:
		tip.release()
