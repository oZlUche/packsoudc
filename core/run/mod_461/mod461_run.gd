## MOD-461 宿主接点。只存开关（"mod461" = {cfg}）；对照现算，不进存档；只读，不改宿主，不进试摆确认与撤销。
class_name Mod461Run
extends RefCounted

const KEY := "mod461"

const HOST_POINTS := [
	{"at": "core/inventory/grid_inventory.gd layout_copy", "use": "照抄格子表、开关、标签数组（拷）、准入函数（同一个）、置入序号、所选信仰"},
	{"at": "core/inventory/item_instance.gd layout_copy", "use": "同 UID、同定义资源，state 深拷贝"},
	{"at": "core/inventory/grid_inventory.gd place / remove / set_blocked", "use": "各盘各自改，发各自的信号"},
	{"at": "save / load", "use": "Mod461Run.save / restore（开关）"},
]


static func save(cfg: Mod461Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod461Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod461Config.from({})
	return Mod461Config.from(m["cfg"])
