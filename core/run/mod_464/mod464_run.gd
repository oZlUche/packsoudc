## MOD-464 宿主接点。只存开关（"mod464" = {cfg}）；去向对照现算，不进存档；只读，不改宿主，不做返营结算。
class_name Mod464Run
extends RefCounted

const KEY := "mod464"

const HOST_POINTS := [
	{"at": "core/inventory/inventory_service.gd transfer_all_prefer", "use": "先包后件；余件按占格数从大到小，先首选后备用，两边都收不下留在来源"},
	{"at": "core/inventory/inventory_service.gd _take_order / _take_one / _take_bag_apart", "use": "排序、逐件试、带东西的包摘下包先走"},
	{"at": "core/inventory/inventory_service.gd transfer_auto", "use": "单件搬运（扎根的不搬）"},
	{"at": "save / load", "use": "Mod464Run.save / restore（开关）"},
]


static func save(cfg: Mod464Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod464Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod464Config.from({})
	return Mod464Config.from(m["cfg"])
