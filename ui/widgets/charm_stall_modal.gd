## CHARM-ID-01：集市的鉴定摊。先列仓库里蒙尘的护符，付钱开一枚；开出两枚，留一枚。
## 付过钱没挑就关了，下次打开接着挑（记在那一枚上，见 [method GameFlow.pay_charm]）
class_name CharmStallModal
extends ColorRect

const SHADE := Color(0.04, 0.05, 0.07, 0.6)
const LIST_H := 520.0
const CARD_W := 260.0
const PIC_BOX := Vector2(96, 168)

var flow: GameFlow = null
var font: Font = null
var frame: OverlayFrame = null
var pay_keys: Array[ScrollKey] = []
var keep_keys: Array[ScrollKey] = []


static func open(anchor: Control, p_flow: GameFlow, p_font: Font) -> CharmStallModal:
	var host := anchor
	var up: Node = anchor
	while up != null:
		if up is Control:
			host = up as Control
		if up is GameScreen:
			break
		up = up.get_parent()
	var m := CharmStallModal.new()
	m.flow = p_flow
	m.font = p_font
	m.name = "CharmStallModal"
	m.color = SHADE
	m.mouse_filter = Control.MOUSE_FILTER_STOP
	m.z_index = 20
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(center)
	m.frame = OverlayFrame.new(16)
	m.frame.set_title(UiText.t("old_charm.stall"))
	center.add_child(m.frame)
	m._fill()
	host.add_child(m)
	ModalFocus.open(m)
	return m


func _fill() -> void:
	for c in frame.content.get_children():
		frame.content.remove_child(c)
		c.queue_free()
	pay_keys.clear()
	keep_keys.clear()
	var col := UiTheme.vbox(16)
	frame.content.add_child(col)
	var mine := flow.dusty_charms()
	if mine.is_empty():
		col.add_child(_paper(UiTheme.rich_block(CARD_W, 18, UiText.t("old_charm.none"))))
	elif OldCharm.data(mine[0]).has("paid"):
		var row := UiTheme.hbox(20)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(row)
		for i in OldCharm.OFFERS:
			row.add_child(_offer(mine[0], i))
	else:
		var scroll := UiTheme.vscroll()
		scroll.custom_minimum_size = Vector2(CARD_W * 2.0 + 60.0, minf(LIST_H, ceilf(mine.size() / 3.0) * (PIC_BOX.y + 84.0)))
		col.add_child(scroll)
		var flow_box := UiTheme.grid(3, 12)
		flow_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(flow_box)
		for it in mine:
			flow_box.add_child(_dusty(it))
	var bottom := UiTheme.hbox(24)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(bottom)
	bottom.add_child(ScrollKey.make(UiText.t("market.qty_cancel"), close))


func _dusty(inst: ItemInstance) -> Control:
	var col := UiTheme.vbox(8)
	col.add_child(_picture(inst.def, inst.state))
	var fee: int = OldCharm.FEES[inst.def.rarity]
	var key := ScrollKey.make(UiText.t("old_charm.pay"), _pay.bind(inst.uid), true, fee) as ScrollKey
	key.poor = flow.meta.funds < fee
	key.disabled = key.poor
	key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(key)
	pay_keys.append(key)
	return col


func _offer(inst: ItemInstance, i: int) -> Control:
	var got := OldCharm.offer(inst, i)
	var def := OldCharm.shaped_def(flow.items.get_def(OldCharm.FOUND[int(got["rarity"]) - 1]), int(OldCharm.data(inst).get("shape", 0)))
	var col := UiTheme.vbox(10)
	col.add_child(_picture(def, {}))
	var lines := PackedStringArray()
	for r: Dictionary in got["rolls"]:
		lines.append(OldCharm.roll_text(r))
	var text := UiTheme.rich_block(CARD_W, 18, "\n".join(lines))
	text.custom_minimum_size.y = 84.0     # 条数不同，两张一样高
	col.add_child(text)
	var key := ScrollKey.make(UiText.t("old_charm.keep"), _keep.bind(inst.uid, i)) as ScrollKey
	key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(key)
	keep_keys.append(key)
	return _paper(col)


func _paper(c: Control) -> PanelContainer:
	var p := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 26, 24, 26, 26)
	UiTheme.set_tone(p, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	p.add_child(c)
	return p


func _picture(def: ItemDef, state: Dictionary) -> Control:
	var grid := GridInventory.new(def.shape.size_rotated(0), 0, false)
	var shown := ItemInstance.create_preview(def, 0, 1)
	shown.state = state.duplicate(true)
	grid.place(shown, Vector2i.ZERO, 0)
	var view := InventoryView.make(grid, font)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.idle_tint = true     # 稀有度的底色
	BoardFrame.mark(view, frame, {"seam_alpha": 0.0, "hi_alpha": 0.0, "empty_alpha": 0.0})
	var box := CenterContainer.new()
	box.custom_minimum_size = PIC_BOX
	box.add_child(view)
	return box


func _pay(uid: int) -> void:
	flow.pay_charm(uid)
	_fill.call_deferred()


func _keep(uid: int, i: int) -> void:
	flow.keep_charm(uid, i)
	_fill.call_deferred()


func close() -> void:
	if is_queued_for_deletion():
		return
	ModalFocus.close(self)
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		if FirstWindow.showing():     # 说明窗盖在上面：这一下归它
			return
		get_viewport().set_input_as_handled()     # 先标再关：关了就不在树里，这一下会接着退出集市
		close()
