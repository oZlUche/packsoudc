## CHARM-01：准备界面里，这一场被纸符贴上的那件东西亮一个小字（贴给谁在 [Charms] 里定）。画在纸符底下那一格的上边，纸符往下垂一小截
class_name CharmMarks
extends RefCounted

const PAPER := Color("e9d9a6")
const INK := Color("7a1f16")
const PAD := Vector2(4.0, 1.0)


static func over(view: InventoryView) -> void:
	var g := view.inventory
	for r in Charms.plan(g):
		var word := Charms.word(r["kind"])
		var font := view.get_theme_default_font()
		var px := maxi(12, roundi(view.cell_px * 0.3))
		var size := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var fit := view.cell_px - 2.0 * PAD.x - 2.0
		if size.x > fit:     # 英文字长：缩到一格里
			px = maxi(9, floori(px * fit / size.x))
			size = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var box := box_of(view, r, size)
		view.draw_rect(box, PAPER)
		view.draw_rect(box, INK, false, 1.0)
		view.draw_string(font, Vector2(box.position.x + (box.size.x - size.x) * 0.5, box.position.y + PAD.y + font.get_ascent(px)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)


## 小字那块纸在哪：纸符正下方那一格的顶上居中
static func box_of(view: InventoryView, row: Dictionary, word: Vector2) -> Rect2:
	var cell := view.inventory.get_item(row["uid"]).origin + Vector2i.DOWN
	var size := word + PAD * 2.0
	return Rect2(view.cell_origin_px(cell) + Vector2((view.cell_px - size.x) * 0.5, 1.0), size)
