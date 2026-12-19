## MOD-374 宿主接点。只存开关（"mod374" = {cfg}）；逐件去向现算，不进存档；只在营地副本上烤。
class_name Mod374Run
extends RefCounted

const KEY := "mod374"

const HOST_POINTS := [
	{"at": "core/run/roast.gd is_raw_meat / roast_id / roast_pantry", "use": "原入口照调（营地副本上）；Mod374Pantry 前后快照按 UID 重建去向，独立推算对照"},
	{"at": "core/meta/meta_state.gd stash_item / allocate_uid / to_dict / from_dict", "use": "只读：成品进仓与编号；副本靠存档往返"},
	{"at": "ui/game/canteen_panel.gd roast（食堂页【烤肉】）", "use": "只读：正式接线与提示归一线"},
	{"at": "save / load", "use": "Mod374Run.save / restore（开关）"},
]


static func save(cfg: Mod374Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod374Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod374Config.from({})
	return Mod374Config.from(m["cfg"])
