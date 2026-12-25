## 结算第一页的账单（作者 12-25，草图 result.html）：按总分的四项分组 —— 战利、战绩、探索、成长，组头右边是这一项的小计，
## 四个小计加起来（乘难度）就是底下的总分。底是刻进石板的浅凹槽；标签思源宋体，数 Cinzel Bold 右对齐，是 0 的行变淡。
##
## 逐行显出：进屏 [constant FIRST_DELAY] 秒后第一行，之后每 [constant ROW_GAP] 秒一行，数字 [constant ROLL_SEC] 秒里从零滚到实值；
## 点一下或按任意键剩下的全显、数字直接到位。全显那一刻发 [signal revealed]（结算屏这时才让「继续」可点）。重看结算同一套，不记「看过」
class_name LedgerView
extends Control

signal revealed

const LEDGER_SIZE := Vector2(424, 708)
const ART := "inset"
## 明细一行、组头一行（上面另空 [constant HEAD_GAP]）
const ROW_H := 32.0
const HEAD_H := 38.0
const HEAD_GAP := 10.0
const PAD_Y := 14.0
## 明细区多高；放不下时滚轮一格翻一行，总分固定在底下
const ROWS_H := 606.0
const TOTAL_Y := 634.0
## 滚动条：右边框里一道细槽，放不下时才画
const SCROLL_X := 413.0
const SCROLL_W := 4.0
const LABEL_X := 20.0
const NUMBER_RIGHT := 404.0
const LABEL_PX := 19
const NUM_PX := 21
const HEAD_PX := 22
const FIRST_RIGHT := 268.0     ## LINK-01：第一张图那一列的右沿
const FIRST_DELAY := 0.4
const ROW_GAP := 0.2
const ROLL_SEC := 0.3
## 字色（tone light）
const INK_NUM := Color("16110d")
const INK_LABEL := Color("2e2219")
const INK_DIM := Color("68655f")
const INK_TOTAL := Color("8c2b22")
## 难度系数的小字，写在总分的数左边
const MULT_PX := 16
const MULT_GAP := 18.0

## 每行 {"key", "label", "fmt", "values": Array[int], "text"（不滚的行直接写）, "color", "rarity": bool, "head": bool, "total": bool}
var _rows: Array[Dictionary] = []
var _t := 0.0
var _all := false
## 每行离明细区顶多远（总分那行不算）；翻到从第几行画起
var _tops: Array[float] = []
var _scroll := 0
var _num_font: Font
var _body_font: Font
var _bold_font: Font


func _init() -> void:
	custom_minimum_size = LEDGER_SIZE
	size = LEDGER_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_font = UiPalette.cjk_font()
	_bold_font = UiPalette.cjk_font_bold()
	_num_font = UiPalette.numeral_font()


## 按一局的账摆好。[param lit] = 这一局图鉴新点亮几件（`GameFlow.last_absorbed`）
func setup(r: RunResult, lit: int) -> void:
	_rows = rows_for(r, lit)
	_tops = _lay(_rows)
	_t = 0.0
	_scroll = 0
	_all = _rows.is_empty()
	set_process(not _all)
	queue_redraw()


static func _lay(list: Array[Dictionary]) -> Array[float]:
	var out: Array[float] = []
	var y := 0.0
	for row in list:
		if row["total"]:
			break
		if row["head"] and y > 0.0:
			y += HEAD_GAP
		out.append(y)
		y += HEAD_H if row["head"] else ROW_H
	out.append(y)     # 最后一项 = 明细一共多高
	return out


## 四组明细 + 总分（战败同一张：带出的东西只有保险箱那半句，最高稀有度按保险箱算，钱与总价值是零）
static func rows_for(r: RunResult, lit: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if r == null:
		return out
	if r.score_parts.is_empty():
		r.compute_score(lit)     # 269：没经过 settle / absorb 的（测试、重看）补算一次
	var extracted := r.is_extracted()
	var walk := {}
	for key in WALK:
		walk[key] = int(r.get(key)) - int(r.first.get(key, 0))     # LINK-01：账上是两张图合计，分开写
	out.append(_head_row("loot", r))
	var carried := r.carried.size() if extracted else 0
	var safe := r.safe_items.size()
	if extracted and safe > 0:
		out.append(_num_row("carried", [carried, safe], UiText.key_for("ledger.items_safe", carried)))
	elif not extracted and safe > 0:
		out.append(_num_row("carried", [safe], "ledger.safe_only"))
	else:
		out.append(_num_row("carried", [carried], UiText.key_for("ledger.items", carried)))
	if not r.sacrifice_items.is_empty() or r.box_used != &"":
		out.append(_num_row("sacrificed", [r.sacrifice_items.size()], "ledger.sacrificed_fmt"))     # P06-2：牺牲匣送回几件（匣子消耗）
	if not r.homed_items.is_empty():
		out.append(_num_row("homed", [r.homed_items.size()], "ledger.homed_fmt"))     # P06-2：旧背包回包架
	var best := -1
	var brought: Array = r.safe_items.duplicate()
	if extracted:
		brought.append_array(r.carried)
	for inst in brought:
		if inst != null and inst.def != null:
			best = maxi(best, inst.def.rarity)
	var rarity := {"key": "rarity", "label": UiText.t("ledger.rarity"), "values": [], "rarity": best >= 0, "head": false, "total": false,
		"text": ItemTooltip.rarity_name(best) if best >= 0 else UiText.t("ledger.none"),
		"color": UiPalette.rarity_color(best, UiTheme.TONE_LIGHT) if best >= 0 else INK_DIM}
	out.append(rarity)
	out.append(_num_row("coins", [r.balance]))
	out.append(_head_row("battle", r))
	out.append_array(_battle_rows(walk))
	out.append(_head_row("explore", r))
	out.append_array(_explore_rows(walk))
	out.append(_num_row("lit", [lit]))
	if r.run_level > 1:     # 372：这一局到了几级（1 级不写）
		out.append(_head_row("growth", r))
		out.append(_num_row("level", [r.run_level]))
	var total := _num_row("total", [r.score])     # 269：总分 = 四项之和 × 难度（[ScoreRules]）
	total["total"] = true
	total["color"] = INK_TOTAL
	total["mult"] = mult_text(r)
	out.append(total)
	return out if r.first.is_empty() else _with_first(out, r)


## 组头：这一项的名字和小计
static func _head_row(part: String, r: RunResult) -> Dictionary:
	var row := _num_row(part, [int(r.score_parts.get(part, 0))])
	row["head"] = true
	return row


## 总分左边那行小字「难度 ×1.25」，普通难度空着
static func mult_text(r: RunResult) -> String:
	var mult := float(r.score_parts.get("mult", 1.0))
	return "" if mult == 1.0 else UiText.t("ledger.score_mult") % String.num(mult, 2).rstrip("0").rstrip(".")


## 一张图上走了多少、打了多少
const WALK: Array[String] = ["visited", "steps", "battles_won", "elite_won", "boss_won", "battles_lost", "searches", "crafts"]


static func _battle_rows(w: Dictionary) -> Array[Dictionary]:
	return [
		_num_row("defeated", [maxi(0, int(w["battles_won"]) - int(w["elite_won"]) - int(w["boss_won"]))]),     # 补充二：普通敌人，精英、首领各一行
		_num_row("elite", [int(w["elite_won"])]),
		_num_row("boss", [int(w["boss_won"])]),
		_num_row("lost", [int(w["battles_lost"])]),
	]


static func _explore_rows(w: Dictionary) -> Array[Dictionary]:
	return [
		_num_row("visited", [int(w["visited"])]),
		_num_row("steps", [int(w["steps"])]),
		_num_row("searches", [int(w["searches"])]),
		_num_row("crafts", [int(w["crafts"])]),
	]


## LINK-01：走了两张图，每行多一列：左边第一张、右边第二张，列头写图名。两张都是 0 的行不写，一屏看得全
static func _with_first(lines: Array[Dictionary], r: RunResult) -> Array[Dictionary]:
	var sent := (r.first["sent"] as Array).size() + int(r.first.has("trophy"))
	var before := _battle_rows(r.first)
	before.append_array(_explore_rows(r.first))
	before.append(_num_row("lit", [int(r.first.get("lit", 0))]))
	before.append(_num_row("carried", [sent], UiText.key_for("ledger.items", sent)))
	var by_key := {}
	for row in before:
		by_key[row["key"]] = row
	var out: Array[Dictionary] = [{"key": "map", "label": "", "values": [], "text": r.chapter_name, "first": {"values": [], "text": String(r.first["name"])},
		"color": INK_TOTAL, "rarity": false, "head": false, "total": false}]
	for row in lines:
		var one: Dictionary = by_key.get(row["key"], {})
		if not one.is_empty():
			if (one["values"] + row["values"]).all(func(v: int) -> bool: return v == 0):
				continue
			row["first"] = one
		out.append(row)
	return out


static func _num_row(key: String, values: Array, fmt_key: String = "") -> Dictionary:
	return {"key": key, "label": UiText.t("ledger." + key), "fmt": UiText.t(fmt_key) if fmt_key != "" else "%d",
		"values": values, "color": INK_NUM, "rarity": false, "head": false, "total": false}


## 一行此刻写什么：滚到 [param p]（0..1）那一刻的数
static func text_at(row: Dictionary, p: float = 1.0) -> String:
	var values: Array = row.get("values", [])
	if values.is_empty():
		return String(row.get("text", ""))
	var now: Array = []
	for v in values:
		now.append(int(v) if p >= 1.0 else roundi(float(v) * clampf(p, 0.0, 1.0)))
	return String(row["fmt"]) % now


#region 测试与结算屏读
## 每行 {"key", "label", "text"（到位的数）, "shown"}
func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in _rows.size():
		out.append({"key": _rows[i]["key"], "label": _rows[i]["label"], "text": text_at(_rows[i]), "shown": _shown(i)})
	return out


## 行名 → 到位的数（177 的 [method ResultScreen.numbers] 照旧读它）
func numbers() -> Dictionary:
	var out := {}
	for row in _rows:
		out[String(row["label"])] = text_at(row)
	return out


func is_revealed() -> bool:
	return _all


## 剩下的行全显、数字到位
func reveal_all() -> void:
	if _all:
		return
	_all = true
	_scroll = max_scroll()     # 作者 11-27：内容超出时最后停在底部（点一下跳过也一样）
	set_process(false)
	queue_redraw()
	revealed.emit()
#endregion


func _shown(i: int) -> bool:
	return _all or _t >= FIRST_DELAY + i * ROW_GAP


func _progress(i: int) -> float:
	return 1.0 if _all else clampf((_t - FIRST_DELAY - i * ROW_GAP) / ROLL_SEC, 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	follow_newest()
	queue_redraw()
	if _t >= FIRST_DELAY + (_rows.size() - 1) * ROW_GAP + ROLL_SEC:
		reveal_all()


## 点一下 / 按任意键：全显（这一下不再往下传 —— 不会顺手点到别的）；明细区上滚轮：翻行（逐行显出时滚轮也算「点一下」）
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var mb := event as InputEventMouseButton
	if _all:
		if mb != null and mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN) \
				and Rect2(Vector2.ZERO, Vector2(LEDGER_SIZE.x, ROWS_H)).has_point(get_local_mouse_position()):
			if scroll_by(-1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1):
				get_viewport().set_input_as_handled()
		return
	var hit := mb != null and mb.pressed \
		or event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo
	if hit:
		reveal_all()
		get_viewport().set_input_as_handled()


## 明细行（不含合计）有几行
func detail_count() -> int:
	return maxi(0, _rows.size() - 1)


## 逐行显出时跟着最新显出的那行往下翻（作者 11-27：每出一行新的就自动滚），全显之后玩家自己滚
func follow_newest() -> void:
	if _all:
		return
	for i in detail_count():
		if _shown(i):
			while _tops[i + 1] - _tops[_scroll] > ROWS_H:
				_scroll += 1


## 最多能往下翻几行
func max_scroll() -> int:
	var i := 0
	while i < detail_count() and _tops[-1] - _tops[i] > ROWS_H:
		i += 1
	return i


func scroll_rows() -> int:
	return _scroll


## 往下翻 [param d] 行（负数往上）；真翻动了返回 true
func scroll_by(d: int) -> bool:
	var to := clampi(_scroll + d, 0, max_scroll())
	if to == _scroll:
		return false
	_scroll = to
	queue_redraw()
	return true


func _draw() -> void:
	draw_style_box(UiTheme.art_box(ART), Rect2(Vector2.ZERO, LEDGER_SIZE))
	for i in _rows.size():
		if not _shown(i):
			continue
		var row := _rows[i]
		if row["total"]:
			_draw_total(row, _progress(i))
			continue
		var y := _tops[i] - _tops[_scroll]
		var h := HEAD_H if row["head"] else ROW_H
		if y >= 0.0 and y + h <= ROWS_H:
			_draw_row(row, PAD_Y + y, h, _progress(i))
	_draw_scrollbar()


func _draw_row(row: Dictionary, y: float, h: float, p: float) -> void:
	var values: Array = row["values"]
	var none: bool = not row["head"] and not row.has("first") and row["key"] != "map" and not row["rarity"] and values.all(func(v: int) -> bool: return v == 0)
	var base := y + h - 9.0
	draw_string(_bold_font if row["head"] else _body_font, Vector2(LABEL_X, base), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1,
		HEAD_PX if row["head"] else LABEL_PX, INK_DIM if none else INK_LABEL)
	var font := _bold_font if values.is_empty() else _num_font
	var px := HEAD_PX if row["head"] else (LABEL_PX if values.is_empty() else NUM_PX)
	_draw_right(font, NUMBER_RIGHT, base, text_at(row, p), px, INK_DIM if none else row["color"])
	if row.has("first"):
		_draw_right(font, FIRST_RIGHT, base, text_at(row["first"], p), px, row["color"])
	if row["head"]:
		draw_rect(Rect2(LABEL_X, y + h - 2.0, NUMBER_RIGHT - LABEL_X, 1.0), Color(INK_LABEL, 0.35))


func _draw_total(row: Dictionary, p: float) -> void:
	draw_rect(Rect2(LABEL_X, TOTAL_Y, NUMBER_RIGHT - LABEL_X, 2.0), Color(INK_LABEL, 0.6))
	var base := TOTAL_Y + 48.0
	draw_string(_bold_font, Vector2(LABEL_X, base - 3.0), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK_LABEL)
	var w := _draw_right(_num_font, NUMBER_RIGHT, base, text_at(row, p), 40, row["color"])
	if p >= 1.0:     # 数滚到位才写
		_draw_right(_body_font, NUMBER_RIGHT - w - MULT_GAP, base - 3.0, String(row["mult"]), MULT_PX, INK_DIM)


## 右对齐写一段，返回字宽
func _draw_right(font: Font, right: float, base: float, text: String, px: int, color: Color) -> float:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, Vector2(right - w, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	return w


## 放不下才画：一道浅槽 + 墨色滑块，滑块长短 = 露出的比例、位置 = 翻到哪
func _draw_scrollbar() -> void:
	if max_scroll() == 0:
		return
	draw_rect(Rect2(SCROLL_X, PAD_Y, SCROLL_W, ROWS_H), Color(INK_DIM, 0.25))
	var h := ROWS_H * ROWS_H / _tops[-1]
	draw_rect(Rect2(SCROLL_X, PAD_Y + (ROWS_H - h) * _scroll / max_scroll(), SCROLL_W, h), Color(INK_LABEL, 0.75))
