## MOD-170：只读导出（不进存档）
class_name Mod170Run
extends RefCounted

const KEY := "mod170"


static func dump(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	if flow == null or flow.run == null:
		return {KEY: {}}
	return {KEY: {"plan": Mod170Trace.plan(flow, cfg), "trace_info": Mod170Trace.trace_info(flow, cfg)}}
