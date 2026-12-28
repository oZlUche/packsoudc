## 选牌的几张牌：每行 [member per_row] 张，每一行各自居中（九张 = 上五下四，下面那行也居中）；同一行一样高
class_name CardRows
extends Container

var per_row := 99:
	set(v):
		per_row = maxi(1, v)
		_changed()
var gap := 26.0:
	set(v):
		gap = v
		_changed()


func _changed() -> void:
	update_minimum_size()
	queue_sort()


func _rows() -> Array[Array]:
	var out: Array[Array] = []
	for c in get_children():
		var card := c as Control
		if card == null or not card.visible or card.is_queued_for_deletion():
			continue
		if out.is_empty() or out[-1].size() >= per_row:
			out.append([])
		out[-1].append(card)
	return out


func _row_size(row: Array) -> Vector2:
	var out := Vector2(gap * (row.size() - 1), 0.0)
	for card: Control in row:
		var need := card.get_combined_minimum_size()
		out = Vector2(out.x + need.x, maxf(out.y, need.y))
	return out


func _get_minimum_size() -> Vector2:
	var out := Vector2.ZERO
	for row in _rows():
		var need := _row_size(row)
		out = Vector2(maxf(out.x, need.x), out.y + need.y + (gap if out.y > 0.0 else 0.0))
	return out


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var y := 0.0
	for row in _rows():
		var need := _row_size(row)
		var x := roundf((size.x - need.x) * 0.5)
		for card: Control in row:
			var w := card.get_combined_minimum_size().x
			fit_child_in_rect(card, Rect2(x, y, w, need.y))
			x += w + gap
		y += need.y + gap
