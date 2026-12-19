## MOD-358 宿主接点。只存开关（"mod358" = {cfg}）；逐 id 来源与未到点现算，不进存档，不改清单。
class_name Mod358Run
extends RefCounted

const KEY := "mod358"

const HOST_POINTS := [
	{"at": "core/run/calibration/slice_audit.gd check_static", "use": "原样调用，问题行并列；Mod358Slice.sources 另算每个 id 的静态来源"},
	{"at": "core/run/calibration/slice_audit.gd walk / _settle / _path / _visible_ids", "use": "原 walk 照走一次；Mod358Slice.walk 照同一流程复走，见过的 id 集合须相同，多记首处来源与未到点"},
	{"at": "core/run/calibration/slice_audit.gd run_all / entries", "use": "只读：开局入口照原（不带预设 + 章节预设套）"},
	{"at": "core/map/map_source.gd _resolve_preset、core/map/map_generator.gd validate_common", "use": "只读：改图副本先过通用校验，过不了的图整局走开不了局"},
	{"at": "save / load", "use": "Mod358Run.save / restore（开关）"},
]


static func save(cfg: Mod358Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod358Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod358Config.from({})
	return Mod358Config.from(m["cfg"])
