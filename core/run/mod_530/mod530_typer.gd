## MOD-530：类型分配的记录版。高危区内容这一步之前记下随机数状态与已锁定的点，之后拍一张类型与锁定表；其余步骤原样。
class_name Mod530Typer
extends RingTypeAssigner

var state_before := 0
var fixed_before: Array = []
var types_after: Dictionary = {}
var fixed_after: Array = []


func _assign_zone_content() -> void:
	state_before = _rng.state
	fixed_before = _fixed.keys()
	fixed_before.sort()
	super._assign_zone_content()
	for id in _g.node_ids():
		types_after[id] = String(_g.get_node(id).type)
	fixed_after = _fixed.keys()
	fixed_after.sort()
