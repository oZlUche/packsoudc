## 出发时的背包（GALLERY-01 记在对局记录 `depart` 里）缩小画成一张图：出征墙、图书馆的出征记录共用
class_name DepartPack
extends Control

var grid: GridInventory = null


static func make(p_grid: GridInventory) -> DepartPack:
	var p := DepartPack.new()
	p.grid = p_grid
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## 照记录另摆一份（只给看，包先铺；删掉的道具就空着）。[param d] = {size, rows: [[id, x, y, rot]…]}
static func board_of(d: Dictionary, items: ItemDatabase) -> GridInventory:
	var bagged: bool = d["rows"].any(func(row: Array) -> bool:
		var def := items.get_def(StringName(String(row[0])))
		return def != null and def.is_bag)
	var out := GridInventory.new(Vector2i(int(d["size"][0]), int(d["size"][1])), 0, bagged)
	for bags: bool in [true, false]:
		for row in d["rows"]:
			var def := items.get_def(StringName(String(row[0])))
			if def != null and def.is_bag == bags:
				out.place(ItemInstance.create(def, int(row[3])), Vector2i(int(row[1]), int(row[2])), int(row[3]))
	return out


## 点开看的大图：格子 60，停上去有说明
static func big(p_grid: GridInventory) -> Control:
	var view := InventoryView.make(p_grid, UiPalette.cjk_font())
	view.cell_px = 60.0
	view.select_mode = true
	return BoardFrame.wrap(view)


func _draw() -> void:
	if grid == null:
		return
	var px := floorf(minf(size.x / grid.size.x, size.y / grid.size.y))
	var at := ((size - Vector2(grid.size) * px) * 0.5).floor()
	draw_rect(Rect2(at, Vector2(grid.size) * px), Color(BoardFrame.BROWN_PAD))
	for bags: bool in [true, false]:
		for inst: ItemInstance in grid.items():
			if inst.def.is_bag != bags:
				continue
			var a := at + Vector2(inst.origin) * px
			var c := UiPalette.rarity_color(inst.rarity(), UiTheme.TONE_DARK)
			ItemPainter.draw_item(self, inst.def.cells_rotated(inst.rotation), a, px, Color(c.darkened(0.6), 0.35 if bags else 1.0), Color(c, 0.7))
			if not bags:
				ItemPainter.draw_art(self, inst.def, inst.rotation, a, px)
