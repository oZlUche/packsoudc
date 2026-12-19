## MOD-510 记录用环形生成器：只覆盖 _fix_crossings，拆之前记下路网、保护边和交叉对，原样调父类，拆完再记一次。
## 只给对照用，不登记进生成器表。
class_name Mod510Gen
extends RingMapGenerator

var fixes: Array = []


func _fix_crossings() -> void:
	var before := Mod510Cross.edges_of(_graph)
	var guard: Array = _protected_edges.keys()
	guard.sort()
	var pairs := Mod510Cross.host_pairs(_graph)
	var pre := _graph.to_dict()
	super()
	fixes.append({"before": before, "guard": guard, "pairs": pairs, "after": Mod510Cross.edges_of(_graph),
		"pre": pre, "post": _graph.to_dict(), "entries": Array(_graph.entry_ids)})
