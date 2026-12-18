## MOD-255 宿主接点。只存开关（"mod255" = {cfg}）；旁听记录只在这一场内存里，不进存档（要回看的调用方自己存 entries）。
class_name Mod255Run
extends RefCounted

const KEY := "mod255"

const HOST_POINTS := [
	{"at": "core/run/modules/level_module.gd echo_def", "use": "只读：回响规则（OnStatusApplied 对手身上、本方施加；CooldownCadence 不吃急速；EchoStatus 层数）"},
	{"at": "core/battle/effects/echo_status.gd apply / effects/apply_status.gd give", "use": "只读：原印与回响都走 give，发 status_stacked / status_applied（source_side = 主人）"},
	{"at": "core/battle/rule_engine.gd evaluate / _trace", "use": "只读：回响规则的出手 / 冷却跳过记录（parent = 触发它的事件序号，ready_at）"},
	{"at": "battle entry (BattleSim.run_context)", "use": "接线时由开战处调 Mod255Echo.fight(ctx, sec, cfg)；关 / 非布尔 = 原样跑、不挂旁听"},
	{"at": "save / load", "use": "Mod255Run.save / restore（开关）"},
]


static func save(cfg: Mod255Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod255Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod255Config.from({})
	return Mod255Config.from(m["cfg"])
