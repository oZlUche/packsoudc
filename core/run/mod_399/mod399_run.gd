## MOD-399 宿主接点。只存开关（"mod399" = {cfg}）；来源现算，不进存档；不改定义或模板。
class_name Mod399Run
extends RefCounted

const KEY := "mod399"

const HOST_POINTS := [
	{"at": "core/text/text_params.gd of / _collect / _put / _type_of", "use": "原入口照调；Mod399Params 独立走一遍字段后逐键对照"},
	{"at": "core/text/text_template.gd render / option_context", "use": "只读：渲染照调，看哪些记号原样留下"},
	{"at": "core/text/names.gd description_of", "use": "只读：说明文字的正式入口"},
	{"at": "data/events, data/characters, data/run_buffs, data/difficulties", "use": "只读：仓内通用资源，只扫不改"},
	{"at": "save / load", "use": "Mod399Run.save / restore（开关）"},
]


static func save(cfg: Mod399Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod399Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod399Config.from({})
	return Mod399Config.from(m["cfg"])
