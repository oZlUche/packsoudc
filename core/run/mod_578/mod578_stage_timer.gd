## MOD-578：类型分配的各阶段计时（互斥：阶段里套着的阶段从外层扣掉）。只包一层 super，不改决定。
class_name Mod578StageTimer
extends RingTypeAssigner

const STAGES := ["index_routes", "zone_content", "route_ends", "exit_shops", "route_havens", "route_mix", "by_weights",
	"quota", "coverage", "adjacency", "extracts", "materials", "calibrate", "route_scores"]

## 阶段 -> 互斥微秒
var stage_usec: Dictionary = {}
## 当前所在阶段（helper 计数按它归类）
var stage := ""
var _stack: Array = []


func _begin(name_: String) -> void:
	_stack.append([name_, Time.get_ticks_usec(), 0, stage])
	stage = name_


func _end() -> void:
	var top: Array = _stack.pop_back()
	var total: int = Time.get_ticks_usec() - int(top[1])
	stage_usec[top[0]] = int(stage_usec.get(top[0], 0)) + total - int(top[2])
	stage = top[3]
	if not _stack.is_empty():
		_stack[-1][2] = int(_stack[-1][2]) + total


func _index_routes() -> void:
	_begin("index_routes")
	super._index_routes()
	_end()


func _assign_zone_content() -> void:
	_begin("zone_content")
	super._assign_zone_content()
	_end()


func _fix_route_ends() -> void:
	_begin("route_ends")
	super._fix_route_ends()
	_end()


func _place_exit_shops() -> void:
	_begin("exit_shops")
	super._place_exit_shops()
	_end()


func _place_route_havens() -> void:
	_begin("route_havens")
	super._place_route_havens()
	_end()


func _assign_route_mix() -> void:
	_begin("route_mix")
	super._assign_route_mix()
	_end()


func _assign_by_weights() -> void:
	_begin("by_weights")
	super._assign_by_weights()
	_end()


func _enforce_quota() -> void:
	_begin("quota")
	super._enforce_quota()
	_end()


func _enforce_coverage() -> void:
	_begin("coverage")
	super._enforce_coverage()
	_end()


func _enforce_adjacency() -> void:
	_begin("adjacency")
	super._enforce_adjacency()
	_end()


func _place_extracts() -> void:
	_begin("extracts")
	super._place_extracts()
	_end()


func _assign_material_kinds() -> void:
	_begin("materials")
	super._assign_material_kinds()
	_end()


func _calibrate_routes() -> void:
	_begin("calibrate")
	super._calibrate_routes()
	_end()


func _write_route_scores() -> void:
	_begin("route_scores")
	super._write_route_scores()
	_end()
