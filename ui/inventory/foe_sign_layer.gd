## FOE-READ-01：对手的机关画在它自己的棋盘上 —— 会发动的那一件左上角挂小图标，停上去才出一句话（[FoeSigns]）。
## 铺在战前屏的对手棋盘上，自己不挡鼠标，只有图标挡
class_name FoeSignLayer
extends Control

const PX := 28.0
const PLATE := Color(0.10, 0.08, 0.06, 0.92)
const RIM := Color("d9a441")
const MARK := Color("f4e6c4")

## 说明用的悬浮窗
var tip: HoverTip = null
var signs: Array[Dictionary] = []
var _view: InventoryView = null


static func over(view: InventoryView, p_tip: HoverTip) -> FoeSignLayer:
	var layer := FoeSignLayer.new()
	layer.name = "FoeSigns"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer._view = view
	layer.tip = p_tip
	view.add_child(layer)
	warm()
	return layer


## 先把图读好：第一次在 `_draw` 里才读的贴图会画成白块
static func warm() -> void:
	for art: String in FoeSigns.ART.values():
		if art != "":
			UiTheme.art_cached(art)


func show_signs(rows: Array[Dictionary]) -> void:
	if rows == signs:
		return     # 玩家挪一次背包就刷新一次：没变就不重建，停着的说明不闪
	signs = rows
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var taken := {}
	for row in rows:
		var uid := int(row["uid"])
		var item := _view.inventory.get_item(uid) if _view.inventory != null else null
		if item == null:
			continue
		var chip := Chip.new()
		chip.sign_row = row
		chip.size = Vector2(PX, PX)
		var cells := item.cells()
		cells.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.x < q.x if p.y == q.y else p.y < q.y)
		var first: Vector2i = cells[0]     # 缺角的东西：挂在最上面一行最左的那一格，不挂在外框的空角上
		var n := int(taken.get(uid, 0))
		taken[uid] = n + 1
		var step := Vector2(PX + 2.0, 0) if cells.has(first + Vector2i.RIGHT) or _view.cell_px >= PX * 2.0 + 4.0 else Vector2(0, PX + 2.0)
		chip.position = _view.cell_origin_px(item.origin + first) + Vector2(2, 2) + step * n
		chip.mouse_entered.connect(_say.bind(chip))
		chip.mouse_exited.connect(_hush)
		add_child(chip)


func chips() -> Array:
	return get_children()


func _say(chip: Chip) -> void:
	if tip != null:
		tip.hide_tip()     # 从道具上移过来：先收掉那件的说明
		tip.show_text(String(chip.sign_row["text"]), chip.get_global_rect().end)


func _hush() -> void:
	if tip != null:
		tip.release()


## 一枚图标：深底铜边的小方牌；还没有图的画空框，数次数的框里写数
static func paint(on: CanvasItem, box: Rect2, kind: StringName, number: int) -> void:
	on.draw_rect(box, PLATE)
	on.draw_rect(box.grow(-1.0), RIM, false, 2.0)
	var art := String(FoeSigns.ART.get(kind, ""))
	if art != "":
		on.draw_texture_rect(UiTheme.art_cached(art), box.grow(-box.size.x * 0.14), false)
	elif number > 0:
		var font := UiPalette.numeral_font_bold()
		var px := roundi(box.size.y * (0.6 if number < 10 else 0.5))
		var w := font.get_string_size(str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		on.draw_string(font, Vector2(box.get_center().x - w / 2.0, box.get_center().y + px * 0.36), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, px, MARK)


class Chip extends Control:
	var sign_row: Dictionary = {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		FoeSignLayer.paint(self, Rect2(Vector2.ZERO, size), sign_row["kind"], int(sign_row["number"]))
