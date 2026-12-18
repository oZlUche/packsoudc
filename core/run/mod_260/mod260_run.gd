## MOD-260 宿主接点。只存开关（"mod260" = {cfg}）；预览与读回都在影子上算，不写档、不动原件、不耗 UID。
class_name Mod260Run
extends RefCounted

const KEY := "mod260"

const HOST_POINTS := [
	{"at": "core/inventory/item_stash.gd next_free_spot / insert / spot_entry / read_spot / read_tilt / from_dict", "use": "只读：原落点、斜度、自动铺放的顺序与满地回退（影子里照原样跑）"},
	{"at": "ui 地层（画地上的那一层：设 cell_norm / avoid，画面层弹开）", "use": "接线时把地层当前的 cell_norm 与 avoid 传给 Mod260Ground.preview / read（核心层不碰撞，画面层照旧）"},
	{"at": "run.storage（地上）与各存档点（ItemStash.to_dict）", "use": "读回前调 Mod260Ground.read(存档) 看每件落哪、哪些重铺、哪行缺定义"},
	{"at": "save / load", "use": "Mod260Run.save / restore（开关）"},
]


static func save(cfg: Mod260Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod260Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod260Config.from({})
	return Mod260Config.from(m["cfg"])
