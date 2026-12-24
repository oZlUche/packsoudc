## CHARM-01：准备界面里，这一场被纸符贴上的那件东西亮一个小字（贴给谁在 [Charms] 里定）。画在那一格挨着纸符的那条边上，像纸符垂过来一小截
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


## 小字那块纸在哪：纸符指着的那一格里，贴着靠纸符的那条边居中
static func box_of(view: InventoryView, row: Dictionary, word: Vector2) -> Rect2:
	var charm := view.inventory.get_item(row["uid"])
	var way := Vector2(ItemSide.way(charm.def, charm.rotation))
	var size := word + PAD * 2.0
	var room := Vector2.ONE * view.cell_px - size
	return Rect2(view.cell_origin_px(ItemSide.of(charm)[0]) + room * 0.5 - way * (room * 0.5 - Vector2.ONE), size)
