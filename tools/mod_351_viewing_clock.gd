## MOD-351 对照表：手算时间表逐场景列原 ViewingSession 与独立重算的各时长、差异和读回结果。
## godot --headless --path . --script res://tools/mod_351_viewing_clock.gd -- --out <文件>
extends SceneTree

const VS := preload("res://core/run/calibration/viewing_session.gd")
const C := preload("res://core/run/mod_351/mod351_clock.gd")


static func _tl(rows: Array, t0: int = 0) -> Dictionary:
	var notes: Array = []
	for r in rows:
		notes.append({"kind": r[0], "ms": int(r[1]), "sim": float(r[2]) if r.size() > 2 else 0.0, "data": r[3] if r.size() > 3 else {}})
	return {"start": {"battle_id": "tool", "sim": 10.0, "speed": 1.0, "ms": t0, "playing": true, "before": {}}, "notes": notes}


static func _cases() -> Array:
	return [
		["暂停叠失焦", _tl([[VS.PAUSE, 1000], [VS.FOCUS_OUT, 2000], [VS.PLAY, 3000], [VS.FOCUS_IN, 4000], [VS.REVEAL, 5000], [VS.LEAVE, 6000]])],
		["停住中回焦", _tl([[VS.HOLD, 1000], [VS.PAUSE, 1000], [VS.FOCUS_OUT, 1500], [VS.FOCUS_IN, 2000], [VS.RELEASE, 3000], [VS.PLAY, 3000], [VS.REVEAL, 4000], [VS.LEAVE, 4000]])],
		["变速与回跳", _tl([[VS.SPEED, 1000, 1.0, {"speed": 2.0}], [VS.SEEK, 2000, 1.0, {"to": 1.0}], [VS.PAUSE, 2000], [VS.PLAY, 2500], [VS.REVEAL, 4000], [VS.LEAVE, 4500]])],
		["重复揭晓", _tl([[VS.REVEAL, 3000], [VS.PAUSE, 3000], [VS.SEEK, 3500], [VS.REVEAL, 4000], [VS.LEAVE, 5000]])],
		["跳过", _tl([[VS.SKIP, 2000, 10.001], [VS.REVEAL, 2000, 10.001], [VS.PAUSE, 2000], [VS.LEAVE, 2600]])],
		["未揭晓离开 + 离开后追加", _tl([[VS.PAUSE, 1000], [VS.HINT, 1500, 0.0, {"id": "r"}], [VS.LEAVE, 3000], [VS.PLAY, 4000], [VS.REVEAL, 5000]])],
		["大起点 1 毫秒段", _tl([[VS.PAUSE, 1234568], [VS.PLAY, 1234569], [VS.REVEAL, 1235566], [VS.LEAVE, 1235567]], 1234567)],
		["提示顶掉", _tl([[VS.HINT, 1000, 0.0, {"id": "a"}], [VS.HINT, 2000, 0.0, {"id": "b"}], [VS.HINT_END, 2500], [VS.REVEAL, 3000], [VS.LEAVE, 3000]])],
		["没离开", _tl([[VS.PAUSE, 1000]])],
		["墙钟回退（防御）", _tl([[VS.PAUSE, 2000], [VS.PLAY, 1500], [VS.REVEAL, 3000], [VS.LEAVE, 3000]])],
	]


static func _f(x: Variant) -> String:
	return "null" if x == null else ("%.3f" % float(x))


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		out = args[i + 1]
	var lines: Array[String] = ["# MOD-351 观看计时对照", "",
		"每格「原 / 重算」，单位秒；揭晓前暂停与揭晓后暂停另列。", "",
		"| 场景 | 实际观看 | 到揭晓 | 揭晓后 | 合计 | 暂停 | 停住 | 失焦 | 揭晓前暂停 | 揭晓后暂停 | 重叠（暂停·失焦 / 停住·暂停 / 停住·失焦） | 差异 | 读回 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for c in _cases():
		var l := C.look(c[1])
		var o: Dictionary = l["orig"]
		var m: Dictionary = l["mine"]
		var b: Dictionary = m["before_reveal"]
		var a: Dictionary = m["after_reveal"]
		var cells: Array[String] = [String(c[0])]
		for f in ["presentation_elapsed", "wall_to_reveal", "linger_after_reveal", "wall_total", "paused_sec", "held_sec", "unfocused_sec"]:
			cells.append("%s / %s" % [_f(o[f]), _f(m[f])])
		cells.append(_f(b["paused"]))
		cells.append(_f(a["paused"]))
		cells.append("%s / %s / %s" % [_f(b["overlap_pause_out"]), _f(b["overlap_hold_pause"]), _f(b["overlap_hold_out"])])
		var diffs: Array = l["compare"]["diffs"]
		cells.append("无" if diffs.is_empty() else ", ".join(PackedStringArray(diffs)))
		var rb: Dictionary = l["readback"]
		cells.append(String(rb["status"]) + ("" if (rb["diffs"] as Array).is_empty() else " " + ", ".join(PackedStringArray(rb["diffs"]))))
		lines.append("| " + " | ".join(PackedStringArray(cells)) + " |")
	var text := "\n".join(PackedStringArray(lines)) + "\n"
	print(text)
	if out != "":
		var fa := FileAccess.open(out, FileAccess.WRITE)
		if fa != null:
			fa.store_string(text)
			fa.close()
	quit(0)
