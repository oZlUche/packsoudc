## MOD-173：候选存档段（按档位各存一份；原 MetaState 只有 coach_done，没有事实账）
class_name Mod173Run
extends RefCounted

const KEY := "mod173"


static func save_of(desk: Mod173Desk) -> Dictionary:
	return {KEY: desk.facts.to_dict() if desk != null else {}}


static func load_into(desk: Mod173Desk, saved: Dictionary) -> void:
	if desk != null:
		desk.facts = Mod173Facts.from_dict(saved.get(KEY, {}))
