## MOD-635：在真实地图视图里走：先铺满（fit），再连续缩放（照视图中心不动），每档缩放上往返平移、最后让缓存重建一次。
## 每帧都经视图自己的 _zones（缓存键、屏幕坐标、节点半径都照视图）取形状，再量。原入口与副本两个视图吃同一串缩放平移。
## 视图、固定布局由调用方造好注入（core 不认识界面）。只读：不改危险级、区表与地图数据。
class_name Mod635Survey
extends RefCounted

const STEPS := ["起点", "去 1", "去 2", "回 1", "回原处", "另一侧", "再回原处", "缓存重建"]


## 视图摆好这一情形：给图；手摆的换上固定布局；铺满。→ {z0, pan0}
static func setup(view, c: Dictionary, layout_of: Callable) -> Dictionary:
	view.graph = c["graph"]
	if not (c["at"] as Dictionary).is_empty():
		view.set("_layout", layout_of.call(c["at"]))
	view.animate_moves = false
	view.fit()
	return {"z0": float(view.zoom), "pan0": view.pan}


## 当前视图这一帧：→ {screen, shapes}
static func grab(view) -> Dictionary:
	var rect: Rect2 = view.canvas_rect()
	var pos: Dictionary = view.get("_layout").positions(view.graph, rect)
	var screen := {}
	for id in pos:
		screen[id] = view.to_screen(pos[id])
	var shapes: Array = view.call("_zones", pos, rect)
	return {"screen": screen, "shapes": shapes}


## 一个情形、一个视图 → 逐帧行
static func walk(zs, c: Dictionary, view, layout_of: Callable, node_r: float, who: String) -> Array:
	var st := setup(view, c, layout_of)
	var mid: Vector2 = (view.size as Vector2) / 2.0
	var rows: Array = []
	var prev_groups: Array = []
	for zf in Mod635Cases.ZOOMS:
		view.zoom = float(st["z0"]) * zf
		var base_pan: Vector2 = mid - (mid - (st["pan0"] as Vector2)) * zf
		var off := Vector2.ZERO
		var base := {}
		for i in STEPS.size():
			if i >= 1 and i <= Mod635Cases.PANS.size():
				off += Mod635Cases.PANS[i - 1]
			view.pan = base_pan + off
			if STEPS[i] == "缓存重建":
				view.set("_zone_key", [])
			var f := grab(view)
			var m := Mod635Measure.frame(zs, c["graph"], f["screen"], f["shapes"], node_r)
			if i == 0:
				base = f
			var d := 0.0 if i == 0 else Mod635Measure.drift(zs, c["graph"], base["screen"], base["shapes"], f["shapes"], off)
			var switched: bool = i > 0 and m["groups"] != prev_groups
			var zoom_switch: bool = i == 0 and not prev_groups.is_empty() and m["groups"] != prev_groups
			rows.append({"case": c["name"], "key": c["key"], "who": who, "zoom": zf, "step": STEPS[i], "off": off, "m": m, "drift": d,
				"switch": switched, "zoom_switch": zoom_switch, "shapes": f["shapes"], "screen": f["screen"]})
			prev_groups = m["groups"]
	return rows


## 合计一个情形一个视图：→ {frames, misdye_frames, misdye_pts, miss_frames, dash_frames, cross_frames, unfill_frames, switches, zoom_switches, drift_max, drift_bad, hint_frames}
static func total(rows: Array) -> Dictionary:
	var t := {"frames": 0, "misdye_frames": 0, "misdye_pts": {}, "miss_frames": 0, "dash_frames": 0, "tight_frames": 0, "cross_frames": 0, "unfill_frames": 0,
		"switches": 0, "zoom_switches": 0, "drift_max": 0.0, "drift_bad": 0, "hint_frames": 0}
	for r in rows:
		var m: Dictionary = r["m"]
		t["frames"] += 1
		if not (m["misdye"] as Array).is_empty():
			t["misdye_frames"] += 1
			for id in m["misdye"]:
				t["misdye_pts"][id] = true
		if not (m["miss"] as Array).is_empty():
			t["miss_frames"] += 1
		if not (m["dash"] as Array).is_empty():
			t["dash_frames"] += 1
		if not (m["tight"] as Array).is_empty():
			t["tight_frames"] += 1
		if int(m["cross"]) > 0:
			t["cross_frames"] += 1
		if int(m["unfill"]) > 0:
			t["unfill_frames"] += 1
		if int(m["hints"]) > 0:
			t["hint_frames"] += 1
		if r["switch"]:
			t["switches"] += 1
		if r["zoom_switch"]:
			t["zoom_switches"] += 1
		var d := float(r["drift"])
		if d < 0.0:
			t["drift_bad"] += 1
		else:
			t["drift_max"] = maxf(float(t["drift_max"]), d)
	return t
