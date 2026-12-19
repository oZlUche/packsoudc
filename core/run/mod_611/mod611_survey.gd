## MOD-611：两张图 × 三种记法 × 四种搭法 × 五种动作，各开一次图走一趟，出总表与逐步表。视图由调用方造（core 不认识界面）。
class_name Mod611Survey
extends RefCounted

const SIM := preload("res://core/run/mod_611/mod611_sim.gd")


static func run_all(make_view: Callable, parent: Node) -> Array:
	var out: Array = []
	for m in SIM.maps():
		for setup in SIM.SETUPS:
			for variant in SIM.VARIANTS:
				for record in SIM.RECORDS:
					var r := SIM.run(make_view, parent, m, record, setup, variant)
					r["map"] = m.name
					r["sum"] = SIM.summary(r)
					out.append(r)
	return out


static func _v(v: Vector2) -> String:
	return "%d×%d" % [int(v.x), int(v.y)]


static func _row_text(row: Dictionary) -> String:
	return "%s %.0f" % [row.got, (row.drift as Vector2).length()]


## 总表：每行一次开图 + 一趟
static func table(runs: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| 图 | 搭法 | 动作 | 记法 | 开图时记的尺寸 | 首次实际改尺寸（判定 漂移） | 之后实际改尺寸 | 没实际改尺寸的几步 | 点击 | 往返漂移 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|")
	for r in runs:
		var s: Dictionary = r.sum
		out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %.1f |" % [r.map, r.setup, r.variant, r.record, _v(r.last_at_open),
			_row_text(s.first) if not (s.first as Dictionary).is_empty() else "—", "都对" if bool(s.later_ok) else "有跳",
			"都对" if bool(s.still_ok) else "有跳", "都中" if bool(s.hits_ok) else "有偏", (r.drift as Vector2).length()])
	return out


## 逐步表：指定的几次开图，每步的前后尺寸、缩放、中央对着的世界坐标、漂移、判定
static func steps(runs: Array, pick: Callable) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| 图 | 搭法 | 动作 | 记法 | 步 | 尺寸 | 缩放 | 中央世界坐标 前 → 后 | 漂移 | 判定 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|")
	for r in runs:
		if not pick.call(r):
			continue
		for row in r.rows:
			var b: Dictionary = row.before
			var a: Dictionary = row.after
			out.append("| %s | %s | %s | %s | %s | %s → %s | %.3f → %.3f | (%.0f, %.0f) → (%.0f, %.0f) | %.1f | %s%s |" % [r.map, r.setup, r.variant, r.record,
				row.step, _v(row.from), _v(row.to), b.zoom, a.zoom, b.anchor.x, b.anchor.y, a.anchor.x, a.anchor.y,
				(row.drift as Vector2).length(), row.got, "" if bool(row.ok) else "（应为 %s）" % row.want])
	return out


## 判对与否的计数：{记法: [首次对, 之后都对, 没改尺寸都对, 点击都中, 总数]}
static func tally(runs: Array) -> Dictionary:
	var out := {}
	for rec in SIM.RECORDS:
		out[rec] = [0, 0, 0, 0, 0]
	for r in runs:
		var t: Array = out[r.record]
		var s: Dictionary = r.sum
		t[0] += 1 if bool(s.first_ok) else 0
		t[1] += 1 if bool(s.later_ok) else 0
		t[2] += 1 if bool(s.still_ok) else 0
		t[3] += 1 if bool(s.hits_ok) else 0
		t[4] += 1
	return out
