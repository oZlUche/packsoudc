## MOD-499 记录用配置：照抄一份 RingMapConfig 要存的字段，counts_for_total 原样调父类，只把每次的总数与分配记下来。
class_name Mod499Spy
extends RingMapConfig

var calls: Array = []


static func of(src: RingMapConfig) -> Mod499Spy:
	var s := Mod499Spy.new()
	var dup: RingMapConfig = src.duplicate(true)
	for p: Dictionary in dup.get_property_list():
		var n := String(p["name"])
		if (int(p["usage"]) & PROPERTY_USAGE_STORAGE) and n != "script" and not n.begins_with("resource_"):
			s.set(n, dup.get(n))
	return s


func counts_for_total(total: int) -> Array[int]:
	var out := super(total)
	calls.append({"total": total, "out": Array(out).duplicate()})
	return out
