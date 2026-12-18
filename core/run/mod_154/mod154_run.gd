## MOD-154：只读导出（不进存档）：两组成就的资格与开关
class_name Mod154Run
extends RefCounted

const KEY := "mod154"


static func dump(flow: GameFlow) -> Dictionary:
	if flow == null or flow.meta == null:
		return {KEY: {}}
	var v := Mod154Awards.view(flow)
	return {KEY: {"sw": v["sw"], "split": Mod154Awards.split(flow.achievement_defs), "rows": v["rows"], "will": v["will"]}}
