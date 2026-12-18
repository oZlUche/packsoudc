## MOD-161：只读导出（不进存档）
class_name Mod161Run
extends RefCounted

const KEY := "mod161"


static func dump(flow: GameFlow) -> Dictionary:
	if flow == null or flow.meta == null:
		return {KEY: {}}
	return {KEY: {"list": Mod161Ledger.list(flow), "migrate": Mod161Ledger.migrate_preview(flow), "skip": Mod161Ledger.can_skip(flow)}}
