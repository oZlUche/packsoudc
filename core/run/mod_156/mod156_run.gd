## MOD-156：只读导出（不进存档）
class_name Mod156Run
extends RefCounted

const KEY := "mod156"


static func dump(flow: GameFlow) -> Dictionary:
	if flow == null:
		return {KEY: {}}
	var s := Mod156Clear.status(flow)
	s.erase("stamp")
	return {KEY: s}
