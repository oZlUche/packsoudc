## MOD-158：只读导出（不进存档）
class_name Mod158Run
extends RefCounted

const KEY := "mod158"


static func dump(flow: GameFlow) -> Dictionary:
	if flow == null or flow.run == null:
		return {KEY: {}}
	return {KEY: {"status": Mod158Return.status(flow), "preview": Mod158Return.preview(flow)}}
