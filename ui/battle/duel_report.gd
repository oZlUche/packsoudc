## 战后战报（作者 2026-12-25）：打完了，两边的明细从中间一栏背后拉开，盖住各自的棋盘；中间的伤害统计让位给一句评价，战记照旧。
## 明细分三页（作者 2027-01-02）：伤害、恢复、效果，选项卡切，两边一起换；曲线三页都在。
## 名牌一直露着。时间轴一往回走就收起来，露出棋盘。数从 [FightRecap] 来，和伤害统计、「看看这一场」同一本账
class_name DuelReport
extends Control

signal toggled(open: bool)

## 从中间拉到两边要多久（秒）
const GROW := 0.42
const PAD := 14
const NUM_SIZE := 24
const SAY_SIZE := 18
const ROW_SIZE := 16
const SMALL_SIZE := 14
const ICON := 30.0
const SMALL_ICON := 20.0
const BAD := Color("ff8f7a")
## 数字列的宽：伤害、占比、出手、等耐力
const COLS: Array[float] = [56.0, 66.0, 48.0, 92.0]
const CURVE_H := 84.0
const TABS: Array[String] = ["report.damage", "report.heals", "report.gifts"]
const TAB_SIZE := Vector2(92, 34)

var view: BattleView = null
var recap: FightRecap = null
var is_open := false
## 中间一栏让位的那块（伤害统计）和那句评价（没有话或开关关着是 null）
var _meter: Control = null
var _verdict: PanelContainer = null
## 两边各一个裁切框，明细在里面滑
var _clips: Array[Control] = []
var _details: Array[Control] = []
var _tween: Tween = null
## 现在看第几页（[constant TABS]）；每边的三颗键和三页
var tab := 0
var _keys: Array[Array] = [[], []]
var _pages: Array[Array] = [[], []]


## [param names] = 两边的道具 uid → 名字；[param say] 摆不摆那句评价
static func make(p_view: BattleView, result: BattleResult, names: Array, meter: Control, say: bool) -> DuelReport:
	var r := DuelReport.new()
	r.name = "DuelReport"
	r.view = p_view
	r.recap = FightRecap.of(result)
	r._meter = meter
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.visible = false
	r.z_index = 5     # 盖住棋盘上的图标和飘着的字
	p_view.add_child(r)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in 2:
		var clip := Control.new()
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(clip)
		r._clips.append(clip)
		var page := r._detail(side, names[side])
		clip.add_child(page)
		r._details.append(page)
	r.show_tab(0)
	var text := FightVerdict.of(r.recap, names[0]) if say else ""
	if text != "":
		r._verdict = _panel()
		r._verdict.name = "Verdict"
		r._verdict.visible = false
		var line := UiTheme.make_wrapped(text, SAY_SIZE, DamageMeterWindow.INK_LIGHT, 100.0)
		UiTheme.fixed_color(line, DamageMeterWindow.INK_LIGHT)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var room := Control.new()     # 高按中间一栏的宽先算好：折行还没排时不把铜面板撑高
		var font := line.get_theme_font("font")
		var px := line.get_theme_font_size("font_size")
		var lines := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, maxf(100.0, p_view.mid_width() - 2.0 * PAD - 4.0), px).y
		lines += (roundf(lines / font.get_height(px)) - 1.0) * line.get_theme_constant("line_spacing")     # 量字不带行距，不补末行会被切掉一截
		room.custom_minimum_size.y = maxf(2.0 * font.get_height(px), lines + 4.0)
		room.clip_contents = true
		room.add_child(line)
		line.set_anchors_preset(Control.PRESET_FULL_RECT)
		r._verdict.add_child(room)
		p_view.add_mid(r._verdict)
		r._verdict.size_flags_vertical = Control.SIZE_FILL
	p_view.resized.connect(r._place)
	return r


## 那句评价（没有 = 空）
func verdict_text() -> String:
	return (_verdict.get_child(0).get_child(0) as Label).text if _verdict != null else ""


## [param side] 那一边的明细（测试看）
func detail(side: int) -> Control:
	return _details[side]


## 翻到第 [param to] 页，两边一起
func show_tab(to: int) -> void:
	tab = to
	for side in 2:
		for i in TABS.size():
			(_pages[side][i] as Control).visible = i == to
			(_keys[side][i] as Button).theme_type_variation = UiTheme.BUTTON_STONE_PRIMARY if i == to else UiTheme.BUTTON_STONE


func open(animate: bool = true) -> void:
	if is_open:
		return
	is_open = true
	visible = true
	_swap_mid(true)
	_place()
	if _tween != null:
		_tween.kill()
	if animate:
		_slide(0.0)
		_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_slide, 0.0, 1.0, GROW)
	toggled.emit(true)


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	if _tween != null:
		_tween.kill()
	_swap_mid(false)
	toggled.emit(false)


## 回放不在末尾了（重播、拖时间轴）：收起来露出棋盘
func _process(_delta: float) -> void:
	if is_open and view.now() < StatMath.to_float(recap.duration):
		close()


func _swap_mid(on: bool) -> void:
	if _meter != null:
		_meter.visible = not on
	if _verdict != null:
		_verdict.visible = on
	view.log_box().visible = on or view.log_open


func _place() -> void:
	if not is_open:
		return
	for side in 2:
		var r := view.under_plate(side)
		_clips[side].position = r.position
		_clips[side].size = r.size
		_details[side].position = Vector2.ZERO
		_details[side].size = r.size


## 0 = 整块藏在中间一栏背后，1 = 摊开
func _slide(t: float) -> void:
	for side in 2:
		_details[side].position.x = _clips[side].size.x * (1.0 - t) * (1.0 if side == 0 else -1.0)


static func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	UiTheme.panel_margins(p, UiTheme.PANEL_TOOLTIP, PAD, 10, PAD, 10)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


static func _label(text: String, font_size: int, ink: Color, width: float = 0.0) -> Label:
	var l := UiTheme.make_label(text, font_size, ink)
	UiTheme.fixed_color(l, ink)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if width > 0.0:
		l.custom_minimum_size.x = width * UiTheme.sz(font_size) / float(font_size)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _detail(side: int, names: Dictionary) -> PanelContainer:
	var page := _panel()
	page.name = "Detail%d" % side
	var col := UiTheme.vbox(8)
	page.add_child(col)
	var keys := UiTheme.hbox(6)
	col.add_child(keys)
	for i in TABS.size():
		var key := UiTheme.make_stone_button(UiText.t(TABS[i]), show_tab.bind(i), false, TAB_SIZE, ROW_SIZE)
		keys.add_child(key)
		_keys[side].append(key)
	var given := SupportMeter.of(recap.result, side, names)
	for body: VBoxContainer in [_damage_page(side, names), _heal_page(side, given), _gift_page(side, given)]:
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(body)
		_pages[side].append(body)
	if recap.has_pool(BattleStats.RES_HP):
		var curve := PoolCurve.new()
		curve.recap = recap
		curve.side = side
		curve.custom_minimum_size.y = CURVE_H
		col.add_child(curve)
	return page


func _damage_page(side: int, names: Dictionary) -> VBoxContainer:
	var page := UiTheme.vbox(8)
	var dealt := recap.meter(side, recap.duration)
	var top := recap.heaviest(recap.duration, side)
	page.add_child(_sums([["report.dealt", _num(dealt.total)], ["report.dps", "%.1f" % dealt.dps()],
		["report.heaviest", _num(int(top[2])) if not top.is_empty() else "0"], _left(side)]))
	page.add_child(_head("", ["report.damage", "report.share", "report.shots", "report.wait"]))
	var list := _list(page, "Rows")
	var rows := recap.rows(side, names)
	for row in rows:
		list.add_child(_row(side, row, float(rows[0]["amount"])))
	return page


func _heal_page(side: int, given: SupportMeter) -> VBoxContainer:
	var page := UiTheme.vbox(8)
	page.add_child(_sums([["report.healed", _num(given.healed)], ["report.dps", "%.1f" % (StatMath.to_float(given.healed) / maxf(1.0, StatMath.to_float(recap.duration)))],
		["report.best_heal", _num(given.best)], _left(side)]))
	page.add_child(_head("", ["report.heals", "report.share", "report.times"]))
	var list := _list(page, "HealRows")
	var rows := given.heal_rows()
	for row in rows:
		list.add_child(_bar_row(_face(side, int(row["uid"])), row["name"], [_num(row["amount"]), "%.1f%%" % row["percent"], _times(row)],
			float(row["amount"]) / maxf(1.0, rows[0]["amount"]), UiPalette.HEAL))
	return page


## 给对手、给自己各一段；一种效果一行，底下小字是谁给了几层
func _gift_page(side: int, given: SupportMeter) -> VBoxContainer:
	var page := UiTheme.vbox(8)
	var list := _list(page, "GiftRows")
	for foe: bool in [true, false]:
		var rows := given.gift_rows(foe)
		if rows.is_empty():
			continue
		list.add_child(_head(UiText.t("report.to_foe" if foe else "report.to_self"), ["report.stacks", "report.times"]))
		for row in rows:
			var def: BuffDef = recap.result.buffs.get(StringName(row["id"]), null)
			var bad: bool = def.is_debuff if def != null else (row["id"] == CombatantPanel.AXIS_PREFIX + StatAxes.DAMAGE_TAKEN) == (row["stacks"] > 0)
			var ink := EffectIcons.tint_of(row["id"], def, 1 if bad else 2)     # 和效果栏一个色
			var cell := _bar_row(EffectIcons.of(row["id"], row["stacks"]), row["name"], [str(absi(row["stacks"])), _times(row)],
				absf(row["stacks"]) / absf(rows[0]["stacks"]), ink)
			(cell.get_child(0).get_child(0) as TextureRect).modulate = ink
			list.add_child(cell)
			for from: Dictionary in row["from"]:
				var line := _line(_face(side, int(from["uid"])), from["name"], [str(absi(from["stacks"])), _times(from)], SMALL_SIZE, DamageMeterWindow.INK_DIM)
				var inset := UiTheme.hbox(0)
				inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var indent := Control.new()
				indent.custom_minimum_size.x = ICON
				indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
				inset.add_child(indent)
				line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				inset.add_child(line)
				cell.add_child(inset)
	return page


func _left(side: int) -> Array:
	return ["report.left", str(maxi(0, roundi(recap.pool_at(side, BattleStats.RES_HP, recap.duration).x)))]


static func _times(row: Dictionary) -> String:
	return str(row["times"]) if int(row["times"]) > 0 else "—"


## 顶上一排大数：[[标题键, 数]…]
func _sums(sums: Array) -> HBoxContainer:
	var line := UiTheme.hbox(8)
	for sum: Array in sums:
		var box := UiTheme.vbox(0)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(_label(UiText.t(sum[0]), SMALL_SIZE, DamageMeterWindow.INK_DIM))
		box.add_child(_label(sum[1], NUM_SIZE, DamageMeterWindow.GOLD))
		line.add_child(box)
	return line


func _head(title: String, cols: Array) -> HBoxContainer:
	var head := UiTheme.hbox(8)
	head.add_child(_name_cell(title))
	for i in cols.size():
		head.add_child(_label(UiText.t(cols[i]), SMALL_SIZE, DamageMeterWindow.INK_DIM, COLS[i]))
	return head


func _list(page: VBoxContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var list := UiTheme.vbox(6)
	list.name = title
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list


## 图、名字、几列数
func _line(tex: Texture2D, title: String, nums: Array, font_size: int, ink: Color) -> HBoxContainer:
	var line := UiTheme.hbox(8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2.ONE * (ICON if font_size == ROW_SIZE else SMALL_ICON)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture = tex
	line.add_child(pic)
	line.add_child(_name_cell(title, font_size, ink))
	for i in nums.size():
		line.add_child(_label(nums[i], font_size, ink if i == 0 else DamageMeterWindow.INK_DIM, COLS[i]))
	return line


func _bar_row(tex: Texture2D, title: String, nums: Array, ratio: float, ink: Color) -> VBoxContainer:
	var cell := UiTheme.vbox(2)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(_line(tex, title, nums, ROW_SIZE, DamageMeterWindow.INK_LIGHT))
	var bar := DamageMeterWindow.Bar.new()
	bar.ratio = ratio
	bar.segments = [[1.0, ink]]
	cell.add_child(bar)
	return cell


static func _num(fixed: int) -> String:
	return str(roundi(StatMath.to_float(fixed)))


func _name_cell(text: String, font_size: int = ROW_SIZE, ink: Color = DamageMeterWindow.INK_LIGHT) -> Label:
	var l := _label(text, font_size, ink)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


func _row(side: int, row: Dictionary, most: float) -> Control:
	var cell := UiTheme.vbox(2)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var item := int(row["uid"]) != 0
	var wait := float(row["wait"])
	var known := recap.has(FightRecap.WAIT)
	var line := _line(_face(side, int(row["uid"])), row["name"], [_num(row["amount"]), "%.1f%%" % row["percent"]], ROW_SIZE, DamageMeterWindow.INK_LIGHT)
	cell.add_child(line)
	line.add_child(_label(str(row["shots"]) if item else "—", ROW_SIZE, DamageMeterWindow.INK_LIGHT, COLS[2]))
	line.add_child(_label("%.1f" % wait if item and known and wait >= 0.05 else "—", ROW_SIZE, BAD if wait >= FightVerdict.WAITED else DamageMeterWindow.INK_DIM, COLS[3]))
	var bar := DamageMeterWindow.Bar.new()
	bar.ratio = float(row["amount"]) / maxf(1.0, most)
	bar.segments = DamageMeterWindow.bar_segments(row["types"])
	cell.add_child(bar)
	return cell


## 那件东西的图；不在棋盘上、没有图的空着
func _face(side: int, uid: int) -> Texture2D:
	var board := view.board_view(side)
	if uid == 0 or board == null or board.inventory == null or not board.inventory.has_item(uid):
		return null
	return ItemPainter.art_of(board.inventory.get_item(uid).def)


## 这一边整场的生命（红）和耐力（黄），高低 = 当前 / 上限
class PoolCurve:
	extends Control
	const BACK := Color(0, 0, 0, 0.35)
	const INK := {BattleStats.RES_STAMINA: Color("d9a13a"), BattleStats.RES_HP: Color("e0574a")}
	var recap: FightRecap = null
	var side := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), BACK)
		for key: StringName in INK:
			var pts := PackedVector2Array()
			var y := 0.0
			for row: Array in recap.curve(side, key):
				var x := size.x * float(row[0]) / float(maxi(1, recap.duration))
				if not pts.is_empty():
					pts.append(Vector2(x, y))
				y = lerpf(size.y - 3.0, 3.0, clampf(float(row[1]) / maxf(1.0, float(row[2])), 0.0, 1.0))
				pts.append(Vector2(x, y))
			pts.append(Vector2(size.x, y))
			if pts.size() >= 2:
				draw_polyline(pts, INK[key], 2.0, true)
