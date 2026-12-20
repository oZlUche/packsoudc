extends RefCounted

const SINGLE_MODES: Array[String] = ["place", "same_cancel", "space_cancel", "full_cancel", "disconnected"]
const PAIR_MODES: Array[String] = ["pair", "disabled", "locked", "pinned", "reject_second"]
const BLOCKED_MODES: Array[String] = ["disabled", "locked", "pinned"]

# 纯计算：不修改输入，不调用宿主
static func plan(incoming: int, victims: Array, mode: String, board_pos: Vector2, px: float) -> Dictionary:
	var empty_preview: Array[int] = []
	var invalid: Dictionary = {"preview": empty_preview, "events": [], "ok": false, "landing": {}, "route": "invalid"}
	# 复制后按 UID 排序，避免改动调用方数组
	var sorted: Array = victims.duplicate(true)
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	var uids: Array[int] = []
	for v: Dictionary in sorted:
		uids.append(int(v["uid"]))
	if mode in SINGLE_MODES:
		# 单换数量不符：明确失败，不掩盖
		if sorted.size() != 1:
			return invalid
		var v: int = uids[0]
		var placed: bool = mode == "place"
		var events: Array = [["start", incoming], ["finish", incoming, true], ["start", v], ["displaced", [v], true], ["finish", v, placed]]
		var route: String = "board"
		if mode == "full_cancel":
			route = "ground"
		elif mode == "disconnected":
			route = "missing"
		return {"preview": uids, "events": events, "ok": true, "landing": {}, "route": route}
	if mode in PAIR_MODES:
		# 双换数量不符：明确失败
		if sorted.size() != 2:
			return invalid
		var ok: bool = mode == "pair"
		var preview: Array[int] = empty_preview if mode in BLOCKED_MODES else uids
		var events: Array = [["start", incoming], ["finish", incoming, ok]]
		var landing: Dictionary = {}
		if ok:
			events.append(["displaced", uids.duplicate(), false])
			# 落点 = 棋盘原点 + 原始格子 * 像素
			for v: Dictionary in sorted:
				var origin: Vector2i = v["origin"]
				landing[int(v["uid"])] = board_pos + Vector2(origin) * px
		return {"preview": preview, "events": events, "ok": ok, "landing": landing, "route": "ground" if ok else "restore"}
	# 未知模式：失败
	return invalid

# 统计各区域 UID，报告缺失/重复/意外
static func audit(expected: Array, board_a: Array, board_b: Array, hand: Array, ground: Array) -> Array[String]:
	var counts: Dictionary = {}
	for arr: Array in [board_a, board_b, hand, ground]:
		for u in arr:
			var id: int = int(u)
			counts[id] = int(counts.get(id, 0)) + 1
	var want: Dictionary = {}
	for u in expected:
		want[int(u)] = true
	var found: Array = []
	for id: int in want.keys():
		if not counts.has(id):
			found.append(["missing", id])
	for id: int in counts.keys():
		if int(counts[id]) > 1:
			found.append(["duplicate", id])
		if not want.has(id):
			found.append(["unexpected", id])
	# 先按类别，再按数值 UID 排序，保证稳定
	found.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] != b[0]:
			return String(a[0]) < String(b[0])
		return int(a[1]) < int(b[1]))
	var out: Array[String] = []
	for f: Array in found:
		out.append("%s:%d" % [f[0], f[1]])
	return out
