## MOD-150：给存档旁路看的账（只读输出，不进存档）：本趟开关 + 前后差异行
class_name Mod150Run
extends RefCounted

const KEY := "mod150"


static func dump(g: Mod150Growth) -> Dictionary:
	if g == null or g.run == null:
		return {KEY: {}}
	return {KEY: {"cfg": Mod150Config.of(g.run), "rows": g.rows.duplicate(true), "total": Mod150Growth._total_of(g.run)}}
