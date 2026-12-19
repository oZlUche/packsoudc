## MOD-357 宿主接点。只存开关（"mod357" = {cfg}）；复走的逐局明细现算，不进存档，不回写台子。
class_name Mod357Run
extends RefCounted

const KEY := "mod357"

const HOST_POINTS := [
	{"at": "core/run/calibration/insight_bench.gd play", "use": "原循环照走一次；Mod357Route.trace 照同一循环复走，无钩子时那一行逐字相同"},
	{"at": "core/run/calibration/insight_bench.gd _should_leave / _low / _nearest_exit / _nearest_unvisited / _path / _settle", "use": "只读调用；首次决定撤离那一刻记步数、操作数、估分、档位、体力与原因"},
	{"at": "core/run/calibration/insight_bench.gd _closed_exits / _skip（台子内部表）", "use": "复走时照原样写、走完照原样清；只在核对工具里碰"},
	{"at": "core/run/calibration/insight_bench.gd summarize", "use": "原公式再算一遍对照；另列开局成功、真撤离、卡住的分母"},
	{"at": "core/run/run_result.gd estimate / compute_score、core/run/score_rules.gd insight_for", "use": "只读：估分与档位"},
	{"at": "save / load", "use": "Mod357Run.save / restore（开关）"},
]


static func save(cfg: Mod357Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod357Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod357Config.from({})
	return Mod357Config.from(m["cfg"])
