## MOD-337 宿主接点。只存开关（"mod337" = {cfg}）；包与内容物的 origin / rotation 原样在棋盘存档里，明细现算，不进存档。
class_name Mod337Run
extends RefCounted

const KEY := "mod337"

const HOST_POINTS := [
	{"at": "core/inventory/grid_inventory.gd to_local / to_global", "use": "只读照用：Mod337Local.look / project 拿同一件独立正逆变换逐格比"},
	{"at": "core/inventory/item_shape.gd cells_rotated / transform_point / untransform_point", "use": "只读：规范化平移；独立算法用一次纯旋转减整体最小角"},
	{"at": "core/inventory/grid_inventory.gd detach_bag / bag_fit_report / attach_bag_shedding", "use": "只在副本上走（from_dict(to_dict)）：Mod337Local.trial 按 UID 读回，原棋盘不动"},
	{"at": "ui/inventory/drag_layer.gd 拖包按 R", "use": "只读：拖拽中转包同样调 to_global"},
	{"at": "save / load", "use": "Mod337Run.save / restore（开关）；棋盘存读由 GridInventory.to_dict / from_dict"},
]


static func save(cfg: Mod337Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod337Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod337Config.from({})
	return Mod337Config.from(m["cfg"])
