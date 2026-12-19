## MOD-428：回放跳转时的冷却遮罩与就绪显示。
## 从回放记录（BattleResult.initial 的首个就绪 + ITEM_FIRED / ITEM_SKIPPED 的 ready_at）独立排出每件道具的冷却轮次，
## 按播放时刻复算进度、可见扇形起止角、方向与消失原因；几何（CooldownClock.sector 的点）与回放里遮罩的实际状态（CooldownOverlay）分列。
## 只读：不改出手调度，不改绘制。
class_name Mod428Mask
extends RefCounted

const K := preload("res://core/run/mod_428/mod428_keys.gd")
const EPS := 0.0001


## 一方的冷却记录：uid → [[记于何时, 开始, 就绪], ...]（开战那条记于 0、从 0 开始）
static func notes_of(result: BattleResult, side: int) -> Dictionary:
	var out := {}
	var cds: Array = result.initial.get("cooldowns", [])
	var raw: Dictionary = cds[side] if side < cds.size() else {}
	for uid in raw:
		out[int(uid)] = [[0.0, 0.0, StatMath.to_float(int(raw[uid]))]]
	for e in result.log:
		var ev := e as BattleEvent
		if ev.side != side or not (ev.name == BattleEvent.ITEM_FIRED or ev.name == BattleEvent.ITEM_SKIPPED) or not ev.payload.has("ready_at"):
			continue
		var at := StatMath.to_float(ev.time)
		(out.get_or_add(ev.get_int(&"uid"), []) as Array).append([at, at, StatMath.to_float(ev.get_int(&"ready_at"))])
	return out


## 播到 t 时这件道具在走的那一轮：[开始, 就绪]。记于 t 及以前的都算（同一刻的事件放完才停）；
## 周期更短、且当前一轮还没走完的那条不接（一件多条冷却只跟最长的）
static func cycle_at(notes: Array, t: float) -> Array:
	var cur: Array = []
	for n in notes:
		if float(n[0]) > t:
			break
		var at := float(n[1])
		var ready_ := float(n[2])
		if not cur.is_empty() and (ready_ - at) + EPS < float(cur[1]) - float(cur[0]) and at + EPS < float(cur[1]):
			continue
		cur = [at, ready_]
	return cur


## 独立复算：进度、是否可见、起止角（度，屏幕坐标 y 向下，角度增大 = 顺时针）、扫过的角度、消失原因
static func expect(cycle: Array, t: float) -> Dictionary:
	if cycle.is_empty():
		return {"p": 1.0, "visible": false, "why": "no_cycle"}
	var a := float(cycle[0])
	var b := float(cycle[1])
	if b <= a:
		return {"p": 1.0, "visible": false, "why": "zero_length"}
	var p := clampf((t - a) / (b - a), 0.0, 1.0)
	if p >= 1.0:
		return {"p": 1.0, "visible": false, "why": "ready"}
	return {"p": p, "visible": true, "why": "", "start_deg": -90.0 + 360.0 * p, "end_deg": 270.0, "sweep_deg": 360.0 * (1.0 - p), "dir": "cw"}


## 几何：读 CooldownClock.sector 的点，量出起止角、方向、半径
static func geometry(p: float, r: float = 10.0) -> Dictionary:
	var pts := CooldownClock.sector(Vector2.ZERO, r, p)
	if pts.is_empty():
		return {"visible": false}
	var angs: Array = []
	var radius_ok := true
	for i in range(1, pts.size()):
		var v: Vector2 = pts[i]
		radius_ok = radius_ok and absf(v.length() - r) < 0.001
		angs.append(rad_to_deg(v.angle()))
	var unwrapped: Array = [float(angs[0])]
	var cw := true
	for i in range(1, angs.size()):
		var d := wrapf(float(angs[i]) - float(angs[i - 1]), -180.0, 180.0)
		cw = cw and d >= 0.0
		unwrapped.append(float(unwrapped[i - 1]) + d)
	var start := wrapf(float(unwrapped[0]), -90.0, 270.0)
	return {"visible": true, "center_first": pts[0] == Vector2.ZERO, "start_deg": start, "end_deg": start + float(unwrapped[-1]) - float(unwrapped[0]),
		"sweep_deg": float(unwrapped[-1]) - float(unwrapped[0]), "dir": "cw" if cw else "ccw", "radius_ok": radius_ok, "points": pts.size()}


## 几何与独立复算比：起止角、扫角、方向、可见
static func geometry_ok(x: Dictionary, g: Dictionary, tol: float = 0.01) -> bool:
	if not x["visible"]:
		return not g["visible"]
	if not g["visible"]:
		return false
	return absf(float(x["start_deg"]) - float(g["start_deg"])) < tol and absf(float(x["sweep_deg"]) - float(g["sweep_deg"])) < tol \
		and absf(float(g["end_deg"]) - 270.0) < tol and g["dir"] == "cw" and g["radius_ok"] and g["center_first"]


## 回放里遮罩的实际状态：overlay 记着的这一轮与进度（_draw 只在 p < 1 时画）
static func actual(o: CooldownOverlay, uid: int) -> Dictionary:
	var c: Array = o.cycles.get(uid, [])
	var p := o.progress_of(uid)
	return {"cycle": [float(c[0]), float(c[1])] if not c.is_empty() else [], "p": p, "visible": p < 1.0, "now": o.now}


static func detail(result: BattleResult, side: int, uid: int, t: float, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not k["on"]:
		return k
	var c := cycle_at(notes_of(result, side).get(uid, []), t)
	var x := expect(c, t)
	return {"on": true, "cycle": c, "expect": x, "geometry": geometry(float(x["p"]))}
