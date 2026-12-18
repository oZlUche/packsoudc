## MOD-163：只读导出（不进存档）
class_name Mod163Run
extends RefCounted

const KEY := "mod163"


static func dump(cfg: Variant = {}) -> Dictionary:
	var r := Mod163Keys.resolve(cfg)
	var steps: Array = []
	for s in Mod163Steps.STEPS:
		steps.append({"id": s["id"], "candidate": Mod163Steps.decide(r, s["id"]), "host": Mod163Steps.host(r, s["id"])})
	return {KEY: {"keys": r, "steps": steps, "diff": Mod163Steps.differences(r)}}
