## MOD-103：已学科技效果与研究进度分离。在独立副本上按本趟开关推导科技效果，只交回推导值。
## 原 [member MetaState.tech_levels] 任何时刻都不改（不再临时换成零级表），研究提交与升级仍走原入口。
## 推导：副本拿 [method Mod05CampRules.levels_for_effects] 的等级表，跑真实 [method TechService.derive]；
## 交回：局外 buff、保险箱、背包加格、腰带、铺子级数、仓库页数，另给配方类科技的效果等级（宿主接线点）。
class_name Mod103Effects
extends RefCounted

const R := preload("res://core/meta/mod_05/mod05_camp_rules.gd")

const WHY_NO_META := "no_meta"
const WHY_STALE := "stale"     # 推导之后原等级变了：这份推导作废，重推

## 当前 meta 上的派生值（只读）
static func view(meta: MetaState) -> Dictionary:
	if meta == null:
		return {}
	var buffs: Array = []
	for b in meta.tech_buffs:
		buffs.append(String(b))
	return {"tech_buffs": buffs, "safe_bonus": meta.safe_bonus, "board_bonus": meta.board_bonus,
		"belt_grants": meta.belt_grants.duplicate(true), "facility_levels": meta.facility_levels.duplicate(true),
		"warehouse_pages": meta.warehouse.page_count() if meta.warehouse != null else 0}


## 推导：只读 [param meta]，返回 {why, levels_seen, levels_used, effects, recipe_levels, stamp}
static func derive(meta: MetaState, defs: Array, snap: Dictionary) -> Dictionary:
	if meta == null:
		return {"why": WHY_NO_META, "effects": {}, "stamp": ""}
	var seen: Dictionary = _plain(meta.tech_levels)
	var used: Dictionary = R.levels_for_effects(snap, meta.tech_levels.duplicate())
	var copy := MetaState.new(meta.rules)
	copy.tech_levels = used
	copy.tech_buffs = meta.tech_buffs.duplicate()
	copy.safe_bonus = meta.safe_bonus
	copy.board_bonus = meta.board_bonus
	copy.belt_grants = meta.belt_grants.duplicate(true)
	copy.facility_levels = meta.facility_levels.duplicate(true)
	if meta.warehouse != null:
		copy.warehouse = Warehouse.new(meta.warehouse.page_size, -1, meta.warehouse.page_count())
	TechService.derive(copy, defs)
	var recipes := {}
	for d in defs:
		var def := d as TechDef
		if def != null and def.effect is TechRecipes:
			recipes[String(def.id)] = int(used.get(String(def.id), 0))
	var eff := view(copy)
	return {"why": "", "levels_seen": seen, "levels_used": _plain(used), "effects": eff, "recipe_levels": recipes,
		"stamp": stamp_of(seen, eff)}


## 把一份推导交给 meta 的派生字段（不碰等级与上交记录）。原等级在推导后变过 → [constant WHY_STALE]，什么也不动
static func apply(meta: MetaState, got: Dictionary) -> String:
	if meta == null:
		return WHY_NO_META
	if String(got.get("why", "x")) != "":
		return String(got.get("why", "x"))
	if _plain(meta.tech_levels) != got["levels_seen"]:
		return WHY_STALE
	var eff: Dictionary = got["effects"]
	var buffs: Array[StringName] = []
	for b in eff["tech_buffs"]:
		buffs.append(StringName(b))
	meta.tech_buffs = buffs
	meta.safe_bonus = eff["safe_bonus"]
	meta.board_bonus = eff["board_bonus"]
	meta.belt_grants = (eff["belt_grants"] as Dictionary).duplicate(true)
	meta.facility_levels = (eff["facility_levels"] as Dictionary).duplicate(true)
	if meta.warehouse != null:
		meta.warehouse.set_page_count(int(eff["warehouse_pages"]))
	return ""


static func stamp_of(levels: Dictionary, eff: Dictionary) -> String:
	return "%s|%s" % [JSON.stringify(_sorted(levels)), JSON.stringify(_sorted(eff))]


static func _plain(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = d[k]
	return out


static func _sorted(v: Variant) -> Variant:
	if v is Dictionary:
		var keys: Array = (v as Dictionary).keys()
		keys.sort_custom(func(a, b): return String(a) < String(b))
		var out: Array = []
		for k in keys:
			out.append([String(k), _sorted((v as Dictionary)[k])])
		return out
	if v is Vector2i:
		return [v.x, v.y]
	return v
