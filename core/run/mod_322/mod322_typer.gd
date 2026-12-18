## MOD-322：类型分配器的旁听版 —— 照原样分配，只在材料点那一步前后记账：主随机流前后位置、派生流种子，
## 每一环调用 _place_materials 前的需求（含内环溢出来的）、路线外 / 只在搜索路线 / 不能动 / 已钉死的点，
## 调用后实际落下的点（落在哪一组、原来是什么类型）与剩下溢到外环的种类。分配本身一行不改
class_name Mod322Typer
extends RingTypeAssigner

var book: Array = []
var main_before: int = 0
var main_after: int = 0
var derived_seed: int = 0


func _assign_material_kinds() -> void:
	main_before = _rng.state
	derived_seed = hash([_rng.state, "material_kinds"])
	book = []
	super._assign_material_kinds()
	main_after = _rng.state


func _place_materials(r: int, wanted: Array, krng: RandomNumberGenerator) -> int:
	var off: Array = []
	var on_search: Array = []
	var blocked: Array = []
	var fixed: Array = []
	var before := {}
	for id in _ring_ids(r):
		before[id] = {"type": String(_g.get_node(id).type), "kind": String(_g.get_node(id).content.get("search_kind", ""))}
		if _fixed.has(id):
			fixed.append(id)
			continue
		var cls := _material_spot(id)
		if cls == 0:
			off.append(id)
		elif cls == 1:
			on_search.append(id)
		else:
			blocked.append(id)
	var want := wanted.duplicate()
	var placed := super._place_materials(r, wanted, krng)
	var rows: Array = []
	for id in _ring_ids(r):
		var n := _g.get_node(id)
		var k := String(n.content.get("search_kind", ""))
		if k != "" and k != String(before[id]["kind"]):
			rows.append({"id": id, "kind": k, "group": "off" if off.has(id) else ("search_route" if on_search.has(id) else "?"),
				"from": before[id]["type"], "to": String(n.type)})
	book.append({"ring": r, "wanted": want, "off": off, "search_route": on_search, "blocked": blocked, "fixed": fixed,
		"placed": placed, "rows": rows, "left": want.slice(placed)})
	return placed
