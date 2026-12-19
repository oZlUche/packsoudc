## MOD-483 宿主接点。只存开关（"mod483" = {cfg}）；对照现算，不进存档；只读，不改宿主，不动激活来源和抽选。
class_name Mod483Run
extends RefCounted

const KEY := "mod483"

const HOST_POINTS := [
	{"at": "core/run/run_buffs.gd context / apply_loot", "use": "逐个定义、逐个效果：局内只施加 RunEffect，掉落只施加 LootEffect；非定义槽跳过"},
	{"at": "core/run/run_buffs.gd combat_mods / combat_rules", "use": "按列表顺序接起每个定义的 mods / rules（返回新数组，元素与定义同一对象）"},
	{"at": "core/run/run_buffs.gd load_all", "use": "资产目录里的增益定义"},
	{"at": "save / load", "use": "Mod483Run.save / restore（开关）"},
]


static func save(cfg: Mod483Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod483Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod483Config.from({})
	return Mod483Config.from(m["cfg"])
