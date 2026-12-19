## MOD-578：在阶段计时之上，给类型分配里会遍历节点或路线的小工具记账：每个调用记参数、当时的图状态
## （改类型次数 + 固定点个数）与结果。同一参数在同一状态上再问一次 = 同一状态上的重复计算；
## 改过图之后再问 = 图已改变的重算，再按结果分「结果没变」「结果变了」。只包一层 super，不改决定、不缓存。
## 静态函数（MapNavigator、route_scores、node_score、MapRng）挂不上，只算进所在阶段的「不可计量」时间。
class_name Mod578WorkCounter
extends Mod578StageTimer

const HELPERS := ["can_become", "replacement_type", "weights_for", "nearest_style", "share_allows_leaving",
	"distance_to_extracts", "far_from_extracts", "shared_pool", "exclusive_composition", "material_spot", "count_extracts_in"]

## 小工具 -> {calls, same, changed_same, changed_diff, usec, same_usec, walked}
var work: Dictionary = {}
## 阶段 -> 小工具 -> {calls, same, usec}
var by_stage: Dictionary = {}
## 阶段 -> 改类型次数
var puts: Dictionary = {}
var epoch := 0
var _seen: Dictionary = {}
var _hstack: Array = []


func _state() -> String:
	return "%d/%d" % [epoch, _fixed.size()]


func _enter() -> void:
	_hstack.append([Time.get_ticks_usec(), 0])


func _leave(name_: String, args: Array, res: Variant, walked: int) -> void:
	var top: Array = _hstack.pop_back()
	var total: int = Time.get_ticks_usec() - int(top[0])
	var own: int = total - int(top[1])
	if not _hstack.is_empty():
		_hstack[-1][1] = int(_hstack[-1][1]) + total
	var w: Dictionary = work.get_or_add(name_, {"calls": 0, "same": 0, "changed_same": 0, "changed_diff": 0, "usec": 0, "same_usec": 0, "walked": 0})
	var s: Dictionary = (by_stage.get_or_add(stage, {}) as Dictionary).get_or_add(name_, {"calls": 0, "same": 0, "usec": 0})
	w.calls += 1
	w.usec += own
	w.walked += walked
	s.calls += 1
	s.usec += own
	var key := name_ + ":" + var_to_str(args)
	var st := _state()
	if _seen.has(key):
		var prev: Array = _seen[key]
		if prev[0] == st:
			w.same += 1
			w.same_usec += own
			s.same += 1
		elif prev[1] == res:
			w.changed_same += 1
		else:
			w.changed_diff += 1
	_seen[key] = [st, res]


func _put_type(id: int, type: StringName, fix: bool) -> void:
	super._put_type(id, type, fix)
	epoch += 1
	puts[stage] = int(puts.get(stage, 0)) + 1


func _can_become(id: int, type: StringName, from_mandatory: bool = false) -> bool:
	_enter()
	var res := super._can_become(id, type, from_mandatory)
	_leave("can_become", [id, type, from_mandatory], res, 0)
	return res


func _replacement_type(id: int, exclude: Array) -> StringName:
	_enter()
	var res := super._replacement_type(id, exclude)
	_leave("replacement_type", [id, exclude], res, 0)
	return res


func _weights_for(id: int) -> Dictionary:
	_enter()
	var res := super._weights_for(id)
	_leave("weights_for", [id], res, 0)
	return res


func _nearest_style(id: int) -> RouteStyle:
	_enter()
	var res := super._nearest_style(id)
	_leave("nearest_style", [id], res, 0)
	return res


func _share_allows_leaving(id: int, old: String) -> bool:
	_enter()
	var res := super._share_allows_leaving(id, old)
	var walked := 0
	if _routes_of.has(id) and (_routes_of[id] as Array).size() == 1:
		var ri: int = (_routes_of[id] as Array)[0]
		var style := _cfg.style_by_id(StringName(_g.routes[ri].get("style", "")))
		if style != null and style.min_share.has(old):
			walked = (_g.routes[ri]["node_ids"] as Array).size()
	_leave("share_allows_leaving", [id, old], res, walked)
	return res


func _distance_to_extracts(id: int) -> int:
	_enter()
	var res := super._distance_to_extracts(id)
	_leave("distance_to_extracts", [id], res, _g.node_count())
	return res


func _far_from_extracts(id: int, gap: int) -> bool:
	_enter()
	var res := super._far_from_extracts(id, gap)
	_leave("far_from_extracts", [id, gap], res, 0)
	return res


func _shared_pool(i: int, j: int) -> Array[int]:
	_enter()
	var res := super._shared_pool(i, j)
	_leave("shared_pool", [i, j], res, _routes_of.size())
	return res


func _exclusive_composition(route_index: int) -> Dictionary:
	_enter()
	var res := super._exclusive_composition(route_index)
	_leave("exclusive_composition", [route_index], res, (_g.routes[route_index]["node_ids"] as Array).size())
	return res


func _material_spot(id: int) -> int:
	_enter()
	var res := super._material_spot(id)
	_leave("material_spot", [id], res, 0)
	return res


func _count_extracts_in(band: Array[int]) -> int:
	_enter()
	var res := super._count_extracts_in(band)
	_leave("count_extracts_in", [band], res, _g.node_count())
	return res
