extends RefCounted

## 饱食明细只读快照：每次调用都现建，不改宿主、不挂计时器、不重算倍率
## 明细的 key 是「代号:源下标」，同样内容的条目换一代就是新 key，防止旧绑定

const EPS: float = 0.0001

var enabled: bool = true
var _generation: int = 0


## 生成一份快照：{generation, rows, errors, status}
func snapshot(food: FoodModule, expanded: bool = true) -> Dictionary:
	_generation += 1
	var gen: int = _generation
	var out: Dictionary = {"generation": gen, "rows": [], "errors": [], "status": "ok"}
	if not enabled:
		out["status"] = "disabled"
		return out
	if food == null:
		out["status"] = "missing"
		return out
	if food.paused:
		out["status"] = "paused"
		return out
	var errors: Array = []
	var groups: Dictionary = {}
	# 逐条明细，按 id 归组（只用宿主的 stats_of / axes_of / fruit_regen_of）
	for i: int in range(food.entries.size()):
		var e: Dictionary = food.entries[i]
		var id: String = String(e.get("id", ""))
		var left: int = int(e.get("left", 0))
		if food.def_of(e) == null:
			errors.append("invalid_entry:%d:%s" % [i, id])
			continue
		if left <= 0:
			errors.append("invalid_left:%d:%s" % [i, id])
		var rg: Vector2 = food.fruit_regen_of(e)
		var d: Dictionary = {"key": "%d:%d" % [gen, i], "index": i, "id": id, "mult": float(e.get("mult", 1.0)), "left": left,
			"stats": _stats(food.stats_of(e)), "axes": _axes(food.axes_of(e)), "regen": [rg.x, rg.y]}
		if not groups.has(id):
			groups[id] = {"count": 0, "left": left, "stats": {}, "axes": {}, "regen": [0.0, 0.0], "details": []}
		var g: Dictionary = groups[id]
		g["count"] = int(g["count"]) + 1
		g["left"] = mini(int(g["left"]), left)
		_add(g["stats"] as Dictionary, d["stats"] as Dictionary)
		_add(g["axes"] as Dictionary, d["axes"] as Dictionary)
		var gr: Array = g["regen"]
		gr[0] = float(gr[0]) + rg.x
		gr[1] = float(gr[1]) + rg.y
		(g["details"] as Array).append(d)
	# 宿主行（按宿主顺序），和明细合计逐项核对
	var seen: Dictionary = {}
	var rows: Array = []
	for hr: Dictionary in food.rows():
		var id: String = String(hr.get("id", ""))
		if seen.has(id):
			errors.append("duplicate_row:%s" % id)
		seen[id] = true
		var stats: Dictionary = {}
		for m: Variant in hr.get("mods", []):
			if m is StatModifier:
				var sm: StatModifier = m as StatModifier
				var sk: String = String(sm.stat)
				stats[sk] = float(stats.get(sk, 0.0)) + sm.amount
		var rgv: Vector2 = hr.get("regen", Vector2.ZERO)
		var row: Dictionary = {"id": id, "count": int(hr.get("count", 0)), "left": int(hr.get("left", 0)),
			"stats": stats, "axes": _axes(hr.get("axes", {}) as Dictionary), "regen": [rgv.x, rgv.y], "details": []}
		if not groups.has(id):
			errors.append("missing_details:%s" % id)
		else:
			var g: Dictionary = groups[id]
			if int(g["count"]) != int(row["count"]):
				errors.append("count_mismatch:%s" % id)
			if int(g["left"]) != int(row["left"]):
				errors.append("left_mismatch:%s" % id)
			if not _same(g["stats"] as Dictionary, stats):
				errors.append("stats_mismatch:%s" % id)
			if not _same(g["axes"] as Dictionary, row["axes"] as Dictionary):
				errors.append("axes_mismatch:%s" % id)
			var gr: Array = g["regen"]
			if not _near(float(gr[0]), rgv.x) or not _near(float(gr[1]), rgv.y):
				errors.append("regen_mismatch:%s" % id)
			if expanded:
				row["details"] = g["details"]
		rows.append(row)
	for gid: Variant in groups:
		if not seen.has(gid):
			errors.append("extra_details:%s" % String(gid))
	out["rows"] = rows
	out["errors"] = errors
	if not errors.is_empty():
		out["status"] = "mismatch"
	elif rows.is_empty():
		out["status"] = "empty"
	return out


## 属性表转成 String 键、float 值的新字典（不沿用宿主引用）
func _stats(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in src:
		out[String(k)] = float(src[k])
	return out


## 轴表转成 String 键、int 值的新字典（宿主 axes_of 直接返回定义里的字典，必须复制）
func _axes(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in src:
		out[String(k)] = int(src[k])
	return out


## 累加到合计
func _add(dst: Dictionary, src: Dictionary) -> void:
	for k: Variant in src:
		var a: Variant = dst.get(k, 0)
		var b: Variant = src[k]
		dst[k] = a + b


## 两张表按键并集比较（缺的当 0），带浮点容差
func _same(a: Dictionary, b: Dictionary) -> bool:
	var keys: Dictionary = {}
	for k: Variant in a:
		keys[k] = true
	for k: Variant in b:
		keys[k] = true
	for k: Variant in keys:
		if not _near(float(a.get(k, 0.0)), float(b.get(k, 0.0))):
			return false
	return true


func _near(x: float, y: float) -> bool:
	return absf(x - y) <= EPS * maxf(1.0, maxf(absf(x), absf(y)))
