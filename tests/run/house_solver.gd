## AREA-02 的穷举：给几条纸条，摆出一种全都做到的装法。只用每趟都有的那十三件，所以和种子无关。
## 按「先难后易」回溯，摆到一半就看得出不行的当场剪掉；全试完还没有 = 真的配不成，返回空
extends RefCounted

const SIZE := Vector2i(6, 5)
const FREE := ["bed", "books", "mirror", "nest", "seeds", "lamp", "pot_big", "pot_mid", "pot_small"]
const NEED := {"bed": ["bed"], "mirror": ["mirror"], "pots": ["pot_big", "pot_mid", "pot_small"], "nest": ["nest"], "books": ["books"],
	"seeds": ["seeds"], "lamp": ["lamp"], "heavy": ["bed", "books"], "seat": [], "his": []}

var notes: Array = []
var steps := 0
var _spots := {}


static func solve(p_notes: Array, load_min: int = 15) -> Dictionary:
	var s := new()
	s.notes = p_notes
	var keys := []
	for k in FREE:
		if p_notes.any(func(n: String) -> bool: return NEED[n].has(k)):
			keys.append(k)
	# 不够半车就拿没点名的补；先试不碍事的
	var rest := FREE.filter(func(k: String) -> bool: return not keys.has(k))
	var got: Dictionary = s._put(keys, {}, {})
	while got.is_empty() or HouseNotes.taken(got).size() < load_min:
		if rest.is_empty():
			return {}
		keys.append(rest.pop_front())
		got = s._put(keys, {}, {})
	return got


func _put(left: Array, car: Dictionary, full: Dictionary) -> Dictionary:
	steps += 1
	if left.is_empty():
		return car if notes.all(func(n: String) -> bool: return HouseNotes.done(n, car, SIZE)) else {}
	var key: String = left[0]
	for cells: Array in _all(key):
		if cells.any(func(c: Vector2i) -> bool: return full.has(c)):
			continue
		var next := car.duplicate()
		next[key] = cells
		if not _may(key, next):
			continue
		var more := full.duplicate()
		for c in cells:
			more[c] = key
		var got := _put(left.slice(1), next, more)
		if not got.is_empty():
			return got
	return {}


## 已经摆上的不会再变，这几条现在破了就再也好不了
func _may(key: String, car: Dictionary) -> bool:
	for n: String in ["mirror", "books", "nest", "seeds"]:
		if notes.has(n) and car.has(n) and not HouseNotes.done(n, car, SIZE):
			return false
	if notes.has("seat") and not HouseNotes.done("seat", car, SIZE):
		return false
	if notes.has("heavy") and key in ["bed", "books"]:
		return car[key].any(func(c: Vector2i) -> bool: return c.y == SIZE.y - 1)
	return true


func _all(key: String) -> Array:
	if not _spots.has(key):
		var out := []
		var shape := HouseThings.def(key).shape
		for rot in shape.distinct_rotation_count():
			var box := shape.size_rotated(rot)
			for y in range(SIZE.y - box.y, -1, -1):
				for x in SIZE.x - box.x + 1:
					out.append(shape.cells_rotated(rot).map(func(c: Vector2i) -> Vector2i: return c + Vector2i(x, y)))
		_spots[key] = out
	return _spots[key]
