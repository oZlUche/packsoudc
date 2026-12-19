## MOD-476 宿主接点。只存开关（"mod476" = {cfg}）；对照现算，不进存档；只读，不改宿主，不重做搜索生成或战斗加成，不改词条池。
class_name Mod476Run
extends RefCounted

const KEY := "mod476"

const HOST_POINTS := [
	{"at": "core/inventory/item_affixes.gd room_possible", "use": "可取得的包（非独一、非封存；有收货标签时 has_any_tag 只看标签），占格数 ≥ 物品 + min_free，某朝向包围盒 ≤ 包 rot0 包围盒"},
	{"at": "core/inventory/item_affixes.gd candidates / _candidate_problem", "use": "db 为空时不查留白能否成立"},
	{"at": "core/inventory/grid_inventory.gd can_place_def / _touched_bags_accept", "use": "复核盘：真实轮廓；包收货按 has_tag（含材质）"},
	{"at": "data/authoring/balance/affix_rules.json candidates.room.min_free", "use": "实装余量"},
	{"at": "save / load", "use": "Mod476Run.save / restore（开关）"},
]


static func save(cfg: Mod476Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod476Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod476Config.from({})
	return Mod476Config.from(m["cfg"])
