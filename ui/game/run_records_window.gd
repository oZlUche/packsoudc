## 图书馆 · 出征记录（图书馆稿 #records）：左边最近 20 局，从新到旧一局一条，星 = 收藏（收藏的不删，最多 19）；
## 右边是点着的那一局：战斗 / 探索 / 得分三块数、带出的道具、本局选牌。调试模式下多一行地图种子，旁边「复制」
class_name RunRecordsWindow
extends VBoxContainer

const LIST_W := 460.0
const TILE := Vector2(118, 124)
const ROW_H := 62.0
const PACK_H := 250.0
const STAR_W := 52.0
const FONT_SIZE := 20
const WIN := UiPalette.GOOD
const LOSS := UiPalette.HP

var flow: GameFlow = null
var font: Font = null
var _head: HeaderTag = null
var _list: VBoxContainer = null
var _stars: Array[Button] = []
var _rows: Array[Button] = []
## 正在看的那一局（-1 = 一局也没有）
var _detail := -1
var _detail_text: Array[String] = []
var _copy_btn: Button = null
## 右边那一页
var _page: VBoxContainer = null
var _item_tip: HoverTip = null


func setup(p_flow: GameFlow, p_font: Font) -> void:
	flow = p_flow
	font = p_font
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visibility_changed.connect(_hide_item_tip)
	show_list()


func history() -> Array[Dictionary]:
	return flow.meta.history


## 左边一列、右边一页；翻到时停在最新一局
func show_list() -> void:
	_clear()
	var m := flow.meta
	_head = HeaderTag.new(UiText.t("records.count") % [m.history.size(), MetaState.HISTORY_MAX, m.pinned_count(), MetaState.PIN_MAX])
	add_child(_head)
	var cols := UiTheme.hbox(14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cols)
	var side := StoneKit.frame(14)
	side.custom_minimum_size.x = LIST_W
	cols.add_child(side)
	var scroll := UiTheme.vscroll()
	side.add_child(scroll)
	_list = UiTheme.vbox(4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	if m.history.is_empty():
		_list.add_child(UiTheme.make_wrapped(UiText.t("records.empty_help"), 20, UiPalette.FG, 400))
	for i in m.history.size():
		var line := UiTheme.hbox(6)
		_list.add_child(line)
		var star := UiTheme.make_stone_button("", toggle_pin.bind(i), false, Vector2(STAR_W, ROW_H), FONT_SIZE)
		star.toggle_mode = true
		star.tooltip_text = UiText.t("records.pin_tip")
		line.add_child(star)
		_stars.append(star)
		var all := _columns(m.history[i])
		var row := entry_of(all, show_detail.bind(i))
		row.name = "Run%d" % i
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(row)
		var mark := ColorRect.new()
		mark.color = _outcome_color(m.history[i])
		mark.custom_minimum_size.x = 5
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(mark)
		_rows.append(row)
	_page = UiTheme.vbox(12)
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(_page)
	_item_tip = HoverTip.new()
	_item_tip.top_level = true
	add_child(_item_tip)
	_sync_stars()
	if not m.history.is_empty():
		show_detail(0)


func _sync_stars() -> void:
	for i in _stars.size():
		var on := bool(flow.meta.history[i].get("pinned", false))
		_stars[i].set_pressed_no_signal(on)
		_stars[i].text = "★" if on else ""


## 点星：收藏 / 取消；收藏满了说一声，星不亮
func toggle_pin(i: int) -> bool:
	var on := not bool(flow.meta.history[i].get("pinned", false))
	var ok := flow.meta.pin_run(i, on)
	if not ok and on:
		_head.text = UiText.t("records.pinned_full") % MetaState.PIN_MAX
	else:
		_head.text = UiText.t("records.count") % [flow.meta.history.size(), MetaState.HISTORY_MAX, flow.meta.pinned_count(), MetaState.PIN_MAX]
	_sync_stars()
	return ok


func head_text() -> String:
	return _head.text if _head != null else ""


func row_count() -> int:
	return _rows.size()


func row_columns(i: int) -> Array:
	return _columns(flow.meta.history[i])


## 一局的几栏：第几局 · 时间 · 章节 · 角色 · 结局 · 分（269；老记录「—」）
func _columns(h: Dictionary) -> Array:
	return [UiText.t("records.run_no") % int(h.get("run_no", 0)), _when(h), _where(h), _who(h), _outcome(h),
		UiText.t("records.col_score") % str(int(h["score"])) if h.has("score") else UiText.t("records.no_score")]     # 游戏测试 v4.86：老行只写「—」


## 左边那一条：第几局、结局，底下是分和时间；字长了折行，不缩字号
static func entry_of(cols: Array, handler: Callable) -> Button:
	var row := UiTheme.make_stone_button("%s · %s\n%s · %s" % [cols[0], cols[4], cols[5], cols[1]], handler, false, Vector2(0, ROW_H), 17)
	row.toggle_mode = true
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return row


func _outcome_color(h: Dictionary) -> Color:
	return WIN if String(h.get("outcome", "")) == "extracted" else LOSS


#region 详情
func show_detail(i: int) -> void:
	_hide_item_tip()
	_detail = i
	_detail_text.clear()
	_copy_btn = null
	for k in _rows.size():
		_rows[k].set_pressed_no_signal(k == i)
	UiTheme.clear_children(_page)
	var h: Dictionary = flow.meta.history[i]
	_page.add_child(HeaderTag.new("%s · %s · %s · %s" % [UiText.t("records.run_no") % int(h.get("run_no", 0)), _where(h), _who(h), _outcome(h)]))
	var sums := UiTheme.hbox(12)
	_page.add_child(sums)
	var p: Dictionary = h.get("score_parts", {}) if h.get("score_parts", {}) is Dictionary else {}
	_block(sums, "records.detail_fights", [["records.won", h.get("battles_won", 0)], ["records.lost", h.get("battles_lost", 0)], ["records.elites", h.get("elite_won", 0)], ["records.cores", h.get("boss_won", 0)]])
	_block(sums, "records.explore", [["records.steps", h.get("steps", 0)], ["records.places", h.get("visited", 0)], ["records.searches", h.get("searches", 0)], ["records.crafts", h.get("crafts", 0)]])
	var scored := h.has("score")
	var part := func(key: String) -> Variant: return p.get(key, 0) if scored else null
	_block(sums, "records.score", [["records.total", h.get("score")], ["records.loot", part.call("loot")], ["records.battle", part.call("battle")], ["records.explore", part.call("explore")]])
	var low := UiTheme.hbox(12)
	low.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(low)
	_pack(low, h)
	_loot(low, h)
	_picks(low, h)
	if debug_shown():
		var dev := UiTheme.hbox(12)
		_page.add_child(dev)
		var seed_rows := LedgerRows.new()
		dev.add_child(seed_rows)
		_add(seed_rows, "records.seed", UiText.t("records.seed_v") % [int(h.get("seed", 0)), " / ".join([String(h.get("chapter", "")), String(h.get("scale", ""))].filter(func(s: String) -> bool: return s != ""))])     # 261 前的局没记规模：不留半截「/」
		_copy_btn = UiTheme.make_stone_button(UiText.t("records.copy_seed"), func(): DisplayServer.clipboard_set(str(int(h.get("seed", 0)))), false, Vector2.ZERO, FONT_SIZE)
		dev.add_child(_copy_btn)


## 一块数：标题 + 几行（值空 = 那时没记）
func _block(into: Control, title: String, rows: Array) -> void:
	var slate := StoneKit.slate(18)
	slate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(slate)
	var col := UiTheme.vbox(6)
	slate.add_child(col)
	col.add_child(StoneKit.head(UiText.t(title)))
	_detail_text.append(UiText.t(title))
	for r: Array in rows:
		var value := UiText.t("records.no_score") if r[1] == null else str(int(r[1]))
		col.add_child(StoneKit.row(UiText.t(r[0]), value))
		_detail_text.append(UiText.t(r[0]) + " " + value)


## 出发时的背包（点开看大图），底下是打出伤害最多的几件；没记的老局不摆这一块
func _pack(into: Control, h: Dictionary) -> void:
	var hits: Array = h.get("dmg", [])
	var packed := h.get("depart", null) is Dictionary
	if not packed and hits.is_empty():
		return
	var box := StoneKit.frame(16)
	box.name = "Pack"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(box)
	var col := UiTheme.vbox(8)
	box.add_child(col)
	if packed:
		var board := DepartPack.board_of(h["depart"], flow.items)
		var pic := DepartPack.make(board)
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		var key := UiTheme.make_stone_button("", func(): _open_pack(h, board), false, Vector2(0, PACK_H))
		key.name = "Depart"
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key.tooltip_text = UiText.t("records.pack")
		key.add_child(pic)
		col.add_child(key)
	if hits.is_empty():
		return
	var top := LedgerRows.new()
	top.font_size = 18
	for hit: Array in hits:
		var def := flow.items.get_def(StringName(String(hit[0])))
		if def != null:
			top.add_row(Names.of(def), str(int(hit[1])))
	_detail_text.append(UiText.t("records.damage"))
	col.add_child(StoneKit.tag(UiText.t("records.damage"), 16))
	var scroll := UiTheme.vscroll()
	col.add_child(scroll)
	scroll.add_child(top)


func _open_pack(h: Dictionary, board: GridInventory) -> void:
	var host: Node = self
	while host.get_parent() is Control and not host is GameScreen:
		host = host.get_parent()
	preload("res://ui/game/gallery_sheet.gd").open(host as Control, "%s · %s" % [UiText.t("records.run_no") % int(h.get("run_no", 0)), _where(h)], DepartPack.big(board))


## 带出的道具：一样一格，右上角写件数；底下一行合计和托付
func _loot(into: Control, h: Dictionary) -> void:
	var items: Array = h.get("items", [])
	var box := StoneKit.frame(16)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_stretch_ratio = 1.3
	into.add_child(box)
	var col := UiTheme.vbox(10)
	box.add_child(col)
	var sums := LedgerRows.new()
	sums.font_size = 18
	col.add_child(sums)
	_add(sums, "records.detail_out", UiText.t("records.detail_out_v") % [items.size(), int(h.get("value", 0)), int(h.get("balance", 0))])
	if int(h.get("safe", 0)) > 0:
		_add(sums, "records.detail_safe", UiText.t("records.detail_safe_v") % [int(h.get("safe", 0)), int(h.get("safe_value", 0))])
	var scroll := UiTheme.vscroll()
	col.add_child(scroll)
	scroll.get_v_scroll_bar().value_changed.connect(func(_v: float): _hide_item_tip())
	var strip := UiTheme.hflow(8)
	strip.name = "Loot"
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(strip)
	var per := {}
	for raw in items:
		per[String(raw)] = int(per.get(String(raw), 0)) + 1
	for id: String in per:
		var def := flow.items.get_def(StringName(id)) if flow.items != null else null
		if def == null:
			strip.add_child(UiTheme.make_wrapped(UiText.t("records.missing_item") % id, 18, UiPalette.FG, 130))
			continue
		var tile := CodexTile.new(def, true, per[id] if int(per[id]) > 1 else 0, font)
		tile.name_size = 14
		tile.custom_minimum_size = TILE
		tile.focus_mode = Control.FOCUS_ALL
		strip.add_child(tile)
		tile.hovered.connect(_show_item)
		tile.unhovered.connect(func(_t: CodexTile): _hide_item_tip())
		tile.pressed.connect(_show_item)
		tile.focus_entered.connect(func(): _show_item(tile))
		tile.focus_exited.connect(_hide_item_tip)


## 本局选牌：图标、牌名、张数，停上去看效果；信仰那位神和局内等级写在顶上。记牌之前的老局只有信仰
func _picks(into: Control, h: Dictionary) -> void:
	var box := StoneKit.frame(16)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(box)
	var col := UiTheme.vbox(8)
	box.add_child(col)
	var top := LedgerRows.new()
	top.font_size = 18
	col.add_child(top)
	_add(top, "records.picks", UiText.t("records.level") % int(h["level"]) if h.has("level") else UiText.t("records.no_score"))
	_add(top, "records.detail_faith", _faith(h))
	var scroll := UiTheme.vscroll()
	col.add_child(scroll)
	var list := UiTheme.vbox(6)
	list.name = "Picks"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for c: Dictionary in h.get("cards", []):
		var id := StringName(String(c.get("id", "")))
		var def := flow.buff_defs.get(id, null) as RunBuffDef
		if def == null:
			continue
		var plate := StoneKit.strip([12, 6, 14, 6])
		plate.mouse_filter = Control.MOUSE_FILTER_STOP
		plate.tooltip_text = GodCardTile.text_of(flow, id)
		list.add_child(plate)
		var line := UiTheme.hbox(10)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(line)
		var icon := TextureRect.new()
		icon.texture = LevelPickPanel.icon_of_def(def)
		var god := LevelRules.load_rules().god_of(id)
		icon.modulate = UiTheme.INK if icon.texture != null else Color.WHITE
		if icon.texture == null and god != &"" and UiTheme.has_art("faith/" + String(god)):
			icon.texture = UiTheme.art_cached("faith/" + String(god))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(32, 32)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		var name_ := UiTheme.make_label(Names.of(def), 18, UiTheme.STONE_INK)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_)
		if int(c.get("count", 1)) > 1:
			line.add_child(UiTheme.make_label("×%d" % int(c["count"]), 18, UiTheme.STONE_INK))


## 调试模式（导出包里永远关）才写种子
func debug_shown() -> bool:
	return flow.settings != null and flow.settings.debug_on()


func detail_index() -> int:
	return _detail


## 详情页写了些什么（测试看「种子」有没有）
func detail_text() -> String:
	return "\n".join(_detail_text)


func _add(rows: LedgerRows, key: String, value: String) -> void:
	rows.add_row(UiText.t(key), value)
	_detail_text.append(UiText.t(key) + " " + value)


func _faith(h: Dictionary) -> String:
	var top: Dictionary = h.get("faith", {})
	if top.is_empty():
		return UiText.t("records.none")
	var fid := StringName(String(top.get("id", "")))
	var fd: FaithDef = flow.faith_defs.get(fid, null) if flow.faith_defs != null else null
	return UiText.t("records.detail_faith_v") % [Names.of(fd) if fd != null else String(fid), int(top.get("power", 0))]
#endregion


func _when(h: Dictionary) -> String:
	var t := int(h.get("ended_at", 0))
	if t <= 0:
		return "——"
	var d := Time.get_datetime_dict_from_unix_time(t + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%02d-%02d %02d:%02d" % [int(d["month"]), int(d["day"]), int(d["hour"]), int(d["minute"])]


func _where(h: Dictionary) -> String:
	var parts: Array[String] = []
	var ch := flow.chapter_of(StringName(String(h.get("chapter", ""))))
	parts.append(Names.of(ch) if ch != null else String(h.get("chapter", "")))
	var scale_ := String(h.get("scale", ""))
	if scale_ != "":
		parts.append(UiText.t("records.scale_" + scale_) if UiText.TEXT.has("records.scale_" + scale_) else scale_)
	if h.has("pact_points"):
		parts.append(UiText.t("records.pact_points") % int(h["pact_points"]))     # 466：新战绩写点数，旧战绩保留原名
	else:
		var diff := flow.difficulty_of(StringName(String(h.get("difficulty", ""))))
		if diff != null:
			parts.append(Names.of(diff))
	return " · ".join(parts)


func _who(h: Dictionary) -> String:
	var who := flow.character_of(StringName(String(h.get("character", ""))))
	return Names.of(who) if who != null else "——"


func _outcome(h: Dictionary) -> String:
	if String(h.get("outcome", "")) == "extracted":
		return UiText.t("records.outcome_extracted")
	var why := String(h.get("reason", ""))
	return UiText.t("records.outcome_defeated") + ((" · " + UiText.t("records.reason_" + why)) if UiText.TEXT.has("records.reason_" + why) else "")


func _clear() -> void:
	_hide_item_tip()
	_item_tip = null
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_stars.clear()
	_rows.clear()
	_head = null
	_copy_btn = null
	_page = null
	_detail = -1


func _show_item(tile: CodexTile) -> void:
	if _item_tip != null and is_instance_valid(tile):
		_item_tip.hide_tip()
		var rect := tile.get_global_rect()
		_item_tip.show_kind(tile.def, rect.end, rect, true)


func _hide_item_tip() -> void:
	if _item_tip != null and is_instance_valid(_item_tip):
		_item_tip.hide_tip()
