## MOD-166：只读导出（不进存档）
class_name Mod166Run
extends RefCounted

const KEY := "mod166"


static func dump(flow: GameFlow) -> Dictionary:
	if flow == null or flow.slots == null or flow.run == null:
		return {KEY: {}}
	return {KEY: Mod166Source.check("%s/%d" % [flow.slots.root, flow.slot], flow.run.run_id, flow.buff_defs)}
