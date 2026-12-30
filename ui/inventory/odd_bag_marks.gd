## BAG-PACK-04：四只有脾气的包怎么画在棋盘上（规则在 [OddBags]）。不写字。
## [method under] 垫在东西下面：洞、分水线；[method over] 压在东西上面：每件的黑白齐不齐、洞的四边、大小关系
class_name OddBagMarks
extends RefCounted

const PIT := Color(0.05, 0.05, 0.07, 0.94)
const WATER := Color("6fb3d9")
const FAST_ART := "effects/axis_attack_speed_pos"
const SAVE_ART := "effects/axis_stamina_cost_pos"


static func under(view: InventoryView) -> void:
	var g := view.inventory
	# 棋盘布袋贴图已包含格色。
	for bag in PackRules.bags(g, OddBags.WELL):
		var pit := _box(view, bag, OddBags.hole_of(bag.def))
		view.draw_rect(pit, PIT)
		view.draw_rect(pit.grow(-1.0), Color(0, 0, 0, 0.9), false, 2.0)
	for bag in PackRules.bags(g, OddBags.TIDE):
		_draw_tide(view, bag)


static func over(view: InventoryView) -> void:
	var g := view.inventory
	var show_all := view.footprints or view.view_mode == InventoryView.VIEW_LINKS
	var hovered := view.hovered_bag_uid()
	var marked := {}
	for bag in PackRules.bags(g, OddBags.CHECKER):
		if not show_all and bag.uid != hovered:
			continue
		for uid in g.contents_of(bag.uid):
			if marked.has(uid):
				continue
			marked[uid] = true  # 跨两个棋盘布袋的物品只画一次。
			var it := g.get_item(uid)
			_diamond(view, view.item_rect(uid), OddBags.checker_gap(g, it) == 0)
	for bag in PackRules.bags(g, OddBags.WELL):
		_draw_rim(view, bag)
	for bag in PackRules.bags(g, OddBags.NESTING):
		for p in OddBags.nest_pairs(g, bag):
			_draw_order(view, bag, p["at"], p["ok"])


static func _cell(view: InventoryView, bag: ItemInstance, c: Vector2i) -> Rect2:
	return Rect2(view.cell_origin_px(bag.origin + bag.def.shape.transform_point(c, bag.rotation)), Vector2.ONE * view.cell_px)


static func _box(view: InventoryView, bag: ItemInstance, area: Rect2i) -> Rect2:
	return _cell(view, bag, area.position).merge(_cell(view, bag, area.end - Vector2i.ONE))


## 包没转时朝 [param d] 的方向，转过以后朝哪
static func _turned(bag: ItemInstance, d: Vector2i) -> Vector2:
	return Vector2(bag.def.shape.transform_point(d, bag.rotation) - bag.def.shape.transform_point(Vector2i.ZERO, bag.rotation))


static func _tone(on: bool) -> Color:
	return UiPalette.GOOD if on else UiPalette.WARN_ON_DARK


## 齐了是绿的实心，差着是红的空心
static func _diamond(view: InventoryView, box: Rect2, on: bool) -> void:
	var r := maxf(4.0, view.cell_px * 0.11)
	var c := Vector2(box.end.x - r - 3.0, box.position.y + r + 3.0)
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	view.draw_colored_polygon(pts, _tone(true) if on else Color(0, 0, 0, 0.6))
	pts.append(pts[0])
	view.draw_polyline(pts, _tone(on), 1.5, true)


## 洞的四边：挨着东西的那边亮；悬着的松了，缺的那边变红
static func _draw_rim(view: InventoryView, bag: ItemInstance) -> void:
	var pit := _box(view, bag, OddBags.hole_of(bag.def))
	var met := OddBags.sides_met(view.inventory, bag)
	var loose := OddBags.loose(view.inventory).any(func(it: ItemInstance) -> bool: return OddBags.well_of(view.inventory, it) == bag)
	var dirs: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for i in dirs.size():
		var d := _turned(bag, dirs[i])
		var mid := pit.get_center() + d * pit.size * 0.5
		var along := Vector2(absf(d.y), absf(d.x)) * (pit.size * 0.5 - Vector2.ONE * 4.0)
		view.draw_line(mid - along, mid + along, UiPalette.GOOD if met[i] else (UiPalette.WARN_ON_DARK if loose else Color(1, 1, 1, 0.4)), 4.0 if loose and not met[i] else 3.0)


## 中间那一行一道水线；两头的底色和图标写明哪边是快、哪边是省
static func _draw_tide(view: InventoryView, bag: ItemInstance) -> void:
	var line := int(bag.def.pack.get("line", 0))
	var wide := bag.def.shape.size_rotated(0)
	var row := _box(view, bag, Rect2i(0, line, wide.x, 1))
	view.draw_rect(row, Color(WATER, 0.28))
	var along := _turned(bag, Vector2i.RIGHT)
	var across := _turned(bag, Vector2i.DOWN)
	var half := (row.size * along.abs()).length() * 0.5
	var pts := PackedVector2Array()
	for i in 41:
		var k := i / 40.0
		pts.append(row.get_center() + along * lerpf(-half, half, k) + across * sin(k * TAU * wide.x) * view.cell_px * 0.1)
	view.draw_polyline(pts, WATER, 3.0, true)
	for part: Array in [[Vector2i(0, 0), FAST_ART], [Vector2i(0, wide.y - 1), SAVE_ART]]:
		var art := UiTheme.art_cached(part[1])
		if art != null:
			var side := view.cell_px * 0.5
			view.draw_texture_rect(art, Rect2(_cell(view, bag, part[0]).get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(1, 1, 1, 0.7))


## 左右两件中间一个「大于号」：开口朝左边那件（它得更大）
static func _draw_order(view: InventoryView, bag: ItemInstance, at: Vector2i, on: bool) -> void:
	var along := _turned(bag, Vector2i.RIGHT)
	var across := _turned(bag, Vector2i.DOWN)
	var c := _cell(view, bag, at).get_center() + along * view.cell_px * 0.5
	var r := view.cell_px * 0.15
	view.draw_circle(c, r * 1.7, Color(0, 0, 0, 0.72))
	var pts := PackedVector2Array([c - along * r * 0.7 - across * r, c + along * r * 0.8, c - along * r * 0.7 + across * r])
	view.draw_polyline(pts, _tone(on), 3.0, true)
