## MOD-365 宿主接点。只存开关（"mod365" = {cfg}）；清单与行的回读对照现算，不进存档，只写本卡临时目录。
class_name Mod365Run
extends RefCounted

const KEY := "mod365"

const HOST_POINTS := [
	{"at": "core/run/calibration/experiment_manifest.gd make / stamp / new_id / canonical_hash / content_hash", "use": "原入口照调；Mod365Manifest 独立重算摘要、回读清单与行、分开每次生成与可复现部分"},
	{"at": "core/run/calibration/balance_experiment.gd execute / write（manifest.json、cases.jsonl 的写法）", "use": "只读：照它的写法在临时目录写清单与行再回读"},
	{"at": "core/run/calibration/calibration_recorder.gd current_source / snapshot / record_run", "use": "只读：来源从命令行或环境变量来，不核是否在五类里"},
	{"at": "core/run/calibration/build_info.gd id / engine", "use": "只读：构建标识进程内缓存"},
	{"at": "save / load", "use": "Mod365Run.save / restore（开关）"},
]


static func save(cfg: Mod365Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod365Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod365Config.from({})
	return Mod365Config.from(m["cfg"])
