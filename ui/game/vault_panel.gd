## VAULT-01：后勤「收藏家宝库」页（[code]core/meta/collector_vault.gd[/code]）。
## 顶上一张纸：累计、可看货几次、再看几次必有红色，右边【看货】【连看十次】；没定去处的闭展先二选一；
## 开出来的一批一行一行摆着，每行三件挑一件，挑了就进仓库，那一行收走。
extends VBoxContainer

signal changed()
signal said(text: String, warn: bool)

const Vault := preload("res://core/meta/collector_vault.gd")
const ServicePages := preload("res://ui/game/service_pages.gd")
const INK := Color("2e2219")
const INK_RED := Color("8a2f22")
const RED_PAPER := Color(1.0, 0.78, 0.7)
const LOT_W := 230.0
const ICON := 76.0

var flow: GameFlow = null
var tip: HoverTip = null
var _body: VBoxContainer = null
## VAULT-02 委托寻珍：选着的大类、细类
var kind := ""
var sub: StringName = &""


func setup(p_flow: GameFlow, p_tip: HoverTip) -> void:
	flow = p_flow
	tip = p_tip
	name = "VaultPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := UiTheme.vscroll()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var pad := UiTheme.margins(MarginContainer.new(), 16, 12, 16, 12)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pad)
	_body = UiTheme.vbox(14)
	_body.name = "Stage"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(_body)
	refresh()


func refresh() -> void:
	if _body == null or flow == null or flow.meta == null:
		return
	if tip != null:
		tip.hide_tip()
	UiTheme.clear_children(_body)
	var v := flow.meta.vault
	_body.add_child(_head())
	if not v.closings.is_empty():
		var p := _paper("Closing")
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		p.add_child(closing_box(v, choose, INK, 280.0))
		_body.add_child(p)
	elif v.rows.is_empty():
		var p := _seek_paper()
		if p != null:
			_body.add_child(p)
	for i in v.rows.size():
		_body.add_child(_row(i))


static func _paper(p_name: String) -> PanelContainer:
	var p := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 44, 14, 44, 14)     # 两边是毛边，字离远些
	UiTheme.set_tone(p, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	p.name = p_name
	return p


func _head() -> Control:
	var v := flow.meta.vault
	var p := _paper("Head")
	var row := UiTheme.hbox(24)
	p.add_child(row)
	var col := UiTheme.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var title := UiTheme.make_label(UiText.t("vault.title"), 28, INK)
	title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	col.add_child(title)
	var line := UiTheme.make_label(UiText.t("vault.progress") % [v.value, v.per_chance] + "    " + UiText.t("vault.chances") % v.chances, 20, INK)
	line.name = "Progress"
	col.add_child(line)
	var left := Vault.PITY - v.dry + 1
	var odds := UiTheme.make_label(UiText.t("vault.odds_next") if left <= 1 else UiText.t("vault.odds") % [Vault.RED_PERCENT, left], 17, INK)
	odds.name = "Odds"
	col.add_child(odds)
	var why := v.why_not(flow.items)
	if why != "":
		var note := UiTheme.make_label(UiText.t("vault.why_" + why), 17, INK_RED)
		note.name = "Why"
		col.add_child(note)
	for pair in [["OpenOne", "vault.open_one", 1], ["OpenTen", "vault.open_ten", Vault.BATCH]]:
		var times: int = pair[2]
		var b := UiTheme.make_stone_button(UiText.t(pair[1]), open_times.bind(times), true, Vector2(150, 48), 20)
		KeyWalk.risky(b)
		b.name = pair[0]
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var no := v.why_not(flow.items, times)
		b.disabled = no != ""
		b.tooltip_text = UiText.t("vault.why_" + no) if no != "" else ""
		row.add_child(b)
	return p


## 一笔闭展的两条去路：各写到手的东西。结算页和宝库页共用
static func closing_box(v: Vault, on_choose: Callable, ink: Color, width: float) -> VBoxContainer:
	var c: Dictionary = v.closings[0]
	var kept := v.preview(int(c["total"]))
	var col := UiTheme.vbox(8)
	col.name = "ClosingBox"
	col.add_child(UiTheme.make_wrapped(UiText.t("vault.closing") % int(c["total"]), 18, ink, width))
	for pair in [[Vault.PATH_VAULT, "vault.keep", UiText.t("vault.keep_gain") % [int(kept["chances"]), int(kept["left"])]],
			[Vault.PATH_AUCTION, "vault.sell", UiText.t("vault.sell_gain") % int(c["auction"])]]:
		var b := UiTheme.make_stone_button(UiText.t(pair[1]), on_choose.bind(String(pair[0])), true, Vector2(width, 44), 20)
		KeyWalk.risky(b)
		b.name = "Path_" + String(pair[0])
		col.add_child(b)
		var gain := UiTheme.make_wrapped(pair[2], 17, ink, width)
		gain.name = "Gain_" + String(pair[0])
		gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(gain)
	return col


func _row(at: int) -> Control:
	var ids: Array = flow.meta.vault.rows[at]
	var p := _paper("Row_%d" % at)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var line := UiTheme.hbox(20)
	p.add_child(line)
	for k in ids.size():
		var def := flow.items.get_def(StringName(String(ids[k])))
		if def == null:
			continue
		if int(def.rarity) == Vault.RED:
			p.self_modulate = RED_PAPER     # 有红色的一行一眼认得出
		var lot := UiTheme.hbox(10)
		lot.name = "Lot_%d" % k
		lot.custom_minimum_size.x = LOT_W
		line.add_child(lot)
		var icon := ServicePages._icon(def, ICON, tip)
		if icon.texture == null:
			icon.add_child(_shape(def))
		lot.add_child(icon)
		var col := UiTheme.vbox(4)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		lot.add_child(col)
		col.add_child(UiTheme.make_wrapped(Names.of(def), 18, UiPalette.rarity_color(def.rarity, UiTheme.TONE_LIGHT), LOT_W - ICON - 10.0))
		var b := UiTheme.make_stone_button(UiText.t("vault.pick"), pick.bind(at, k), true, Vector2(110, 38), 17)
		KeyWalk.risky(b)
		b.name = "Pick"
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(b)
	return p


## 还没有图的道具：照它在背包里占的格子摆几块色块
func _shape(def: ItemDef) -> Control:
	var cells := def.cells_rotated(0)
	var box := Vector2i.ONE
	for c in cells:
		box = box.max(c + Vector2i.ONE)
	var px := minf(24.0, floorf(ICON / float(maxi(box.x, box.y))))
	var out := Control.new()
	out.name = "Shape"
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.position = (Vector2(ICON, ICON) - Vector2(box) * px) / 2.0
	for c in cells:
		var block := ColorRect.new()
		block.color = UiPalette.rarity_color(def.rarity, UiTheme.TONE_LIGHT)
		block.position = Vector2(c) * px
		block.size = Vector2(px - 2.0, px - 2.0)
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		out.add_child(block)
	return out


## VAULT-02：委托寻珍 —— 一排大类、一排细类（够三种的才有），下面写能找到几种、花几次，右边【委托】
func _seek_paper() -> Control:
	var v := flow.meta.vault
	var kinds := v.seek_kinds(flow.items)
	if kinds.is_empty():
		return null
	if not kinds.has(kind):
		kind = String(kinds.keys()[0])
		sub = &""
	var subs: Dictionary = kinds[kind]["subs"]
	if not subs.has(sub):
		sub = &""
	var p := _paper("Seek")
	var row := UiTheme.hbox(24)
	p.add_child(row)
	var col := UiTheme.vbox(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var title := UiTheme.make_label(UiText.t("vault.seek"), 24, INK)
	title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	col.add_child(title)
	var line := UiTheme.hbox(10)
	col.add_child(line)
	for k: String in kinds:
		line.add_child(_tab("Kind_" + k, UiText.t("vault.kind_" + k), k == kind, choose_kind.bind(k, &"")))
	if not subs.is_empty():
		var line2 := UiTheme.hbox(10)
		col.add_child(line2)
		line2.add_child(_tab("Sub_", UiText.t("vault.seek_all"), sub == &"", choose_kind.bind(kind, &"")))
		for s: StringName in subs:
			line2.add_child(_tab("Sub_" + String(s), UiText.t("vault.sub_" + String(s)), s == sub, choose_kind.bind(kind, s)))
	var n := int(subs[sub]) if sub != &"" else int(kinds[kind]["n"])
	var what := UiText.t("vault.sub_" + String(sub)) if sub != &"" else UiText.t("vault.kind_" + kind)
	var text := UiText.t("vault.seek_line") % [what, n, Vault.SEEK_COST] if n >= Vault.PICKS else UiText.t("vault.seek_few") % [what, n, Vault.SEEK_COST]
	var note := UiTheme.make_label(text, 18, INK)
	note.name = "SeekLine"
	col.add_child(note)
	var b := UiTheme.make_stone_button(UiText.t("vault.seek_go"), seek, true, Vector2(150, 48), 20)
	KeyWalk.risky(b)
	b.name = "SeekGo"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var why := v.why_not_seek(flow.items, kind, sub)
	b.disabled = why != ""
	b.tooltip_text = UiText.t("vault.why_" + why) if why != "" else ""
	row.add_child(b)
	return p


static func _tab(p_name: String, text: String, on: bool, handler: Callable) -> Button:
	var b := UiTheme.make_stone_button(text, handler, true, Vector2(104, 40), 18)
	KeyWalk.risky(b)
	b.name = p_name
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	return b


func choose_kind(k: String, s: StringName) -> void:
	kind = k
	sub = s
	refresh()


func seek() -> void:
	_done(flow.seek_vault(kind, sub), "")


func open_times(times: int) -> void:
	_done(flow.open_vault(times), "")


func choose(path: String) -> void:
	var c: Dictionary = flow.meta.vault.closings[0] if not flow.meta.vault.closings.is_empty() else {}
	var why := flow.settle_closing(path)
	_done(why, UiText.t("vault.kept") if path == Vault.PATH_VAULT else UiText.t("vault.sold") % int(c.get("auction", 0)))


func pick(at: int, k: int) -> void:
	var rows := flow.meta.vault.rows
	var def := flow.items.get_def(StringName(String(rows[at][k]))) if at < rows.size() else null
	_done(flow.claim_vault(at, k), UiText.t("vault.got") % Names.of(def) if def != null else "")


func _done(why: String, text: String) -> void:
	if why != "":
		said.emit(why, true)
	elif text != "":
		said.emit(text, false)
	refresh()
	changed.emit()
