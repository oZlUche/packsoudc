## MOD-239 宿主接点。只存开关（"mod239" = {cfg}）；旁听行只在这一场内存里，跨场不带（原 item_primed 也每场新建）。
class_name Mod239Run
extends RefCounted

const KEY := "mod239"

const HOST_POINTS := [
	{"at": "core/battle/effects/prime_next_hit.gd apply → combatant_runtime.gd prime", "use": "只读：Mod239Tap 在 trace.record 时看 item_primed 变化"},
	{"at": "core/battle/effects/deal_damage.gd primed → take_primed", "use": "只读：同上；预览一律用 Mod239Primed.peek，不调 take_primed"},
	{"at": "BattleSim.run_context 调用方（节点战斗 / 回放）", "use": "Mod239Primed.fight(ctx, sec, cfg)；已有 trace 时不挂（不覆盖原回放 trace）"},
	{"at": "save / load", "use": "Mod239Run.save / restore（开关）"},
]


static func save(cfg: Mod239Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod239Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod239Config.from({})
	return Mod239Config.from(m["cfg"])
