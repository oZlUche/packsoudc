## MOD-459 宿主接点。只存开关（"mod459" = {cfg}）；试算对照现算，不进存档；只读，不改宿主，不做交易。
class_name Mod459Run
extends RefCounted

const KEY := "mod459"

const HOST_POINTS := [
	{"at": "core/inventory/grid_inventory.gd room_for", "use": "格子副本上逐件试放，数能收几件；试算号覆盖正式号"},
	{"at": "core/inventory/grid_inventory.gd find_first_fit / try_add", "use": "行优先、每格先 rot0 再试其他朝向"},
	{"at": "core/inventory/item_instance.gd create", "use": "正式号自增（试算每试一件也取一个）"},
	{"at": "save / load", "use": "Mod459Run.save / restore（开关）"},
]


static func save(cfg: Mod459Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod459Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod459Config.from({})
	return Mod459Config.from(m["cfg"])
