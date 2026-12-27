## 342 B3：「苗圃」页（[Nursery]）。作者 2026-11-21 19:07：每片地是一块棋盘，作物照形状一株一株摆进去。
## 苗圃稿（docs/plans/2026-12-21-navigation/nursery.html，作者 12-21）：左田右表，仓库不露。
## [codeblock]
## 左：浅石框 —— 上面片键（两片以上，写这一片熟了几株；在地里滚滚轮也换片）；中间这一片地的棋盘，熟的描金边、没熟的右下角写还差几局；
##     下面堆肥和垦户社的手艺（有才摆），最底：空余几格｜【收获本片】【全部收获】【收获并复种】
## 右：浅石框 —— 栏键（药材 / 木料 / 主食 / 蔬菜 / 水果 / 摆件；食堂没开只有药材、木料），一栏一张表：
##     作物｜种子（要种子的才写有几颗）｜种苗钱｜占格｜成熟｜每株收成｜【种下】【种满】；种不了的名字下面写原因
## [/codeblock]
## 种法：【种下】摆进第一个空处（作者 2026-11-27），【种满】一直种到摆不下、没种子或付不起；也能从表里拖作物图标进地里，落在哪就种在哪
## （[method GameFlow.plant_dropped]），松手没落进地里就当没种。种下的拿不出来
extends VBoxContainer

signal changed()
## 有话要说（收不了、种不了的原因；收了什么）：[param warn] = 是不是要紧的
signal said(text: String, warn: bool)

const INK := Color("2e2219")
## 没熟的那几株上写的字
const LIGHT := Color("f1e3c2")
## 深石板上「种不了」的原因、库存不够
const LACK_INK := Color("ff8a70")
const CELL := 70.0
## [member _hand] 的盘编号
const HAND_ID := 119
## 16:10 这样偏方的窗口：地里的格子小一圈，右边的表才放得下
const CELL_NARROW := 62.0
const NARROW := 1700.0
## 表里各列的宽（作物那列占满）：种苗库存、种苗钱、占格、成熟、每株收成、键
const COL_SEED := 84.0
const COL_SIZE := 72.0
const COL_RUNS := 72.0
const COL_YIELD := 112.0
const COL_FEE := 64.0
## 名称那列至少多宽：再长就折行，不把别的列挤出屏（16:10 只剩这么多）
const COL_NAME := 110.0
const COL_GAP := 8
const COL_KEY := 118.0
## 【种下】【种满】各多宽
const SOW_W := 78.0
const ROW_H := 74.0
const ICON := 48.0
const FONT := 18
## 地里「还差几局」的字：一格的作物也写得下
const LEFT_FONT := 15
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
var _overlay: Control = null
## 从表里拿起来的那一株暂放在这（[method grab_seed]），松手没种成就清掉
var _hand := GridInventory.new(Vector2i(4, 4), HAND_ID, false)
var _narrow := false
var _left: VBoxContainer = null     # 左框：片键、地、手艺、收获
var _head: HBoxContainer = null     # 右框顶上一排：栏键、种到第几片
var _table: VBoxContainer = null
var _scroll: ScrollContainer = null
## FIELD-01：这次收获要不要堆肥 `{"give", "to"}`，空 = 不交
var compost := {}


func setup(p_flow: GameFlow, p_drag: DragLayer = null) -> void:
	flow = p_flow
	drag = p_drag
	if drag != null:
		var prev := drag.drop_filter     # 地里只收种得了的；别处照旧
		drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
			if FieldGear.is_gear(inst.def):
				return field_view != null and target == field_view.inventory     # 摆件只在这片地里挪
			if target != null and field_view != null and target == field_view.inventory:
				return Nursery.why_not_plant(flow.meta, inst.def) == ""
			if Nursery.is_ghost(inst):
				return false     # 手上这一株只能进地里
			return not prev.is_valid() or bool(prev.call(inst, target))
		drag.drag_finished.connect(_on_drag_finished)
	name = "NurseryPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UiTheme.hbox(14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	var field_box := StoneKit.frame(20)
	field_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(field_box)
	_left = UiTheme.vbox(12)
	field_box.add_child(_left)
	var list_box := StoneKit.frame(20)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(list_box)
	var col := UiTheme.vbox(12)
	list_box.add_child(col)
	_head = UiTheme.hbox(8)
	col.add_child(_head)
	var slate := StoneKit.slate(14)
	slate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(slate)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	slate.add_child(_scroll)
	_table = UiTheme.vbox(4)
	_table.name = "Slips"
	_table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_table)
	refresh()
	resized.connect(func() -> void:     # 换了窗口比例
		if _narrow != _is_narrow():
			refresh.call_deferred())


func _is_narrow() -> bool:
	return is_inside_tree() and get_viewport_rect().size.x < NARROW


## 右边那张表滚到哪了（[MetaScreen] 离开再回来要还原）
func list_scroll() -> ScrollContainer:
	return _scroll


func refresh() -> void:
	if _left == null or flow == null or flow.meta == null:
		return
	if field_view != null and drag != null:
		drag.unregister_view(field_view)
	for box: Control in [_left, _head, _table]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	field_view = null
	_overlay = null
	_narrow = _is_narrow()
	var n := flow.meta.nursery
	shown_plot = clampi(shown_plot, 0, n.fields.size() - 1)
	if not groups().has(group):
		group = Nursery.GROUP_HERB
	if n.fields.size() > 1:
		_add_plot_tabs()     # 355：垦户社 50、100 声望各多一片
	_add_field(shown_plot)
	_add_head(shown_plot)
	_add_table(shown_plot)


## 作物名（355：食材作物就叫收成的名字）
func crop_name(crop: StringName) -> String:
	var spec: Dictionary = Nursery.CROPS.get(crop, {})
	if spec.has("food") or StringName(spec.get("product", &"")) == crop:     # 种苗就是收成的（曼陀罗花）也叫收成的名字
		var d := _def(StringName(spec.get("product", &"")))
		return Names.of(d) if d != null else String(crop)
	return UiText.t("nursery.crop_" + String(crop))


## 一种作物的一行说明：要的种子 → 收什么 × 几，几局（悬停字用）
func crop_text(crop: StringName) -> String:
	var spec: Dictionary = Nursery.CROPS.get(crop, {})
	var product := _def(StringName(spec.get("product", &"")))
	var line := UiText.t("nursery.crop_line") % [Names.of(product) if product != null else "?", int(spec.get("yield", 1)), int(spec.get("runs", 0))]
	var seed_ := _def(Nursery.seed_of(crop))
	return line if seed_ == null else "%s ×1 → %s" % [Names.of(seed_), line]


## 355：纸条能看哪几栏：药材、木料总有；灰灯食堂开了才有主食、蔬菜、水果
func groups() -> Array[StringName]:
	var out: Array[StringName] = [Nursery.GROUP_HERB, Nursery.GROUP_WOOD]
	if flow != null and flow.meta != null and flow.meta.canteen_open():
		out.append_array(Nursery.GROUPS.filter(func(g: StringName) -> bool: return not out.has(g)))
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
	var b := UiTheme.make_stone_button(text, handler, false, Vector2(90, 44), FONT)
	b.name = node_name
	b.toggle_mode = true
	b.set_pressed_no_signal(lit)
	return b


## 顶上一排片键：有熟了的写几株
func _add_plot_tabs() -> void:
	var row := UiTheme.hbox(8)
	row.name = "PlotTabs"
	_left.add_child(row)
	for k in flow.meta.nursery.fields.size():
		var idx := k
		var ripe := flow.meta.nursery.ripe_units(k).size()
		var b := _tab(UiText.t("nursery.plot") % (k + 1) + ("　●%d" % ripe if ripe > 0 else ""), k == shown_plot, func(): show_plot(idx), "Plot_%d" % k)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = UiText.t("nursery.ripe_n") % ripe if ripe > 0 else ""
		KeyWalk.aside(b)
		row.add_child(b)


## 这一片地：棋盘（套框），下面手艺和收获
func _add_field(i: int) -> void:
	var g := flow.meta.nursery.field(i)
	var mid := CenterContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.add_child(mid)
	field_view = InventoryView.make(g, null)
	field_view.name = "FieldView"
	field_view.cell_px = CELL_NARROW if _narrow else CELL
	mid.add_child(field_view)
	BoardFrame.wrap(field_view)     # 所有棋盘都画外框和格线
	if drag != null:
		drag.register_view(field_view)     # 作者 11-28：拖进来就种
	_overlay = Control.new()     # 还差几局、熟了的金边、悬停写名字
	_overlay.name = "Growth"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.draw.connect(_draw_growth)
	_overlay.gui_input.connect(_on_field_input)
	field_view.add_child(_overlay)
	_add_compost(_left, i)
	_add_perks(_left, i)
	_add_harvest(i)


## 最底一排：空余几格，收获的几颗键
func _add_harvest(i: int) -> void:
	var n := flow.meta.nursery
	var ripe := n.ripe_units(i).size()
	var taken := 0
	for inst in n.field(i).items():
		taken += (inst as ItemInstance).def.cell_count()
	var info := UiTheme.hbox(12)
	_left.add_child(info)
	var room := UiTheme.make_label(UiText.t("nursery.free_cells") % [Nursery.FIELD.x * Nursery.FIELD.y - taken, Nursery.FIELD.x * Nursery.FIELD.y], 16, INK)
	room.name = "FreeCells"
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(room)
	var keys := UiTheme.hbox(10)
	_left.add_child(keys)
	var b := UiTheme.make_stone_button(UiText.t("nursery.harvest_plot") % ripe if ripe > 0 else UiText.t("nursery.harvest"), func(): harvest(i), true, Vector2(150, 52), FONT)
	b.name = "Harvest_%d" % i
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not n.is_ripe(i)
	b.tooltip_text = UiText.t("nursery.why_unripe") if b.disabled else ""
	keys.add_child(b)
	KeyWalk.home(b)
	var all := range(n.fields.size()).reduce(func(sum: int, k: int) -> int: return sum + n.ripe_units(k).size(), 0) as int
	if all > ripe:     # 别的片也有熟的才摆
		var every := UiTheme.make_stone_button(UiText.t("nursery.harvest_all") % all, func(): harvest_all(), false, Vector2(150, 52), FONT)
		every.name = "HarvestAll"
		every.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		keys.add_child(every)
	if ripe == 0:
		return
	var quote := Nursery.replant_quote(flow.meta, i, flow.items)
	var btn := UiTheme.make_stone_button(UiText.pick({"zh": "收获并复种", "en": "Harvest & replant"}), func():
		if shown_plot != i or not b.is_inside_tree():
			return
		_replant(i, quote), true, Vector2(170, 52), FONT)
	btn.name = "Replant_%d" % i
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.disabled = quote["why"] != "" or not flow.writable()
	keys.add_child(btn)
	var note := UiText.pick({"zh": "只读存档", "en": "Read-only save"})
	if flow.writable():
		if quote["why"] == "":
			note = UiText.pick({"zh": "复种：入库 %d 件", "en": "Replant: store %d"}) % quote.net
			if int(quote["seeds"]) > 0:
				note += UiText.pick({"zh": "，用种子 %d 颗", "en": ", use %d seeds"}) % quote.seeds
		else:
			note = why_text(quote.get("crop", &""), String(quote.why))
	var label := UiTheme.make_label(note, 16, INK)
	label.name = "ReplantQuote"
	info.add_child(label)
	if int(quote.get("fee", 0)) > 0:
		info.add_child(CoinLabel.make(int(quote["fee"]), 16, INK))


## FACTION-03：留种、催熟、轮作的键（[NurseryPerks]），声望没到就不露
func _add_perks(side: Control, i: int) -> void:
	var n := flow.meta.nursery
	var row := UiTheme.hbox(6)
	row.name = "Perks"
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
	var line := UiTheme.hbox(12)
	side.add_child(line)
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(key)
	if compost.is_empty():
		return
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 10, 8, 10, 8)
	paper.name = "CompostPaper"
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(paper)
	var col := UiTheme.vbox(4)
	paper.add_child(col)
	_add_choices(col, "give", feed)
	_add_choices(col, "to", to)


## 一排图标里选一件；同一种只露一个
func _add_choices(col: Control, slot: String, from: Array[ItemInstance]) -> void:
	var line := UiTheme.hbox(8)
	col.add_child(line)
	line.add_child(UiTheme.make_label(UiText.t("gear.compost_" + slot), 15, INK))
	var row := UiTheme.hflow(4)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(row)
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
			AudioHub.play(&"nursery.harvest")
			message = UiText.pick({"zh": "入库共 %d 件（含额外 %d 件），复种 %d 株", "en": "Stored %d (including %d bonus), replanted %d"}) % [got["items"], got.bonus, got.plants]
		"save", "readonly":
			message = UiText.pick({"zh": "无法保存，作物仍在地里", "en": "Could not save. Crops remain in the field."})
		"stale":
			message = UiText.pick({"zh": "地块已变化，请重新查看", "en": "Field changed. Check the new harvest."})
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
	var font := _overlay.get_theme_font("font", "Label")
	for inst in field_view.inventory.items():
		var it := inst as ItemInstance
		var r := field_view.item_rect(it.uid)
		if FieldGear.is_gear(it.def):
			if int((n.gear.get(it.uid, {}) as Dictionary).get("honey", 0)) > 0:
				_overlay.draw_rect(r.grow(-2.0), RIPE, false, 3.0)
			continue
		if n.unit_ripe(it.uid):
			_overlay.draw_rect(r.grow(-2.0), Color(RIPE, 0.16), true)
			_overlay.draw_rect(r.grow(-2.0), RIPE, false, 4.0)
			continue
		_overlay.draw_rect(r.grow(-2.0), Color(0, 0, 0, 0.3), true)
		var t := UiText.t("nursery.runs") % FieldGear.waits(n, shown_plot, it.uid)
		var wide := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, LEFT_FONT).x
		var plate := Rect2(r.end - Vector2(wide + 14.0, 27.0), Vector2(wide + 10.0, 23.0))
		_overlay.draw_rect(plate, Color(0.1, 0.09, 0.08, 0.85), true)
		_overlay.draw_string(font, plate.position + Vector2(5.0, 17.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, LEFT_FONT, LIGHT)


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
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:     # 在地里滚滚轮换片
			var next := shown_plot + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			if next >= 0 and next < flow.meta.nursery.fields.size():
				show_plot.call_deferred(next)
			_overlay.accept_event()
			return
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


## 右框顶上一排：栏键，几片地时右边写种到第几片
func _add_head(i: int) -> void:
	var gs := groups()
	if gs.size() > 1:
		var tabs := UiTheme.hbox(8)
		tabs.name = "GroupTabs"
		_head.add_child(tabs)
		for g in gs:
			var gg := g
			var b := _tab(UiText.t("gear.tab" if g == GROUP_GEAR else "nursery.group_" + String(g)), g == group, func(): show_group(gg), "Group_" + String(g))
			KeyWalk.aside(b)
			tabs.add_child(b)
	if flow.meta.nursery.fields.size() > 1 and group != GROUP_GEAR:
		var to := UiTheme.make_label(UiText.t("nursery.sow_to") % (i + 1), 16, INK)
		to.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		to.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_head.add_child(to)


## 这一栏的表
func _add_table(i: int) -> void:
	if group == GROUP_GEAR:
		for id in FieldGear.ORDER:
			_table.add_child(_gear_row(id))
		return
	var head := UiTheme.hbox(COL_GAP)
	_table.add_child(head)
	head.add_child(_cell(UiText.t("nursery.col_crop"), 16, StoneKit.BRASS, 0.0))
	head.add_child(_cell(UiText.t("nursery.col_seed"), 16, StoneKit.BRASS, COL_SEED))
	head.add_child(_blank(COL_FEE))     # 金币图标自己说明白
	for pair in [["nursery.col_size", COL_SIZE], ["nursery.col_runs", COL_RUNS], ["nursery.col_yield", COL_YIELD]]:
		head.add_child(_cell(UiText.t(pair[0]), 16, StoneKit.BRASS, pair[1]))
	head.add_child(_blank(SOW_W))
	head.add_child(_blank(SOW_W))
	for c in Nursery.crops_in(group):
		_table.add_child(_crop_row(i, c))


## 表里一行的底：上沿一道细线
func _row(row_name: String) -> HBoxContainer:
	var row := UiTheme.hbox(COL_GAP)
	row.name = row_name
	row.custom_minimum_size.y = ROW_H
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.draw.connect(func(): row.draw_line(Vector2(0, -2), Vector2(row.size.x, -2), StoneKit.RULE, 1.0))
	return row


## 表里一格：[param w] = 0 是名称（占满），别的居中
func _cell(text: String, font: int, ink: Color, w: float) -> Label:
	var l := UiTheme.fixed_color(UiTheme.make_label(text, font, ink), ink)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if w > 0.0:
		l.custom_minimum_size.x = w
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _blank(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = w
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 名字，下面一行小字（[param sub] 空 = 没有）；放不下的折行
func _title(text: String, sub: String, sub_ink: Color, sub_name: String) -> VBoxContainer:
	var col := UiTheme.vbox(2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.custom_minimum_size.x = COL_NAME
	var title := _cell(text, FONT, StoneKit.TEXT, 0.0)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	if sub != "":
		var l := _cell(sub, 15, sub_ink, 0.0)
		l.name = sub_name
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
	return col


## 一件摆件：样子、名字、有什么用、有几件、【价钱】【摆上】
func _gear_row(id: StringName) -> Control:
	var n := flow.meta.nursery
	var d := FieldGear.def(id)
	var row := _row("Slip_" + String(id))
	var pic := _item_icon(id, ICON)
	pic.texture = ShelfView.item_art(d)
	pic.visible = pic.texture != null     # 图还没画的先不占地方
	row.add_child(pic)
	row.add_child(_title(Names.of(d), _gear_does(id), StoneKit.DIM, "Does"))
	row.add_child(_cell(UiText.t("gear.owned") % [FieldGear.owned(n, id), FieldGear.MAX_EACH], 16, StoneKit.TEXT, COL_SEED))
	var why := FieldGear.why_not_buy(flow.meta, id)
	if why != FieldGear.WHY_MAX:
		var buy := UiTheme.make_stone_button(UiText.t("gear.price") % FieldGear.price(id), func(): gear_act(&"buy", id), true, Vector2(COL_KEY, 42), 16)
		KeyWalk.risky(buy)
		buy.name = "Buy_" + String(id)
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy.disabled = why != ""
		buy.tooltip_text = UiText.t("nursery.why_" + why) if why != "" else ""
		row.add_child(buy)
	else:
		row.add_child(_blank(COL_KEY))
	if FieldGear.shed_count(n, id) > 0:
		var put := UiTheme.make_stone_button(UiText.t("gear.put"), func(): gear_act(&"put", id), false, Vector2(COL_KEY, 42), 16)
		put.name = "Put_" + String(id)
		put.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(put)
	else:
		row.add_child(_blank(COL_KEY))
	return row


## 一种作物一行：图标（种得了就能拖进地里）和名字、种子几颗、占格、几局、收几件（偶尔多收的画在旁边）、【种下】
func _crop_row(i: int, crop: StringName) -> Control:
	var spec: Dictionary = Nursery.CROPS.get(crop, {})
	var row := _row("Slip_" + String(crop))
	row.tooltip_text = crop_text(crop)
	var product := _def(StringName(spec.get("product", &"")))
	var why := Nursery.why_not_sow(flow.meta, i, crop, flow.items)
	# 左侧显示投入的种子，收成栏保留作物图。免种子的作物沿用原图。
	var seed_id := Nursery.seed_of(crop)
	var pic := _item_icon(seed_id if seed_id != &"" else StringName(spec.get("product", &"")), ICON)
	if pic.texture == null and product != null:
		pic.texture = ShelfView.item_art(product)
	pic.name = "Seed_" + String(crop)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_STOP
	if why == "" or why == Nursery.WHY_ROOM:
		pic.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pic.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				grab_seed(crop)
				pic.accept_event())
	row.add_child(pic)
	# 地里摆不下是看得见的，只写在【种下】的悬停里
	row.add_child(_title(crop_name(crop), why_text(crop, why) if why != "" and why != Nursery.WHY_ROOM else "", LACK_INK, "Why_" + String(crop)))
	if Nursery.is_free(crop):
		row.add_child(_blank(COL_SEED))
		var fee := CoinLabel.make(Nursery.fee(crop), 16, StoneKit.TEXT)
		fee.name = "Fee"
		fee.short = flow.meta.funds < Nursery.fee(crop)
		fee.custom_minimum_size.x = COL_FEE
		row.add_child(fee)
	else:
		var stock := Nursery.seed_picks(flow.meta, crop).size() + int(NurseryPerks.seed_for(flow.meta.nursery, crop))
		var seeds := _cell(str(stock), FONT, LACK_INK if stock == 0 else StoneKit.TEXT, COL_SEED)
		seeds.name = "Seeds"
		row.add_child(seeds)
		row.add_child(_blank(COL_FEE))
	var shape := ShapePic.new()
	shape.cells = product.cells_rotated(0) if product != null else ([] as Array[Vector2i])
	shape.custom_minimum_size = Vector2(COL_SIZE, ROW_H)
	row.add_child(shape)
	row.add_child(_cell(UiText.t("nursery.runs") % int(spec.get("runs", 0)), FONT, StoneKit.TEXT, COL_RUNS))
	var got := UiTheme.hbox(4)
	got.custom_minimum_size.x = COL_YIELD
	got.alignment = BoxContainer.ALIGNMENT_CENTER
	got.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(got)
	if product != null:
		var out := _item_icon(product.id, 30)
		out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		got.add_child(out)
	var count := _cell("×%d" % int(spec.get("yield", 1)), FONT, StoneKit.TEXT, 1.0)
	got.add_child(count)
	var bonus := _def(StringName((spec.get("bonus", {}) as Dictionary).get("id", &"")))
	if bonus != null:
		var more := _item_icon(bonus.id, 26)
		more.name = "Bonus"
		more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		more.modulate.a = 0.75
		more.tooltip_text = UiText.t("nursery.bonus") % Names.of(bonus)
		got.add_child(more)
	var b := UiTheme.make_stone_button(UiText.t("nursery.sow"), func(): sow(i, crop), false, Vector2(SOW_W, 42), 16)
	b.name = "Sow_%d_%s" % [i, String(crop)]
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = why != ""
	b.tooltip_text = why_text(crop, why) if why != "" else ""
	row.add_child(b)
	var fill := UiTheme.make_stone_button(UiText.t("nursery.fill"), func(): sow_fill(i, crop), false, Vector2(SOW_W, 42), 16)
	fill.name = "Fill_%d_%s" % [i, String(crop)]
	fill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fill.disabled = why != ""
	fill.tooltip_text = b.tooltip_text
	row.add_child(fill)
	return row


## 从表里拿起一株：落进地里才付钱、扣种子，没落进去就当没种
func grab_seed(crop: StringName) -> bool:
	if drag == null or drag.is_dragging() or not flow.writable() or Nursery.why_not_grow(flow.meta, crop) != "" or Nursery.why_not_pay(flow.meta, crop) != "":
		return false
	_hand.clear()
	drag.grab_free(Nursery.ghost(flow.meta, crop, flow.items), _hand, Vector2i.ZERO, 0, Vector2i.ZERO)
	return true


## 占格：照形状画几个小方格
class ShapePic extends Control:
	const SIDE := 16.0
	var cells: Array[Vector2i] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var box := Vector2i.ZERO
		for c in cells:
			box = box.max(c + Vector2i.ONE)
		var from := ((size - Vector2(box) * SIDE) / 2.0).floor()
		for c in cells:
			var r := Rect2(from + Vector2(c) * SIDE, Vector2(SIDE, SIDE)).grow(-1.0)
			draw_rect(r, Color(StoneKit.TEXT, 0.22), true)
			draw_rect(r, StoneKit.TEXT, false, 1.0)


## 种不了的原因写给玩家看：缺种子时点名缺哪样（「仓库里没有曼陀罗种子」）
func why_text(crop: StringName, why: String) -> String:
	var seed_ := _def(Nursery.seed_of(crop))
	if why == Nursery.WHY_SEED and seed_ != null:
		return UiText.t("nursery.why_seed_named") % Names.of(seed_)
	return UiText.t("nursery.why_" + why)


## 拖完一下：落进地里的就地种下
func _on_drag_finished(uid: int, _dropped: bool) -> void:
	_hand.clear()
	if flow == null or flow.meta == null:
		return
	if flow.meta.nursery.gear.has(uid):
		flow.save_meta()     # 摆件换了位置
	elif flow.plant_dropped() == 0:
		return
	else:
		AudioHub.play(&"nursery.sow")
	refresh.call_deferred()
	changed.emit()


## 【种下】：摆进第一个空处
func sow(i: int, crop: StringName) -> String:
	var why := flow.sow_crop(i, crop)
	if why == "":
		AudioHub.play(&"nursery.sow")
	else:
		said.emit(UiText.t("nursery.why_" + why), true)
	refresh()
	changed.emit()
	return why


## 【种满】：这一种在这一片一直种下去
func sow_fill(i: int, crop: StringName) -> int:
	var n := flow.sow_fill(i, crop)
	if n > 0:
		AudioHub.play(&"nursery.sow")
	refresh()
	changed.emit()
	return n


## 每一片熟了的都收；仓库放不下的留在地里
func harvest_all() -> void:
	for i in flow.meta.nursery.fields.size():
		if flow.meta.nursery.is_ripe(i):
			if String(harvest(i)["why"]) != "":
				return


func harvest(i: int) -> Dictionary:
	var got := flow.harvest_crop(i, compost)
	if got["why"] == "":
		AudioHub.play(&"nursery.harvest")
	compost = {}
	if String(got["why"]) != "":
		said.emit(UiText.t("nursery.why_" + String(got["why"])), true)
	elif int(got.get("left", 0)) > 0:
		said.emit(UiText.t("nursery.why_full"), true)     # 收了一部分，放不下的还在地里
	var told: Array[String] = []
	for k in [["swapped", "perk.said_swap"], ["kept", "perk.said_kept"]]:
		if got.has(k[0]):
			told.append(UiText.t(k[1]) % Names.of(_def(StringName(got[k[0]]))))
	if not told.is_empty():
		said.emit(UiText.t("preview.sep").join(told), false)
	refresh()
	changed.emit()
	return got
