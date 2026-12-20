## MOD-635：表格。只排版，不判。
class_name Mod635Report
extends RefCounted


static func _ids(a: Dictionary) -> String:
	var k := a.keys()
	k.sort()
	return "—" if k.is_empty() else "、".join(PackedStringArray(k.map(func(x) -> String: return str(x))))


static func _lst(a: Array) -> String:
	return "—" if a.is_empty() else "、".join(PackedStringArray(a.map(func(x) -> String: return str(x))))


static func totals(rows: Array) -> Array:
	var out: Array = ["| 情形 | 视图 | 帧 | 误染帧（点） | 漏点帧 | 虚线穿点帧 | 贴得太近帧 | 交叉帧 | 剖不开帧 | 有提示的帧 | 平移切换分组 | 缩放间切换 | 同坐标最大差 | 配不上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for r in rows:
		for pair in [["原入口", r[1]], ["副本", r[2]]]:
			var t: Dictionary = pair[1]
			out.append("| %s | %s | %d | %d（%s） | %d | %d | %d | %d | %d | %d | %d | %d | %.3f | %d |" % [r[0], pair[0], t["frames"], t["misdye_frames"], _ids(t["misdye_pts"]),
				t["miss_frames"], t["dash_frames"], t["tight_frames"], t["cross_frames"], t["unfill_frames"], t["hint_frames"], t["switches"], t["zoom_switches"], t["drift_max"], t["drift_bad"]])
	return out


static func frames(rows: Array) -> Array:
	var out: Array = ["| 情形 | 视图 | 缩放 | 步 | 平移累计 | 误染 | 漏点 | 虚线穿点 | 贴得太近 | 交叉 | 剖不开 | 底色块 / 提示 | 分组 | 退成提示的原因 | 切换 | 同坐标差 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for r in rows:
		var m: Dictionary = r["m"]
		var off: Vector2 = r["off"]
		var d := float(r["drift"])
		out.append("| %s | %s | %.1f | %s | (%.1f, %.1f) | %s | %s | %s | %s | %d | %d | %d / %d | %s | %s | %s | %s |" % [r["case"], r["who"], float(r["zoom"]), r["step"], off.x, off.y,
			_lst(m["misdye"]), _lst(m["miss"]), _lst(m["dash"]), _lst(m["tight"]), m["cross"], m["unfill"], m["blocks"], m["hints"], "；".join(PackedStringArray(m["groups"])), _lst(m["whys"]),
			"平移切换" if r["switch"] else ("缩放切换" if r["zoom_switch"] else "—"), "配不上" if d < 0.0 else "%.3f" % d])
	return out
