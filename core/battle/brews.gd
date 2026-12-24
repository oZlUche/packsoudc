## BREW-01（docs/plans/2026-12-24-brewing.md）：酿出来的酒水。摆在背包里，每场战斗自己喝掉一瓶，打完就没了。
## 同一种（陈酿和没陈的算同一种）一场只喝一瓶，别的留到下一场；一趟最多带 [constant CARRY] 瓶。
class_name Brews
extends RefCounted

const TAG := &"brew"
const CARRY := 3
const AGED_PREFIX := "aged_"


static func is_brew(def: ItemDef) -> bool:
	return def != null and def.tags.has(TAG)


static func kind_of(id: StringName) -> String:
	return String(id).trim_prefix(AGED_PREFIX)


## [param defs] 里带了几瓶
static func count(defs: Array) -> int:
	return defs.filter(func(d: Variant) -> bool: return is_brew(d as ItemDef)).size()


## 同一种里只有最先编进来的那瓶这一场起作用
static func compile_into(spec: CombatantSpec) -> void:
	var seen := {}
	for item in spec.items:
		if not item.tags.has(TAG) or item.rules.is_empty():
			continue
		var kind := kind_of(item.def_id)
		if seen.has(kind):
			item.rules = [] as Array[AbilityRule]
			item.attached.clear()
			item.stats.erase(BattleStats.MAX_HP)     # BREW-02：菌子酒的生命上限也只算一瓶
		seen[kind] = true


## 这一场喝掉的那几瓶
static func drunk(spec: CombatantSpec) -> Array[int]:
	var out: Array[int] = []
	for item in spec.items:
		if item.tags.has(TAG) and not item.rules.is_empty():
			out.append(item.source_uid)
	return out
