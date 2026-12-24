## TECH-TREE-03【并排】：左右各一件成品（按占格画出来），中间一列共用和各自的料（[SmithCompare]）
class_name CompareBox
extends PanelContainer

const CELL := 34.0
const COLUMN_W := 190.0
const ICON := 32.0

## 仓库里的料够不够两件都打
var verdict := ""


static func make(flow: GameFlow, a: SmithRecipeDef, b: SmithRecipeDef) -> CompareBox:
	var box := CompareBox.new()
	box._build(flow, a, b)
	return box


func _build(flow: GameFlow, a: SmithRecipeDef, b: SmithRecipeDef) -> void:
	name = "CompareBox"
	UiTheme.stone(self, UiTheme.ART_STONE_SLATE, 16)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := UiTheme.hbox(20)
	add_child(row)
	row.add_child(_product(flow, a))
	var mid := UiTheme.vbox(6)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(mid)
	var enough := true
	for line in SmithCompare.rows(flow.meta, a, b, flow.items):
		enough = enough and int(line["have"]) >= int(line["a"]) + int(line["b"])
		mid.add_child(_line(line))
	row.add_child(_product(flow, b))
	verdict = UiText.t("compare.enough" if enough else "compare.short")


func _product(flow: GameFlow, r: SmithRecipeDef) -> Control:
	var def := flow.items.get_def(r.output)
	var col := UiTheme.vbox(8)
	col.custom_minimum_size.x = COLUMN_W
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := _text(r.shown_name(def), 20)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var size_ := def.shape.size_rotated(0)
	var grid := GridInventory.new(size_, 0, false)
	grid.place(ItemInstance.create(def, 0), Vector2i.ZERO, 0)
	var view := InventoryView.make(grid, UiPalette.cjk_font())
	view.cell_px = CELL
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := CenterContainer.new()
	holder.add_child(view)
	BoardFrame.wrap(view, "plain")
	col.add_child(holder)
	col.add_child(_text(UiText.t("compare.cells") % def.cell_count(), 16))
	var wage := CoinLabel.make(LogisticsDeals.fee(flow.meta, r, flow.items), 16, UiPalette.ANVIL_INK)
	wage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(wage)
	return col


## 一样料：左边那件要几、图和「有几 / 一共要几」、右边那件要几
func _line(line: Dictionary) -> Control:
	var row := UiTheme.hbox(10)
	row.name = "Line_" + String(line["key"]).replace(":", "_")
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var need := int(line["a"]) + int(line["b"])
	row.add_child(_count(int(line["a"])))
	var icon := TextureRect.new()
	icon.texture = ItemPainter.art_of(line["def"]) if line["def"] != null else null
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var total := _text("%d / %d" % [int(line["have"]), need], 16)
	total.name = "Total"
	total.custom_minimum_size.x = 56
	if int(line["have"]) < need:
		UiTheme.fixed_color(total, UiPalette.WARN_ON_DARK)
	row.add_child(total)
	row.add_child(_count(int(line["b"])))
	return row


func _count(n: int) -> Label:
	var l := _text("×%d" % n if n > 0 else "", 16)
	l.custom_minimum_size.x = 36
	return l


static func _text(text: String, size_px: int) -> Label:
	var l := UiTheme.make_label(text, size_px, UiPalette.ANVIL_INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.fixed_color(l, UiPalette.ANVIL_INK)
	return l
