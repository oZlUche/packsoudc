## MOD-232 宿主接点。只存开关（"mod232" = {cfg}）；明细不存，每次从原编译现算。
class_name Mod232Run
extends RefCounted

const KEY := "mod232"

const HOST_POINTS := [
	{"at": "core/battle/compiler.gd compile → load_assignments(board, fighters, active_faith)", "use": "只读：Mod232Load.table(board, spec, active) 取 spec.loads 为实际归属"},
	{"at": "ui/inventory/item_tooltip.gd（装载行 / 装在 / 另一把也压着）", "use": "改读 Mod232Load 行：spec 在时用实际归属，不再在没 spec 时拿不带参战集合的 load_assignments(board)"},
	{"at": "ui/inventory/inventory_view.gd（装载连线）", "use": "同上"},
	{"at": "save / load", "use": "Mod232Run.save / restore（开关）"},
]


static func save(cfg: Mod232Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod232Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod232Config.from({})
	return Mod232Config.from(m["cfg"])
