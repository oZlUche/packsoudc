## MOD-160：只读导出（不进存档）
class_name Mod160Run
extends RefCounted

const KEY := "mod160"


static func dump(run: RunState) -> Dictionary:
	if run == null:
		return {KEY: {}}
	return {KEY: {"facts": Mod160Sets.facts(run), "stamp": Mod160Sets.stamp(run), "print": Mod160Sets.tracker_print(run)}}
