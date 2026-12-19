## MOD-550 记录用环形生成器：只为校验用。use(cfg) 放进配置（出生点间隔要它）；
## _validate_roads 被调时先记下当时图上的全部边（摘完传送点之后），再原样调父类。不登记进生成器表。
class_name Mod550Gen
extends RingMapGenerator

var roads: Array = []
var calls := 0


func use(cfg: RingMapConfig) -> void:
	_cfg = cfg


func _validate_roads(graph: MapGraph, v: MapValidation) -> void:
	calls += 1
	roads = []
	for e in graph.edges:
		roads.append(Mod550Limits.key(e))
	roads.sort()
	super(graph, v)
