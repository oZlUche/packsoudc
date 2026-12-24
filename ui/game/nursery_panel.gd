## 342 B3：后勤「苗圃」页（[Nursery]）。作者 2026-11-21 19:07：每片地是一块棋盘，作物照形状一株一株摆进去 ——
## 占位排版（等 UI设计 的样张）：顶上一排片键（两片以上）；左边这一片地的棋盘（套框画格线），每株右下角写还差几局，熟了的描金边；
## 右边【收获】（这一片熟了的全收）；下面一排栏键（药材 / 主食 / 蔬菜 / 水果；食堂没开只有药材），一栏一排作物纸条。
## 种法：纸条上【种下】摆进第一个空处（作者 2026-11-27：去掉【选中】，点【种下】就种）；种不了的纸条上直接写原因。
## 作者 11-28：带【可播种】的种苗也能从右边仓库直接拖进地里，落在哪就种在哪（[method GameFlow.plant_dropped]）；种下的拿不出来
extends VBoxContainer

signal changed()
## 有话要说（收不了、种不了的原因；收了什么）：[param warn] = 是不是要紧的
signal said(text: String, warn: bool)

const CP := preload("res://ui/game/commission_panel.gd")
const INK := Color("2e2219")
const INK_DIM := Color("5a4a3a")
## 纸条上「种不了」的原因（深红墨）
const WHY_INK := Color("8a2f22")
## 背景上的浅字
const LIGHT := Color("f1e3c2")
const CELL := 64.0
const SLIP_W := 180.0
const SLIP_H := 250.0
const SLIP_COLS := 3
const ICON := 22.0
const RIPE := Color("e8c25a")
## FIELD-01：纸条的「摆件」这一栏
const GROUP_GEAR := &"gear"
const FEED_ICON := 34.0

var flow: GameFlow = null
## 整屏的拖拽层（[method setup] 给了才能往地里拖种苗）
var drag: DragLayer = null
## 看哪一片、纸条看哪一栏
var shown_plot := 0
var group: StringName = Nursery.GROUP_HERB
var field_view: InventoryView = null
var _body: VBoxContainer = null
var _overlay: Control = null
var _field_row: BoxContainer = null
var _slips: GridContainer = null
var _width_budget := 350.0
## FIELD-01：这次收获要不要堆肥 `{"give", "to"}`，空 = 不交
var compost := {}


func setup(p_flow: GameFlow, p_drag: DragLayer = null) -> void:
	flow = p_flow
	drag = p_drag
	if drag != null:
		var prev := drag.drop_filter     # 地里只收能种的种苗；别处照旧
		drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
			if FieldGear.is_gear(inst.def):
				return field_view != null and target == field_view.inventory     # 摆件只在这片地里挪
			if target != null and field_view != null and target == field_view.inventory:
				return Nursery.why_not_seed(flow.meta, inst.def) == ""
			return not prev.is_valid() or bool(prev.call(inst, target))
		drag.drag_finished.connect(_on_drag_finished)
	name = "NurseryPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var pad := UiTheme.margins(MarginContainer.new(), 16, 12, 16, 12)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pad)
	_body = UiTheme.vbox(14)
	_body.name = "Stage"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.set_tone(_body, UiTheme.TONE_DARK)
	pad.add_child(_body)
	_body.resized.connect(_adapt_width)
	refresh()


func refresh() -> void:
	if _body == null or flow == null or flow.meta == null:
		return
	if field_view != null and drag != null:
		drag.unregister_view(field_view)
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	field_view = null
	_overlay = null
	_field_row = null
	_slips = null
	var n := flow.meta.nursery
	shown_plot = clampi(shown_plot, 0, n.fields.size() - 1)
	if not groups().has(group):
		group = Nursery.GROUP_HERB
	if n.fields.size() > 1:
		_add_plot_tabs()     # 355：垦户社 50、100 声望各多一片
	_add_field(shown_plot)
	_add_slips(shown_plot)
	_adapt_width.call_deferred()


## 作物名（355：食材作物就叫收成的名字）
func crop_name(crop: StringName) -> String:
	var spec: Dictionary = Nursery.CROPS.get(crop, {})
	if spec.has("food") or StringName(spec.get("product", &"")) == crop:     # 种苗就是收成的（曼陀罗花）也叫收成的名字
		var d := _def(StringName(spec.get("product", &"")))
		return Names.of(d) if d != null else String(crop)
	return UiText.t("nursery.crop_" + String(crop))


## 一种作物的一行说明：种苗成本 → 收什么 × 几，几局（悬停字用）
func crop_text(crop: StringName) -> String:
	var spec: Dictionary = Nursery.CROPS.get(crop, {})
	var product := _def(StringName(spec.get("product", &"")))
	var seed_parts: Array[String] = []
	var seed_: Dictionary = spec.get("seed", {})
	for id in seed_:
		var d := _def(StringName(id))
		seed_parts.append("%s ×%d" % [Names.of(d) if d != null else String(id), int(seed_[id])])
	var cost := UiText.t("nursery.seed_free") if seed_parts.is_empty() else ", ".join(seed_parts)
	return UiText.t("nursery.crop_line") % [cost, Names.of(product) if product != null else "?", int(spec.get("yield", 1)), int(spec.get("runs", 0))]


## 355：纸条能看哪几栏：药材总有；灰灯食堂开了才有主食、蔬菜、水果
func groups() -> Array[StringName]:
	var out: Array[StringName] = [Nursery.GROUP_HERB]
	if flow != null and flow.meta != null and flow.meta.canteen_open():
		out.append_array(Nursery.GROUPS.filter(func(g: StringName) -> bool: return g != Nursery.GROUP_HERB))
	if flow != null and FieldGear.open(flow.meta):
		out.append(GROUP_GEAR)
	return out


func show_plot(i: int) -> void:
	shown_plot = i
	compost = {}
	refresh()


func show_group(g: StringName) -> void:
	group = g
	refresh()


func _def(id: StringName) -> ItemDef:
	return flow.items.get_def(id) if flow.items != null and id != &"" else null


func _item_icon(id: StringName, side: float) -> TextureRect:
	var r := TextureRect.new()
	var d := _def(id)
	r.texture = ShelfView.item_art(d) if d != null else null
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.tooltip_text = Names.of(d) if d != null else ""
	return r


func _tab(text: String, lit: bool, handler: Callable, node_name: String) -> Button:
	var b := UiTheme.make_stone_button(text, handler, false, Vector2(90, 40), 18)
	b.name = node_name
	b.toggle_mode = true
	b.set_pressed_no_signal(lit)
	return b


## 顶上一排片键（有熟了的写「可收获」）
func _add_plot_tabs() -> void:
	var row := UiTheme.hflow(8)
	row.name = "PlotTabs"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	_body.add_child(row)
	for k in flow.meta.nursery.fields.size():
		var idx := k
		var text := UiText.t("nursery.plot") % (k + 1)
		if flow.meta.nursery.is_ripe(k):
			text += " · " + UiText.t("nursery.ripe")
		row.add_child(_tab(text, k == shown_plot, func(): show_plot(idx), "Plot_%d" % k))


## 这一片地：棋盘（套框）+ 右边【收获】
func _add_field(i: int) -> void:
	var row := BoxContainer.new()
	row.vertical = true
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_field_row = row
	_body.add_child(row)
	var g := flow.meta.nursery.field(i)
	field_view = InventoryView.make(g, null)
	field_view.name = "FieldView"
	field_view.cell_px = CELL
	field_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	field_view.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(field_view)
	BoardFrame.wrap(field_view)     # 所有棋盘都画外框和格线
	if drag != null:
		drag.register_view(field_view)     # 作者 11-28：仓库里的种苗拖进来就种
	_overlay = Control.new()     # 还差几局、熟了的金边、悬停写名字
	_overlay.name = "Growth"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.draw.connect(_draw_growth)
	_overlay.gui_input.connect(_on_field_input)
	field_view.add_child(_overlay)
	var side := UiTheme.vbox(10)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(side)
	var ripe := flow.meta.nursery.ripe_units(i).size()
	var b := UiTheme.make_stone_button(UiText.t("nursery.harvest"), func(): harvest(i), true, Vector2(150, 44), 20)
	b.name = "Harvest_%d" % i
	b.disabled = not flow.meta.nursery.is_ripe(i)
	b.tooltip_text = UiText.t("nursery.ripe_n") % ripe if not b.disabled else UiText.t("nursery.why_unripe")
	side.add_child(b)
	_add_compost(side, i)
	_add_perks(side, i)
	if ripe > 0:
		var quote := Nursery.replant_quote(flow.meta, i, flow.items)
		var btn := UiTheme.make_stone_button(UiText.pick({"zh": "收获并复种", "en": "Harvest & replant"}), func():
			if shown_plot != i or not b.is_inside_tree():
				return
			_replant(i, quote), true, Vector2(190, 44), 17)
		btn.name = "Replant_%d" % i
		btn.disabled = quote["why"] != "" or not flow.writable()
		side.add_child(btn)
		var note := UiText.pick({"zh": "只读存档", "en": "Read-only save"})
		if flow.writable():
			if quote["why"] == "":
				note = UiText.pick({"zh": "留种 %d 件 · 净入库 %d 件\n额外收成另计", "en": "Keep %d · Store %d\nBonuses extra"}) % [quote.seeds, quote.net]
			else:
				note = UiText.t("nursery.why_" + String(quote.why))
		var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 10, 8, 10, 8)
		side.add_child(paper)
		var label := UiTheme.make_label(note, 15, INK)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.name = "ReplantQuote"
		paper.add_child(label)


## FACTION-03：留种、催熟、轮作的键（[NurseryPerks]），声望没到就不露
func _add_perks(side: Control, i: int) -> void:
	var n := flow.meta.nursery
	var row := UiTheme.hbox(6)
	row.name = "Perks"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if NurseryPerks.has(flow.meta, NurseryPerks.SEED_BOOK):
		var kept := _def(NurseryPerks.seed_id(n))
		if kept != null:
			var pic := _item_icon(kept.id, 36)
			pic.tooltip_text = UiText.t("perk.seed") % Names.of(kept)
			row.add_child(pic)
			row.add_child(_perk_key("release", UiText.t("perk.release"), false, false, "", i))
		else:
			row.add_child(_perk_key("keep", UiText.t("perk.keep"), NurseryPerks.keep_plot(n) == i, false, UiText.t("perk.keep_tip"), i))
	var bed := NurseryPerks.bed_plot(n)
	var busy := UiText.t("perk.busy") % (bed + 1) if bed >= 0 and bed != i else ""
	var last := _def(StringName((Nursery.CROPS.get(NurseryPerks.last_crop(n, i), {}) as Dictionary).get("product", &"")))
	if NurseryPerks.has(flow.meta, NurseryPerks.ROTATION) and last != null and n.is_empty(i):
		row.add_child(_perk_key("rotate", UiText.t("perk.rotate"), bed == i, busy != "", busy if busy != "" else UiText.t("perk.rotate_tip") % Names.of(last), i))
	elif NurseryPerks.swap_preview(flow.meta, i, flow.items) != &"":
		row.add_child(_perk_key("swap", UiText.t("perk.swap") % Names.of(last), NurseryPerks.swap_on(n), false, "", i))
	elif NurseryPerks.has(flow.meta, NurseryPerks.HASTEN) and not n.is_empty(i) and NurseryPerks.rotate_plot(n) != i:
		var done := NurseryPerks.hasten_plot(n) == i
		row.add_child(_perk_key("hasten", UiText.t("perk.hastened" if done else "perk.hasten"), done, not NurseryPerks.can_hasten(flow.meta, i),
			busy if busy != "" else UiText.t("perk.hasten_tip"), i))
	if row.get_child_count() > 0:
		side.add_child(row)
	else:
		row.free()


func _perk_key(act: String, text: String, lit: bool, off: bool, tip: String, i: int) -> Button:
	var b := _tab(text, lit, func():
		if not flow.nursery_perk(StringName(act), i) and act == "release":
			said.emit(UiText.t("nursery.why_full"), true)
		refresh()
		changed.emit(), "Perk_" + act)
	b.disabled = off
	b.tooltip_text = tip
	return b


## FIELD-01：熟了的作物挨着堆肥箱才有这一排。按下【堆肥】先替玩家选好（交最便宜的、多收最值钱的），两样都能改；再按一下不交
func _add_compost(side: Control, i: int) -> void:
	var to := FieldGear.compost_targets(flow.meta.nursery, i)
	var feed := FieldGear.compost_feed(flow.meta)
	if to.is_empty() or feed.is_empty():
		compost = {}
		return
	if not FieldGear.compost_ok(flow.meta, i, compost):
		compost = {}
	var key := _tab(UiText.t("gear.compost"), not compost.is_empty(), func():
		if not compost.is_empty():
			compost = {}
		else:
			to.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return ItemValue.of(a.def) > ItemValue.of(b.def))
			compost = {"give": feed[0].uid, "to": to[0].uid}
		refresh(), "Compost")
	key.tooltip_text = UiText.t("gear.field_compost_does")
	key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	side.add_child(key)
	if compost.is_empty():
		return
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 10, 8, 10, 8)
	paper.name = "CompostPaper"
	side.add_child(paper)
	var col := UiTheme.vbox(4)
	paper.add_child(col)
	_add_choices(col, "give", feed)
	_add_choices(col, "to", to)


## 一排图标里选一件；同一种只露一个
func _add_choices(col: Control, slot: String, from: Array[ItemInstance]) -> void:
	col.add_child(UiTheme.make_label(UiText.t("gear.compost_" + slot), 15, INK))
	var row := UiTheme.hflow(4)
	row.custom_minimum_size.x = 170.0
	col.add_child(row)
	var chosen: StringName = &""
	for it in from:
		if it.uid == int(compost[slot]):
			chosen = it.def.id
	var shown := {}
	for it in from:
		if shown.has(it.def.id):
			continue
		shown[it.def.id] = true
		var uid := it.uid
		var b := Button.new()
		b.name = "%s_%s" % [slot.capitalize(), it.def.id]
		b.icon = ShelfView.item_art(it.def)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(FEED_ICON, FEED_ICON)
		b.toggle_mode = true
		b.tooltip_text = Names.of(it.def)
		b.set_pressed_no_signal(it.def.id == chosen)
		b.pressed.connect(func():
			compost[slot] = uid
			refresh())
		b.draw.connect(func():
			if b.button_pressed:
				b.draw_rect(Rect2(Vector2.ZERO, b.size).grow(-1.5), RIPE, false, 3.0))
		row.add_child(b)


func _replant(i: int, quote: Dictionary) -> void:
	var got := flow.harvest_replant(i, quote, compost)
	compost = {}
	var why := String(got.why)
	var message := ""
	match why:
		"":
			message = UiText.pick({"zh": "入库共 %d 件（含额外 %d 件），留种 %d 件，复种 %d 株", "en": "Stored %d (including %d bonus), kept %d for seed, replanted %d"}) % [got["items"], got.bonus, got.seeds, got.plants]
		"save", "readonly":
			message = UiText.pick({"zh": "无法保存，作物仍在地里", "en": "Could not save. Crops remain in the field."})
		"stale":
			message = UiText.pick({"zh": "地块已变化，请重新查看", "en": "Field changed. Check the new harvest."})
		"seed":
			message = UiText.pick({"zh": "本批普通收成不够留种", "en": "Not enough regular produce for seed."})
		_:
			message = UiText.t("nursery.why_" + why)
	refresh()
	changed.emit()
	said.emit(message, why != "")


## 每株：没熟的压暗、右下角写还差几局；熟了的描金边
func _draw_growth() -> void:
	if field_view == null:
		return
	var n := flow.meta.nursery
	var font := ThemeDB.fallback_font
	for inst in field_view.inventory.items():
		var it := inst as ItemInstance
		var r := field_view.item_rect(it.uid)
		if FieldGear.is_gear(it.def):
			if int((n.gear.get(it.uid, {}) as Dictionary).get("honey", 0)) > 0:
				_overlay.draw_rect(r.grow(-2.0), RIPE, false, 3.0)
			continue
		if n.unit_ripe(it.uid):
			_overlay.draw_rect(r.grow(-2.0), RIPE, false, 3.0)
			continue
		_overlay.draw_rect(r.grow(-2.0), Color(0, 0, 0, 0.35), true)
		var t := str(FieldGear.waits(n, shown_plot, it.uid))
		var at := r.end - Vector2(14, 6)
		_overlay.draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.8))
		_overlay.draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, LIGHT)


## 悬停一株：名字、还差几局 / 可收获
func _overlay_tip(at: Vector2) -> String:
	var uid := field_view.uid_at_cell(field_view.cell_at_local(at))
	if uid == GridInventory.EMPTY_UID:
		return ""
	var n := flow.meta.nursery
	if n.gear.has(uid):
		return _gear_tip(uid)
	var crop := n.crop_of(uid)
	return crop_name(crop) + " · " + (UiText.t("nursery.ripe") if n.unit_ripe(uid) else UiText.t("nursery.left") % FieldGear.waits(n, shown_plot, uid) + (UiText.t("trade.grafted_plant") % TradeKits.GRAFT_CUT if n.growth[uid].has(TradeKits.GRAFTED) else ""))


func _on_field_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_overlay.tooltip_text = _overlay_tip((e as InputEventMouseMotion).position)
	elif e is InputEventMouseButton and e.pressed:
		var at := (e as InputEventMouseButton).position
		var uid := field_view.uid_at_cell(field_view.cell_at_local(at))
		if not flow.meta.nursery.gear.has(uid):
			return
		if e.button_index == MOUSE_BUTTON_LEFT and drag != null:
			field_view.grab_requested.emit(field_view, uid, at)     # 摆件拿起来挪
			_overlay.accept_event()
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			gear_act(&"stow", &"", uid)
			_overlay.accept_event()


## 摆着的摆件：名字、有什么用、蜂箱到哪了、怎么挪
func _gear_tip(uid: int) -> String:
	var n := flow.meta.nursery
	var state: Dictionary = n.gear[uid]
	var id := StringName(String(state["id"]))
	var lines := [Names.of(FieldGear.def(id)), _gear_does(id)]
	if id == FieldGear.HIVE:
		if int(state.get("honey", 0)) > 0:
			lines.append(UiText.t("gear.hive_ready") % [Names.of(_def(FieldGear.HONEY)), int(state["honey"])])
		if FieldGear.hive_kinds(n, shown_plot, uid) < FieldGear.HIVE_KINDS:
			lines.append(UiText.t("gear.hive_idle") % FieldGear.HIVE_KINDS)
		else:
			lines.append(UiText.t("gear.hive_left") % (FieldGear.HIVE_RUNS - int(state.get("run", 0))))
	lines.append(UiText.t("gear.move_tip"))
	return "\n".join(lines)


func _gear_does(id: StringName) -> String:
	var text := UiText.t("gear.%s_does" % id)
	match id:
		FieldGear.SCARECROW:
			return text % roundi(FieldGear.SCARE_CHANCE * 100.0)
		FieldGear.HIVE:
			return text % [FieldGear.HIVE_KINDS, FieldGear.HIVE_RUNS, Names.of(_def(FieldGear.HONEY))]
	return text


## 买、摆、收一件
func gear_act(act: StringName, id: StringName, uid: int = 0) -> String:
	var why := flow.field_gear(act, id, shown_plot, uid)
	if why != "":
		said.emit(UiText.t("nursery.why_" + why), true)
	refresh.call_deferred()
	changed.emit()
	return why


## 一张摆件纸条：样子、名字、有什么用、有几件、【价钱】【摆上】
func _gear_slip(id: StringName) -> Control:
	var n := flow.meta.nursery
	var d := FieldGear.def(id)
	var p := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 10, 20, 10, 8)
	UiTheme.set_tone(p, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	p.name = "Slip_" + String(id)
	p.custom_minimum_size = Vector2(SLIP_W, 0)
	var col := UiTheme.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(col)
	var art := ShelfView.item_art(d)
	if art != null:     # 图还没画的先不占地方
		var pic := TextureRect.new()
		pic.texture = art
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(56, 56)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(pic)
	for row in [[Names.of(d), 17, INK], [_gear_does(id), 14, INK_DIM], [UiText.t("gear.owned") % [FieldGear.owned(n, id), FieldGear.MAX_EACH], 14, INK]]:
		var l := UiTheme.make_label(row[0], row[1], row[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if row[1] == 17:
			l.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
		col.add_child(l)
	var keys := UiTheme.hbox(6)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	var why := FieldGear.why_not_buy(flow.meta, id)
	if why != FieldGear.WHY_MAX:
		var buy := UiTheme.make_stone_button(UiText.t("gear.price") % FieldGear.price(id), func(): gear_act(&"buy", id), true, Vector2(74, 34), 16)
		KeyWalk.risky(buy)
		buy.name = "Buy_" + String(id)
		buy.disabled = why != ""
		buy.tooltip_text = UiText.t("nursery.why_" + why) if why != "" else ""
		keys.add_child(buy)
	if FieldGear.shed_count(n, id) > 0:
		var put := UiTheme.make_stone_button(UiText.t("gear.put"), func(): gear_act(&"put", id), true, Vector2(74, 34), 16)
		put.name = "Put_" + String(id)
		keys.add_child(put)
	return CP._pinned(p, "pin_growers")


## 下面一排栏键 + 这一栏的纸条
func _add_slips(i: int) -> void:
	var gs := groups()
	if gs.size() > 1:
		var tabs := UiTheme.hflow(6)
		tabs.name = "GroupTabs"
		tabs.alignment = FlowContainer.ALIGNMENT_CENTER
		_body.add_child(tabs)
		for g in gs:
			var gg := g
			tabs.add_child(_tab(UiText.t("gear.tab" if g == GROUP_GEAR else "nursery.group_" + String(g)), g == group, func(): show_group(gg), "Group_" + String(g)))
	var grid := UiTheme.grid(1, 12)
	_slips = grid
	grid.name = "Slips"
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(grid)
	if group == GROUP_GEAR:
		for id in FieldGear.ORDER:
			grid.add_child(_gear_slip(id))
		return
	for c in Nursery.crops_in(group):
		grid.add_child(_slip(i, c))


## 一张作物纸条：收成图标、名字、种苗 → 收成 ×N、几局、偶尔多收什么、【种下】（种不了：键上面写原因）
func _slip(i: int, crop: StringName) -> Control:
	var spec: Dictionary = Nursery.CROPS.get(crop, {})
	var p := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 10, 8, 10, 8)
	UiTheme.set_tone(p, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	p.name = "Slip_" + String(crop)
	p.custom_minimum_size = Vector2(SLIP_W, SLIP_H)
	p.tooltip_text = crop_text(crop)
	var col := UiTheme.vbox(4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(col)
	var product := StringName(spec.get("product", &""))
	var pic := _item_icon(product, 56)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var title := UiTheme.make_label(crop_name(crop), 17, INK)
	title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var trade := UiTheme.hbox(4)     # 种苗 ×1 → 收成 ×N
	trade.alignment = BoxContainer.ALIGNMENT_CENTER
	var seed_: Dictionary = spec.get("seed", {})
	if seed_.is_empty():
		trade.add_child(CP.emblem(&"growers", ICON))
	else:
		for id in seed_:
			trade.add_child(_item_icon(StringName(id), ICON))
			trade.add_child(UiTheme.make_label("×%d" % int(seed_[id]), 15, INK))
	trade.add_child(UiTheme.make_label("→", 15, INK_DIM))
	trade.add_child(_item_icon(product, ICON))
	trade.add_child(UiTheme.make_label("×%d" % int(spec.get("yield", 1)), 15, INK))
	col.add_child(trade)
	var runs := UiTheme.hbox(4)
	runs.alignment = BoxContainer.ALIGNMENT_CENTER
	runs.add_child(CP._pic("hourglass", Vector2(14, 18)))
	runs.add_child(UiTheme.make_label(UiText.t("nursery.runs") % int(spec.get("runs", 0)), 15, INK))
	col.add_child(runs)
	var bonus: Dictionary = spec.get("bonus", {})
	if not bonus.is_empty():
		var bd := _def(StringName(bonus.get("id", &"")))
		var bl := UiTheme.make_label(UiText.t("nursery.bonus") % (Names.of(bd) if bd != null else "?"), 13, INK_DIM)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(bl)
	var why := Nursery.why_not_sow(flow.meta, i, crop, flow.items)
	if why != "":
		var wl := UiTheme.make_label(why_text(crop, why), 13, WHY_INK)
		wl.name = "Why_" + String(crop)
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(wl)
	var b := UiTheme.make_stone_button(UiText.t("nursery.sow"), func(): sow(i, crop), true, Vector2(120, 34), 16)
	b.name = "Sow_%d_%s" % [i, String(crop)]
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = why != ""
	if why != "":
		b.tooltip_text = why_text(crop, why)
	col.add_child(b)
	return CP._pinned(p, "pin_growers")


## 种不了的原因写给玩家看：缺种苗时点名缺哪样（「仓库里没有干草药束」）
func why_text(crop: StringName, why: String) -> String:
	if why == Nursery.WHY_SEED:
		var names: Array[String] = []
		var seed_: Dictionary = (Nursery.CROPS.get(crop, {}) as Dictionary).get("seed", {})
		for id in seed_:
			var d := _def(StringName(id))
			names.append(Names.of(d) if d != null else String(id))
		return UiText.t("nursery.why_seed_named") % "、".join(names)
	return UiText.t("nursery.why_" + why)


## 拖完一下：落进地里的种苗就地种下
func _on_drag_finished(uid: int, _dropped: bool) -> void:
	if flow == null or flow.meta == null:
		return
	if flow.meta.nursery.gear.has(uid):
		flow.save_meta()     # 摆件换了位置
	elif flow.plant_dropped() == 0:
		return
	refresh.call_deferred()
	changed.emit()


## 【种下】：摆进第一个空处
func sow(i: int, crop: StringName) -> String:
	var why := flow.sow_crop(i, crop)
	if why != "":
		said.emit(UiText.t("nursery.why_" + why), true)
	refresh()
	changed.emit()
	return why


func harvest(i: int) -> Dictionary:
	var got := flow.harvest_crop(i, compost)
	compost = {}
	if String(got["why"]) != "":
		said.emit(UiText.t("nursery.why_" + String(got["why"])), true)
	var told: Array[String] = []
	for k in [["swapped", "perk.said_swap"], ["kept", "perk.said_kept"]]:
		if got.has(k[0]):
			told.append(UiText.t(k[1]) % Names.of(_def(StringName(got[k[0]]))))
	if not told.is_empty():
		said.emit(UiText.t("preview.sep").join(told), false)
	refresh()
	changed.emit()
	return got


## 不重建棋盘即可响应窗口/字号变化，拖放注册和当前选择保持不变。
func _adapt_width() -> void:
	if _body == null:
		return
	var available := maxf(0.0, _width_budget - 32.0)
	if _field_row != null and is_instance_valid(_field_row):
		var field_width: float = field_view.get_parent().get_combined_minimum_size().x
		var side_width: float = (_field_row.get_child(1) as Control).get_combined_minimum_size().x
		_field_row.vertical = available < field_width + side_width + _field_row.get_theme_constant("separation")
	if _slips != null and is_instance_valid(_slips):
		_slips.columns = clampi(int((available + 12.0) / (SLIP_W + 12.0)), 1, SLIP_COLS)


func fit_width(width: float) -> void:
	_width_budget = width
	_adapt_width()
