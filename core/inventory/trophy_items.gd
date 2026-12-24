## 首领留下的七件大件（TROPHY-01）：哪张图是哪件。背包这边只认得它是大件（不叠放），麻烦都在一局那边（[TrophyModule]）
class_name TrophyItems
extends RefCounted

const OF_MAP := {
	&"free_mode": &"trophy_throne", &"clockwork_hourglass": &"trophy_pendulum", &"thunder_ridge": &"trophy_anvil",
	&"sunken_mine": &"trophy_heart", &"frozen_ford": &"trophy_slab", &"tangled_wood": &"trophy_ring", &"stranded_hulk": &"trophy_anchor",
}


static func is_trophy(def: ItemDef) -> bool:
	return def != null and OF_MAP.values().has(def.id)
