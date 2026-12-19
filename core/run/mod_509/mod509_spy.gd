## MOD-509 记录用配置：照抄一份 RingMapConfig 要存的字段，四个读数原样调父类，只把生成器第一次读到的值记下来。
class_name Mod509Spy
extends RingMapConfig

var reads: Dictionary = {}


static func of(src: RingMapConfig) -> Mod509Spy:
	var s := Mod509Spy.new()
	var dup: RingMapConfig = src.duplicate(true)
	for p: Dictionary in dup.get_property_list():
		var n := String(p["name"])
		if (int(p["usage"]) & PROPERTY_USAGE_STORAGE) and n != "script" and not n.begins_with("resource_"):
			s.set(n, dup.get(n))
	return s


func _note(k: String, v: Variant) -> void:
	if not reads.has(k):
		reads[k] = v


func effective_entry_count() -> int:
	var v := super()
	_note("entries", v)
	return v


func zone_count_range() -> Vector2i:
	var v := super()
	_note("zone_range", [v.x, v.y])
	return v


func effective_zone_soft_cap() -> int:
	var v := super()
	_note("soft_cap", v)
	return v


func effective_extract_gap() -> int:
	var v := super()
	_note("gap", v)
	return v
