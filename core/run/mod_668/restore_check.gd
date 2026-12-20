extends RefCounted

# 独立快照校验：只读比较 before 与 snap，返回差异标签
static func check(before: Dictionary, snap: Dictionary, route: String) -> Array[String]:
	var d: Array[String] = []
	if not before.has("uid"):
		d.append("missing_uid")
		return d
	var u: int = int(before["uid"])
	var bb: Array = before.get("board", [])
	var bg: Array = before.get("ground", [])
	var sb: Array = snap.get("board", [])
	var sg: Array = snap.get("ground", [])
	var ends: Array = snap.get("ends", [])
	if snap.has("uid") and not _eq(snap["uid"], u):
		d.append("uid_mismatch")
	# show 路线：仅要求仍被持有且无结束事件
	if route == "show":
		if snap.get("held") != true: d.append("held")
		if ends.size() != 0: d.append("ends")
		return d
	if snap.get("held") != false: d.append("held")
	if snap.get("clean") != true: d.append("clean")
	if _dup(sb + sg): d.append("dup_uid")
	match route:
		"restore", "empty":
			if not _eq(sb, _sorted(bb)): d.append("board")
			if not _eq(sg, bg): d.append("ground")
			if not _eq(snap.get("selected", []), before.get("selected", [])): d.append("selected")
			var want: Array = [[u, false]] if route == "restore" else []
			if not _eq(ends, want): d.append("ends")
			if snap.get("fall") != false: d.append("fall")
		"auto", "stash", "loss":
			# 其余物品须与 before 一致（排除原目标）
			if not _eq(_sorted(_without(sb, u)), _sorted(_without(bb, u))): d.append("others_board")
			var inb: Array = _find(sb, u)
			var ing: Array = _find(sg, u)
			if route == "auto":
				if not _eq(sg, bg): d.append("others_ground")
				var orig: Array = _find(bb, u)
				if inb.is_empty(): d.append("target_board")
				elif not orig.is_empty() and _eq(inb.slice(1, 3), orig.slice(1, 3)): d.append("target_pos")
				if not ing.is_empty(): d.append("target_ground")
			elif route == "stash":
				if not inb.is_empty(): d.append("target_board")
				if sg.size() != bg.size() + 1 or not _eq(sg.slice(0, bg.size()), bg): d.append("others_ground")
				if sg.is_empty() or int(sg[sg.size() - 1][0]) != u: d.append("target_ground")
			else:
				if not _eq(_without(sg, u), bg): d.append("others_ground")
				# 缺失时 missing_uid 必须位于首位；出现则为意外返回
				if inb.is_empty() and ing.is_empty(): d.insert(0, "missing_uid")
				else: d.append("unexpected_return")
			if not _eq(ends, [[u, false]]):
				d.append("ends")
			if route != "stash" and snap.get("fall") != false: d.append("fall")
		_:
			d.append("route")
	return d

# 宽松值比较：数组逐项递归，int/float 视为同类数值
static func _eq(a: Variant, b: Variant) -> bool:
	if a is Array and b is Array:
		if a.size() != b.size(): return false
		for i in a.size():
			if not _eq(a[i], b[i]): return false
		return true
	var na: bool = typeof(a) == TYPE_INT or typeof(a) == TYPE_FLOAT
	var nb: bool = typeof(b) == TYPE_INT or typeof(b) == TYPE_FLOAT
	if na and nb: return float(a) == float(b)
	if typeof(a) != typeof(b): return false
	return a == b

# 按 uid 排序的副本
static func _sorted(a: Array) -> Array:
	var c: Array = a.duplicate(true)
	c.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	return c

static func _without(a: Array, u: int) -> Array:
	return a.filter(func(t: Array) -> bool: return int(t[0]) != u)

static func _find(a: Array, u: int) -> Array:
	for t: Array in a:
		if int(t[0]) == u: return t
	return []

static func _dup(a: Array) -> bool:
	var seen: Dictionary = {}
	for t: Array in a:
		if seen.has(int(t[0])): return true
		seen[int(t[0])] = true
	return false
