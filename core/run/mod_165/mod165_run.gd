## MOD-165：只读导出（不进存档）
class_name Mod165Run
extends RefCounted

const KEY := "mod165"


static func dump(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	if flow == null or flow.meta == null:
		return {KEY: {}}
	return {KEY: {"held": Mod165Keepsake.held(flow), "abilities": Mod165Keepsake.abilities(flow),
		"tooltips": Mod165Keepsake.tooltips(flow, cfg), "notes": Mod165Keepsake.pending_notes(flow)}}
