## MOD-245 宿主接点。只存开关（"mod245" = {cfg}）；明细只在这一场内存里，跨场不带。
class_name Mod245Run
extends RefCounted

const KEY := "mod245"

const HOST_POINTS := [
	{"at": "core/battle/battle_compiler.gd → CompiledItem.loaded / fed_uids", "use": "只读：Mod245Cycle.plan(spec, uid)；不重判归属（MOD-232）"},
	{"at": "core/battle/cadences/cycle_cadence.gd commit → rule_engine.gd _cycle_payload（ITEM_FIRED step / steps / next / ready_at）", "use": "只读：Mod245Tap 按杖开行"},
	{"at": "core/battle/effects/fire_loaded.gd apply → DealDamage.deal / ApplyStatus.give", "use": "只读：DAMAGE（cancelled）与 status_applied 记成这一下的伤害与施印"},
	{"at": "BattleSim.run_context 调用方", "use": "Mod245Cycle.fight(ctx, sec, watch, cfg)；已有 trace 时不挂"},
	{"at": "save / load", "use": "Mod245Run.save / restore（开关）"},
]


static func save(cfg: Mod245Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod245Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod245Config.from({})
	return Mod245Config.from(m["cfg"])
