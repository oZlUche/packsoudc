## MOD-106：存档 = MOD-89 存档 + "mod106"（来源的未签收表）。旧档没有 = 空表。
class_name Mod106Run
extends RefCounted

const D := preload("res://core/run/mod_106/mod106_delivery.gd")

const KEY := "mod106"

const HOST_POINTS := [
	{"at": "an upgrade source (level up, battle reward, original upgrade entry)", "use": "Mod106Delivery.offer(src, {save, trip, source, opp, phase})"},
	{"at": "after each phase change and on entering the bag", "use": "Mod106Delivery.deliver(s, cfg31, src, inbox, cfg89, phase, ctx, sign_off)"},
	{"at": "interface off, the direct one in the bag", "use": "Mod106Delivery.pick_direct / skip_direct"},
	{"at": "save / load", "use": "Mod106Run.save(...) / Mod106Run.restore(d)"},
]


static func save(s: Dictionary, cfg31: Mod31Config, rec31: Dictionary, ib: Dictionary, cfg: Mod89Config, src: Dictionary) -> Dictionary:
	var d := Mod89Run.save(s, cfg31, rec31, ib, cfg)
	d[KEY] = src.duplicate(true)
	return d


static func _src(raw: Variant) -> Dictionary:
	var src := D.fresh()
	if not raw is Dictionary or not (raw as Dictionary).get("rows") is Array:
		return src
	src["seq"] = int((raw as Dictionary).get("seq", 0))
	for r in (raw as Dictionary)["rows"]:
		if not r is Dictionary or String((r as Dictionary).get("id", "")) == "":
			continue
		var row: Dictionary = (r as Dictionary).duplicate(true)
		row["seq"] = int(row.get("seq", 0))
		(src["rows"] as Array).append(row)
	return src


## [账本, MOD-31 配置, MOD-31 记录, 待领队, MOD-89 配置, 来源表]
static func restore(d: Dictionary) -> Array:
	var five := Mod89Run.restore(d)
	five.append(_src(d.get(KEY)))
	return five


static func round_trip(s: Dictionary, cfg31: Mod31Config, rec31: Dictionary, ib: Dictionary, cfg: Mod89Config, src: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(s, cfg31, rec31, ib, cfg, src))) as Dictionary)
