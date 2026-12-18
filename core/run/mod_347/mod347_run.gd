## MOD-347 宿主接点。只存开关（"mod347" = {cfg}）；战斗日志与观看记录原样跟诊断包 / 存档走，明细现算，不进存档。
class_name Mod347Run
extends RefCounted

const KEY := "mod347"

const HOST_POINTS := [
	{"at": "core/run/calibration/battle_experience.gd decisive_window", "use": "只读：原双指针取最短时段；Mod347Window.enumerate 逐对独立重算并对照"},
	{"at": "core/run/calibration/battle_experience.gd analyze / _shown / _speed_at", "use": "原 analyze 照走一次；_shown 只按时段开头倍速算，Mod347Window.coverage 按事件流逐段算"},
	{"at": "core/run/calibration/viewing_session.gd note / to_dict", "use": "只读：events 里每件事带 wall / sim / speed；拖动与跳过记的是落点"},
	{"at": "ui/battle/battle_view.gd skip_to_end / seek（文件路径）", "use": "只读：跳过先把时刻设到末尾再发信号，seek 发的是目标时刻"},
	{"at": "save / load", "use": "Mod347Run.save / restore（开关）；日志与观看记录不改"},
]


static func save(cfg: Mod347Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod347Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod347Config.from({})
	return Mod347Config.from(m["cfg"])
