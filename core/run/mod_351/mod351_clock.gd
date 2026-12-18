## MOD-351：回放观看计时的独立重算。
##
## 原 ViewingSession 逐件事累加（失焦 > 教程停住 > 暂停 > 播放，一段只进一格）。这里换一种算法：
## 把「失焦」「教程停住」「没在放」各自拼成区间集合，再用集合运算分格、量重叠，揭晓前后分开。
## 时间线格式（毫秒原值，和宿主 note 收到的一样）：
##   {"start": {"battle_id", "sim", "speed", "ms", "playing", "before"}, "notes": [{"kind", "sim", "ms", "data"}]}
## 只核计时、提示停留与离开时间；不判伤害片段覆盖，也不判玩家看懂没有。不改宿主、不写盘。
class_name Mod351Clock
extends RefCounted

const VS := preload("res://core/run/calibration/viewing_session.gd")

const TOL := 0.000001
## 和原 to_dict 逐项对照的字段（秒或计数）
const FIELDS := ["presentation_elapsed", "wall_to_reveal", "linger_after_reveal", "wall_total",
	"paused_sec", "held_sec", "unfocused_sec", "skipped", "skip_at_sim", "seeks", "revealed", "left"]


## 用原 ViewingSession 照时间线记一遍，返回它的 to_dict（原样，不加工）
static func replay(timeline: Dictionary) -> Dictionary:
	var v := VS.new()
	var s: Variant = timeline.get("start", null)
	if s is Dictionary:
		var st: Dictionary = s
		v.start(String(st.get("battle_id", "")), float(st.get("sim", 0.0)), float(st.get("speed", 1.0)),
			int(st.get("ms", 0)), bool(st.get("playing", true)), st.get("before", {}) as Dictionary)
	for n in timeline.get("notes", []):
		var row: Dictionary = n
		v.note(String(row.get("kind", "")), float(row.get("sim", 0.0)), int(row.get("ms", 0)), row.get("data", {}) as Dictionary)
	return v.to_dict()


# ---- 区间集合（[a, b) 毫秒，已排序、不相交） ----

static func _merge(spans: Array) -> Array:
	var sorted := spans.filter(func(p: Array) -> bool: return int(p[1]) > int(p[0]))
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var out: Array = []
	for p in sorted:
		if not out.is_empty() and int(p[0]) <= int(out[-1][1]):
			out[-1][1] = maxi(int(out[-1][1]), int(p[1]))
		else:
			out.append([int(p[0]), int(p[1])])
	return out


static func _union(a: Array, b: Array) -> Array:
	return _merge(a + b)


static func _inter(a: Array, b: Array) -> Array:
	var out: Array = []
	for p in a:
		for q in b:
			var lo := maxi(int(p[0]), int(q[0]))
			var hi := mini(int(p[1]), int(q[1]))
			if hi > lo:
				out.append([lo, hi])
	return _merge(out)


static func _clip(a: Array, lo: int, hi: int) -> Array:
	return _inter(a, [[lo, hi]])


static func _length(a: Array) -> int:
	var n := 0
	for p in a:
		n += int(p[1]) - int(p[0])
	return n


static func _sec(ms: int) -> float:
	return ms / 1000.0


## 独立重算。返回各时长（秒）、揭晓前后拆分、重叠量、提示停留、异常计数
static func recount(timeline: Dictionary) -> Dictionary:
	var s: Variant = timeline.get("start", null)
	if not (s is Dictionary):
		return {"status": "no_start", "events": 0}
	var st: Dictionary = s
	var t0 := int(st.get("ms", 0))
	var clock := t0
	var since_pause := -1 if bool(st.get("playing", true)) else t0
	var since_hold := -1
	var since_out := -1
	var pauses: Array = []
	var holds: Array = []
	var outs: Array = []
	var reveal := -1
	var leave := -1
	var reveal_notes := 0
	var after_leave := 0
	var clock_back := 0
	var kept := 0
	var seeks := 0
	var skip_at: Variant = null
	var speeds: Array = [{"ms": t0, "speed": st.get("speed", null)}]
	var hints: Array = []
	var open := -1
	var orphan_end := 0
	for n in timeline.get("notes", []):
		var row: Dictionary = n
		if leave >= 0:
			after_leave += 1
			continue
		var ms := int(row.get("ms", 0))
		if ms < clock:
			clock_back += 1
		clock = maxi(clock, ms)
		var kind := String(row.get("kind", ""))
		if kind == VS.REVEAL:
			reveal_notes += 1
			if reveal >= 0:
				continue
			reveal = clock
		kept += 1
		match kind:
			VS.PLAY:
				if since_pause >= 0:
					pauses.append([since_pause, clock])
					since_pause = -1
			VS.PAUSE:
				if since_pause < 0:
					since_pause = clock
			VS.HOLD:
				if since_hold < 0:
					since_hold = clock
			VS.RELEASE:
				if since_hold >= 0:
					holds.append([since_hold, clock])
					since_hold = -1
			VS.FOCUS_OUT:
				if since_out < 0:
					since_out = clock
			VS.FOCUS_IN:
				if since_out >= 0:
					outs.append([since_out, clock])
					since_out = -1
			VS.SPEED:
				speeds.append({"ms": clock, "speed": (row.get("data", {}) as Dictionary).get("speed", null)})
			VS.SEEK:
				seeks += 1
			VS.SKIP:
				if skip_at == null:
					skip_at = float(row.get("sim", 0.0))
			VS.HINT:
				if open >= 0:
					hints[open]["status"] = "replaced"
				hints.append({"id": String((row.get("data", {}) as Dictionary).get("id", "")), "ms": clock, "dwell": null, "status": "open"})
				open = hints.size() - 1
			VS.HINT_END:
				if open >= 0:
					hints[open]["dwell"] = _sec(clock - int(hints[open]["ms"]))
					hints[open]["status"] = "closed"
					open = -1
				else:
					orphan_end += 1
			VS.LEAVE:
				leave = clock
	var stop := clock
	if since_pause >= 0:
		pauses.append([since_pause, stop])
	if since_hold >= 0:
		holds.append([since_hold, stop])
	if since_out >= 0:
		outs.append([since_out, stop])
	if open >= 0 and leave >= 0:
		hints[open]["status"] = "open_at_leave"
	var U := _merge(outs)
	var H := _merge(holds)
	var P := _merge(pauses)
	var cut := reveal if reveal >= 0 else stop
	var parts := {}
	for side in [["before", t0, cut], ["after", cut, stop]]:
		var lo: int = side[1]
		var hi: int = side[2]
		var u := _clip(U, lo, hi)
		var h := _clip(H, lo, hi)
		var p := _clip(P, lo, hi)
		var uh := _union(u, h)
		var all := _union(uh, p)
		parts[side[0]] = {
			"span": _sec(hi - lo),
			"unfocused": _sec(_length(u)),
			"held": _sec(_length(h) - _length(_inter(h, u))),
			"paused": _sec(_length(p) - _length(_inter(p, uh))),
			"active": _sec((hi - lo) - _length(all)),
			"overlap_pause_out": _sec(_length(_inter(p, u))),
			"overlap_hold_out": _sec(_length(_inter(h, u))),
			"overlap_hold_pause": _sec(_length(_inter(h, p))),
		}
	var b: Dictionary = parts["before"]
	var a: Dictionary = parts["after"]
	return {
		"status": "ok", "events": kept, "t0": t0, "stop": stop,
		"presentation_elapsed": (b["active"] as Variant) if reveal >= 0 else null,
		"wall_to_reveal": (_sec(reveal - t0) as Variant) if reveal >= 0 else null,
		"linger_after_reveal": (_sec(leave - reveal) as Variant) if reveal >= 0 and leave >= 0 else null,
		"wall_total": (_sec(leave - t0) as Variant) if leave >= 0 else null,
		"paused_sec": float(b["paused"]) + float(a["paused"]),
		"held_sec": float(b["held"]) + float(a["held"]),
		"unfocused_sec": float(b["unfocused"]) + float(a["unfocused"]),
		"skipped": skip_at != null, "skip_at_sim": skip_at, "seeks": seeks,
		"revealed": reveal >= 0, "left": leave >= 0,
		"before_reveal": b, "after_reveal": a,
		"reveal_notes": reveal_notes, "after_leave": after_leave, "clock_back": clock_back, "orphan_hint_end": orphan_end,
		"speeds": speeds, "hints": hints,
	}


static func _same(x: Variant, y: Variant) -> bool:
	if x == null or y == null:
		return x == null and y == null
	if x is bool or y is bool:
		return bool(x) == bool(y)
	return absf(float(x) - float(y)) <= TOL


## 原 to_dict 与独立重算逐项对照。diffs 列字段名；hints 逐条对 id 与停留
static func compare(orig: Dictionary, mine: Dictionary) -> Dictionary:
	var diffs: Array = []
	var rows: Array = []
	for f in FIELDS:
		var o: Variant = orig.get(f, null)
		var m: Variant = mine.get(f, null)
		var ok := _same(o, m)
		rows.append({"field": f, "orig": o, "mine": m, "ok": ok})
		if not ok:
			diffs.append(f)
	var oh: Array = orig.get("hints", [])
	var mh: Array = mine.get("hints", [])
	if oh.size() != mh.size():
		diffs.append("hints.size")
	else:
		for i in oh.size():
			if String(oh[i].get("id", "")) != String(mh[i]["id"]) or not _same(oh[i].get("dwell", null), mh[i]["dwell"]):
				diffs.append("hints[%d]" % i)
	return {"diffs": diffs, "rows": rows}


## 落盘那份读回：只凭 events（秒）还原时间线。缺 events / 坏行如实计数
static func from_saved(saved: Dictionary) -> Dictionary:
	var ev: Variant = saved.get("events", null)
	if not (ev is Array) or (ev as Array).is_empty():
		return {"status": "no_events", "timeline": {}, "bad_rows": 0, "ms_exact": true}
	var rows: Array = ev
	var first: Dictionary = rows[0]
	if String(first.get("kind", "")) != VS.START:
		return {"status": "no_start_row", "timeline": {}, "bad_rows": 0, "ms_exact": true}
	var bad := 0
	var exact := true
	var notes: Array = []
	for i in range(1, rows.size()):
		var r: Variant = rows[i]
		if not (r is Dictionary) or not (r as Dictionary).has("wall") or not (r as Dictionary).has("kind"):
			bad += 1
			continue
		var d: Dictionary = r
		var w := float(d["wall"]) * 1000.0
		if absf(w - roundf(w)) > 0.001:
			exact = false
		var data := d.duplicate()
		for k in ["kind", "wall", "sim"]:
			data.erase(k)
		notes.append({"kind": String(d["kind"]), "sim": float(d.get("sim", 0.0)), "ms": int(roundf(w)), "data": data})
	var tl := {"start": {"battle_id": String(saved.get("battle_id", "")), "sim": float(saved.get("simulation_duration", 0.0)),
		"speed": first.get("speed", 1.0), "ms": 0, "playing": bool(first.get("playing", true)), "before": saved.get("before", {})},
		"notes": notes}
	return {"status": "ok", "timeline": tl, "bad_rows": bad, "ms_exact": exact}


## 读回核对：原 to_dict 过一遍 JSON，再从落盘 events 独立重算，和落盘数字比
static func readback(orig: Dictionary) -> Dictionary:
	var back: Variant = JSON.parse_string(JSON.stringify(orig))
	if not (back is Dictionary):
		return {"status": "parse_failed", "diffs": ["json"]}
	var fs := from_saved(back)
	if String(fs["status"]) != "ok":
		return {"status": fs["status"], "diffs": [], "bad_rows": fs["bad_rows"]}
	var mine := recount(fs["timeline"])
	var cmp := compare(back, mine)
	return {"status": "ok", "diffs": cmp["diffs"], "bad_rows": fs["bad_rows"], "ms_exact": fs["ms_exact"], "mine": mine}


## 一份时间线的全套明细。开关关 / 写坏：只返回原记录（原 ViewingSession 照走）
static func look(timeline: Dictionary, cfg: Variant = {}) -> Dictionary:
	var orig := replay(timeline)
	var why := Mod351Config.from(cfg).why()
	if why != "":
		return {"why": why, "orig": orig}
	var mine := recount(timeline)
	var cmp := compare(orig, mine) if String(mine["status"]) == "ok" else {"diffs": [], "rows": []}
	var notes: Array = []
	if String(mine["status"]) == "ok":
		var a: Dictionary = mine["after_reveal"]
		if float(a["paused"]) + float(a["held"]) + float(a["unfocused"]) > TOL:
			notes.append("原 paused_sec / held_sec / unfocused_sec 含揭晓后到离开的时间；揭晓前另列在 before_reveal")
		if int(mine["clock_back"]) > 0:
			notes.append("墙钟回退 %d 次：原记录把回退后的那段重算一遍，这里按已到过的最大时刻算" % int(mine["clock_back"]))
		for h in mine["hints"]:
			if String(h["status"]) == "replaced":
				notes.append("提示 %s 未收就来了下一条：原记录停留留空" % String(h["id"]))
	return {"why": "", "orig": orig, "mine": mine, "compare": cmp, "readback": readback(orig), "notes": notes,
		"claim": "只核计时：停留不等于读了，观看时长不等于看懂", "reference_only": true}
