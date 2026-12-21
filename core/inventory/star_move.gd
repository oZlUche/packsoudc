extends RefCounted

const Board := preload("res://core/inventory/star_board.gd")
const MODELS: Dictionary = {
	Vector2i(4, 2): "ruler",
	Vector2i(3, 3): "cross",
	Vector2i(4, 4): "fork",
}


static func project(board: Board, source: Vector2i, target: Vector2i) -> Board:
	if board == null or not MODELS.has(board.size):
		return null
	var uid: int = board.uid_at(source)
	if uid == 0 or not board._items.has(uid):
		return null
	var delta: Vector2i = target - source
	var result: Board = Board.new(MODELS[board.size] as String)
	if result == null or result.size != board.size:
		return null
	var keys: Array = board._items.keys()
	keys.sort()
	keys.erase(uid)
	keys.append(uid)
	for key: int in keys:
		var item: Dictionary = board._items[key]
		var origin: Vector2i = item["origin"]
		if key == uid:
			origin += delta
		var shape: Array = (item["shape"] as Array).duplicate()
		var elements: String = item["elements"]
		var turns: int = item["turns"]
		var active: bool = item["active"]
		if not result.place(key, origin, shape, elements, turns, active):
			return null
	return result
