## MOD-351 宿主接点。只存开关（"mod351" = {cfg}）；观看记录原样跟诊断包走，重算明细现算，不进存档。
class_name Mod351Run
extends RefCounted

const KEY := "mod351"

const HOST_POINTS := [
	{"at": "core/run/calibration/viewing_session.gd start / note / _advance", "use": "只读：原逐件事累加（失焦 > 教程停住 > 暂停 > 播放）；Mod351Clock.recount 用区间集合独立重算并量重叠"},
	{"at": "core/run/calibration/viewing_session.gd to_dict", "use": "原样落盘；Mod351Clock.readback 只凭 events 读回再重算"},
	{"at": "ui/game/battle_screen.gd _process / _notification / _close_viewing / _on_finished（文件路径）", "use": "只读：每帧比停住 / 在放的变化发 HOLD·PAUSE；揭晓后回放自停会再记一条 PAUSE"},
	{"at": "ui/battle/battle_view.gd hold / release / seek / skip_to_end / _finish（文件路径）", "use": "只读：教程停住同时把在放置假；seek 后停着；_finish 停播"},
	{"at": "save / load", "use": "Mod351Run.save / restore（开关）；观看记录不改"},
]


static func save(cfg: Mod351Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod351Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod351Config.from({})
	return Mod351Config.from(m["cfg"])
