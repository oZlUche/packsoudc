## MOD-416 宿主接点。只存开关（"mod416" = {cfg}）；逐表现核，不进存档；不登记新脚本。
class_name Mod416Run
extends RefCounted

const KEY := "mod416"

const HOST_POINTS := [
	{"at": "core/authoring/content_schema.gd available_types / make / registry_name_of / class_name_of / instance_is / array_element_class / empty_like", "use": "原入口照调；Mod416Types 逐表逐项双向对照"},
	{"at": "core/authoring/content_registries.gd tables / instantiate / has_type / type_names", "use": "只读：分层合表"},
	{"at": "core/effects/registry_lookup.gd / core/battle/effect_registry.gd / core/loot/loot_registry.gd / core/run/run_registry.gd", "use": "只读：各层登记表"},
	{"at": "save / load", "use": "Mod416Run.save / restore（开关）"},
]


static func save(cfg: Mod416Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod416Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod416Config.from({})
	return Mod416Config.from(m["cfg"])
