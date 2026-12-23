## ANDREUS-02 识货：战前屏上偷之前看见的下一手（[method GameFlow.steal_peek]）。一件一格：物品图、名字、占几格、拿走后趁乱脱身的把握；
## 悬停出这一件的完整浮窗（词条在里面）。只剩一件就只有一格，没有能偷的写一句；只剩一次随机应变时多一行提醒。只读，不占按键。
class_name P07AndreusTenPeek
extends PanelContainer

const ART := 40.0

var _flow: GameFlow = null
var _tip: HoverTip = null


## 这一页要不要这块：没有就给 null
static func for_page(flow: GameFlow) -> P07AndreusTenPeek:
	var d := flow.steal_peek()
	return P07AndreusTenPeek.new(flow, d) if bool(d["shown"]) else null


func _init(flow: GameFlow, d: Dictionary) -> void:
	_flow = flow
	name = "TenPeek"
	theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(self, UiTheme.PANEL_HUD_WELL)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box := UiTheme.vbox(2)
	add_child(box)
	var items: Array = d["items"]
	var row := UiTheme.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	row.add_child(_label("Head", P07AndreusTen.tx("peek_none" if items.is_empty() else ("peek_one" if items.size() == 1 else "peek_head")), 14))
	for it in items:
		row.add_child(_tile(it))
	if bool(d["last"]) and not items.is_empty():
		box.add_child(_label("Last", P07AndreusTen.tx("peek_last"), 13))


func _label(id: String, text: String, px: int) -> Label:
	var lab := UiTheme.make_label(text, px, UiTheme.INK)
	lab.name = id
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lab


func _tile(it: Dictionary) -> Control:
	var run := _flow.run
	var inst := P07TheftSettlement.peek_instance(run, String(it["key"]))
	var tile := UiTheme.hbox(6)
	tile.name = "Item_%d" % int(it["uid"])
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	if inst == null:
		return tile
	var art := TextureRect.new()
	art.name = "Art"
	art.texture = ItemPainter.art_of(inst.def)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2.ONE * ART
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(art)
	var col := UiTheme.vbox(0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(col)
	col.add_child(_label("Name", Names.of(inst.def), 14))
	var line := P07AndreusTen.tx("peek_cells") % int(it["cells"])
	if int(it["pct"]) >= 0:
		line += " · " + P07AndreusTen.tx("peek_odds") % int(it["pct"])
	col.add_child(_label("Line", line, 13))
	tile.mouse_entered.connect(func() -> void: _show_tip(tile, inst))
	tile.mouse_exited.connect(func() -> void:
		if _tip != null:
			_tip.hide_tip())
	return tile


func _show_tip(tile: Control, inst: ItemInstance) -> void:
	if not _flow.tooltips_enabled():
		return
	if _tip == null:
		_tip = HoverTip.new()
		_page().add_child(_tip)     # 浮窗要铺满的宿主：挂在这一页最外层
	_tip.show_item(ItemTooltip.describe_full(inst), get_global_mouse_position(), tile.get_global_rect(), inst.def)


## 这一页自己的根（游戏根控件下面那一层，同 [method P07FourSecondPanel._host]）
func _page() -> Control:
	var at: Node = self
	while at.get_parent() is Control and at.get_parent().get_parent() is Control:
		at = at.get_parent()
	return at as Control


func _exit_tree() -> void:
	if _tip != null and is_instance_valid(_tip):
		_tip.queue_free()
	_tip = null
