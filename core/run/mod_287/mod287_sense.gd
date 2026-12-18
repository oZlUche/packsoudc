## MOD-287：猎手感知距离与坐标回退，只读。
##
## 距离照原 MapMetric.distance：同点 0；absolute 且两端都有坐标 = 直线距离；否则退回图上步数（到不了 = 1 << 20）。
## 每次都在当前图上新建一份度量（模式取猎手系统的，坐标只用这张图的 map_positions，或系统里与当前图同一份图时注入过的那份），
## 不沿用上一张图的步数缓存；切图后点号相同也不会拿旧图的步数。
## 感知 = 距离 ≤ 感知距离（定义 × 上下文倍率），选点 = 原 closest / farthest 的同一走法（严格小于 / 大于才换，等距留先到的）。
## 不移动、不触发遭遇、不取随机数。
class_name Mod287Sense
extends RefCounted

const K := preload("res://core/run/mod_287/mod287_keys.gd")
const FAR := 1 << 20


## 当前图上的一份度量：{metric, mode, rebuilt (系统的度量不是这张图), source: system|map_positions|none, inject_pending}
## inject_pending = 绝对模式、这张图有坐标但系统还没注入（读档后地图屏没开前）：此时原版按步数，本服务也按步数
static func metric_for(hs: HunterSystem) -> Dictionary:
	var graph: MapGraph = hs.run.map if hs != null and hs.run != null else null
	var mode: StringName = hs.metric.mode if hs != null and hs.metric != null else MapMetric.STEPS
	var same: bool = hs != null and hs.metric != null and hs.metric._graph == graph
	var m := MapMetric.new(graph, mode)
	var src := "none"
	if same:
		m.set_positions(hs.metric.positions)     # 同一张图：坐标就是系统实际在用的那份（没注入就是空，照原版退回步数）
		src = "system" if not hs.metric.positions.is_empty() else "none"
	elif hs != null and hs.run != null and not hs.run.map_positions.is_empty():
		m.set_positions(hs.run.map_positions)
		src = "map_positions"
	var pending: bool = mode == MapMetric.ABSOLUTE and src == "none" and hs != null and hs.run != null and not hs.run.map_positions.is_empty()
	return {"metric": m, "mode": String(mode), "rebuilt": not same, "source": src, "inject_pending": pending}


## 一对点：{d, via: same|absolute|steps|unreachable, steps, straight（两端都有坐标才有，否则 -1）}
static func pair(m: MapMetric, a: int, b: int) -> Dictionary:
	var st := m.steps(a, b) if a != b else 0
	var has_both := m.positions.has(a) and m.positions.has(b)
	var straight := (Vector2(m.positions[a]) - Vector2(m.positions[b])).length() if has_both else -1.0
	var via := "steps"
	if a == b:
		via = "same"
	elif m.mode == MapMetric.ABSOLUTE and has_both:
		via = "absolute"
	elif st >= FAR:
		via = "unreachable"
	return {"d": m.distance(a, b), "via": via, "steps": st, "straight": straight}


## 一只猎手的感知：{on, why, uid, at, player, d, via, range, senses, edge (恰在边界), metric: {...}}
static func sense(hs: HunterSystem, h: Hunter, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var mf := metric_for(hs)
	var player := hs.player_node()
	var p := pair(mf["metric"], h.node_id, player) if player >= 0 else {"d": INF, "via": "no_player", "steps": FAR, "straight": -1.0}
	var r := hs.sense_range(h)
	return {"on": true, "why": k["why"], "uid": h.uid, "at": h.node_id, "player": player, "d": p["d"], "via": p["via"],
		"steps": p["steps"], "straight": p["straight"], "range": r, "senses": float(p["d"]) <= r, "edge": is_equal_approx(float(p["d"]), r),
		"metric": {"mode": mf["mode"], "rebuilt": mf["rebuilt"], "source": mf["source"], "inject_pending": mf["inject_pending"]}}


## 选点：far 假 = 离玩家最近，真 = 最远；rows 按原比较顺序（先 fallback 再 options）
static func choose(hs: HunterSystem, options: Array[int], fallback: int, far: bool = false, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var mf := metric_for(hs)
	var m: MapMetric = mf["metric"]
	var player := hs.player_node()
	var first := pair(m, fallback, player)
	var rows: Array = [{"id": fallback, "d": first["d"], "via": first["via"], "fallback": true}]
	var best := fallback
	var best_d: float = first["d"]
	var ties: Array[int] = []
	for id in options:
		var p := pair(m, id, player)
		rows.append({"id": id, "d": p["d"], "via": p["via"], "fallback": false})
		var d: float = p["d"]
		if (d > best_d) if far else (d < best_d):
			best = id
			best_d = d
			ties.clear()
		elif is_equal_approx(d, best_d) and id != best:
			ties.append(id)
	return {"on": true, "why": k["why"], "pick": best, "d": best_d, "ties": ties, "rows": rows, "far": far, "metric": {"mode": mf["mode"], "rebuilt": mf["rebuilt"], "source": mf["source"], "inject_pending": mf["inject_pending"]}}
