## MOD-447 宿主接点。只存开关（"mod447" = {cfg}）；逐次现算，不进存档；只读，不改宿主。
class_name Mod447Run
extends RefCounted

const KEY := "mod447"

const HOST_POINTS := [
	{"at": "core/enemies/enemy_kit.gd spec_of（inp.immune_buffs = def.immune_buffs）", "use": "敌人定义的免疫名单进编译输入"},
	{"at": "core/battle/compiler.gd compile（spec.immune_buffs = inp.immune_buffs.duplicate()）", "use": "编译进战斗单位（拷贝）"},
	{"at": "core/battle/battle_input_codec.gd encode / decode", "use": "回放编码往返"},
	{"at": "core/battle/combatant_runtime.gd from_spec / is_immune / apply_buff / has_element_aura", "use": "实战名单、免疫拦截与元素之躯"},
	{"at": "core/battle/effects/apply_status.gd give", "use": "施加前拦截、反应、满层刷新、实际增层与 on_apply"},
	{"at": "core/battle/battle_sim.gd run_context", "use": "固定种子实战"},
	{"at": "save / load", "use": "Mod447Run.save / restore（开关）"},
]


static func save(cfg: Mod447Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod447Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod447Config.from({})
	return Mod447Config.from(m["cfg"])
