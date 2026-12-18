## MOD-226 宿主接点。只存开关（"mod226" = {cfg}）；原因明细只在内存（原 last_reason 也不进存档），读档 / 新局重新 attach。
class_name Mod226Run
extends RefCounted

const KEY := "mod226"

const HOST_POINTS := [
	{"at": "core/run/map_travel.gd apply (clock.spend(last_cost, intent.kind))", "use": "relay.spend(last_cost, intent.kind); erosion.on_action after it unchanged"},
	{"at": "core/run/map_travel.gd wait (clock.spend(actions, reason))", "use": "relay.spend(actions, reason)"},
	{"at": "core/run/modules/growth_module.gd _on_advanced and other consumers", "use": "listen to relay.step(total, delta, reason, source) instead of reading last_reason()"},
	{"at": "RunState start / load (travel.clock)", "use": "relay.attach(run.travel.clock, cfg) each time"},
	{"at": "save / load", "use": "Mod226Run.save / restore (switch only)"},
]


static func save(cfg: Mod226Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod226Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod226Config.from({})
	return Mod226Config.from(m["cfg"])
