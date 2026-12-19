## MOD-535：真实生成器的记录版。拓扑齐了、类型分配开始之前，存下整张图与随机数状态；生成本身原样。
class_name Mod535Gen
extends RingMapGenerator

var pre: Dictionary = {}
var pre_state := 0


func _fix_crossings() -> void:
	super._fix_crossings()
	pre = _graph.to_dict().duplicate(true)
	pre_state = _rng.state
