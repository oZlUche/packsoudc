## MOD-466 宿主接点。只存开关（"mod466" = {cfg}）；对照现算，不进存档；只读，不改宿主，不碰仓库分页或全局编号。
class_name Mod466Run
extends RefCounted

const KEY := "mod466"

const HOST_POINTS := [
	{"at": "core/inventory/grid_inventory.gd from_dict", "use": "两轴都 > 0 才覆盖；先包后物；原位放不回 → 覆盖进待改放 / 交给接收数组 / 告警丢弃"},
	{"at": "core/inventory/grid_inventory.gd from_dict（待改放）", "use": "try_add 第一个空位，再逐行 grow_rows(1) 最多 RESCUE_ROWS 行；放下告警加了几行，放不下交出或告警丢弃"},
	{"at": "core/inventory/grid_inventory.gd find_first_fit / can_place_def", "use": "行优先、每格按朝向次序；包与物分开判地形"},
	{"at": "core/inventory/grid_inventory.gd to_dict", "use": "重存（uid 升序）"},
	{"at": "save / load", "use": "Mod466Run.save / restore（开关）"},
]


static func save(cfg: Mod466Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod466Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod466Config.from({})
	return Mod466Config.from(m["cfg"])
