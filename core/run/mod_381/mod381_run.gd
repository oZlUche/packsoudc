## MOD-381 宿主接点。只存开关（"mod381" = {cfg}）；逐件去向现算，不进存档；只在副本上扩容。
class_name Mod381Run
extends RefCounted

const KEY := "mod381"

const HOST_POINTS := [
	{"at": "core/meta/canteen.gd fit / _regrid / sizes / to_dict / from_dict", "use": "原入口照调（副本上）；Mod381Fit 前后按 UID 快照，独立推算原位留住的一组"},
	{"at": "core/run/game_flow.gd sync_canteen", "use": "只读：余件先进主仓库、放不下进待入库；正式接线归一线"},
	{"at": "core/inventory/grid_inventory.gd place / try_add / place_seq", "use": "只读：原样放回不盖新序号；新盘的置入计数"},
	{"at": "save / load", "use": "Mod381Run.save / restore（开关）"},
]


static func save(cfg: Mod381Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod381Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod381Config.from({})
	return Mod381Config.from(m["cfg"])
