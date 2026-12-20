extends RefCounted

# 最大深度索引（0..2，共三层窗口）
const MAX_DEPTH: int = 2

# 是否启用；禁用时冻结所有变更
var enabled: bool = true

# 窗口栈：每项为 {origin, pinned, gen, hover, dwell}
var _stack: Array = []
# 单调递增的代号计数器
var _next_gen: int = 0


# 生成新窗口记录，并分配唯一代号
func _make(origin: String, pinned: bool) -> Dictionary:
	_next_gen += 1
	return {"origin": origin, "pinned": pinned, "gen": _next_gen, "hover": "", "dwell": 0.0}


# 截断到指定长度（移除其后所有子孙窗口）
func _truncate(length: int) -> void:
	if _stack.size() > length:
		_stack.resize(length)


# 打开全新的固定根窗口
func start() -> void:
	if not enabled:
		return
	_stack.clear()
	_stack.append(_make("", true))


# 返回可见窗口的深拷贝，仅含 origin 与 pinned
func state() -> Array:
	var out: Array = []
	for w: Dictionary in _stack:
		out.append({"origin": String(w["origin"]), "pinned": bool(w["pinned"])})
	return out


# 设置某层悬停词条；仅在改变时重置停留计时
func hover(depth: int, meta: String) -> void:
	if not enabled or depth < 0 or depth >= _stack.size():
		return
	var w: Dictionary = _stack[depth]
	if String(w["hover"]) != meta:
		w["hover"] = meta
		w["dwell"] = 0.0


# 推进时间：处理预览创建与移开后的未固定子树移除
func tick(delta: float, threshold: float) -> void:
	if not enabled:
		return
	var d: int = 0
	while d < _stack.size():
		var w: Dictionary = _stack[d]
		var meta: String = String(w["hover"])
		# 移开词条：移除未固定的子窗口子树，保留固定子窗口
		if d + 1 < _stack.size():
			var child: Dictionary = _stack[d + 1]
			if String(child["origin"]) != meta and not bool(child["pinned"]):
				_truncate(d + 1)
		# 固定父窗口悬停有效词条并达到阈值时创建预览
		if bool(w["pinned"]) and meta != "" and d + 1 <= MAX_DEPTH:
			w["dwell"] = float(w["dwell"]) + delta
			if float(w["dwell"]) >= threshold:
				var same: bool = d + 1 < _stack.size() and String(_stack[d + 1]["origin"]) == meta
				# 相同预览不重建
				if not same:
					_truncate(d + 1)
					_stack.append(_make(meta, false))
		d += 1


# 点击词条：固定已有同名子窗口，或替换子树为新固定子窗口
func click(depth: int, meta: String, valid: bool = true, expected_generation: int = -1) -> bool:
	if not enabled or not valid or meta == "":
		return false
	if depth < 0 or depth >= _stack.size() or depth + 1 > MAX_DEPTH:
		return false
	var parent: Dictionary = _stack[depth]
	# 父窗口代号过期则拒绝
	if expected_generation != -1 and int(parent["gen"]) != expected_generation:
		return false
	if depth + 1 < _stack.size():
		var child: Dictionary = _stack[depth + 1]
		if String(child["origin"]) == meta:
			child["pinned"] = true
			return true
	_truncate(depth + 1)
	_stack.append(_make(meta, true))
	return true


# 返回某层窗口代号，不存在则为 -1
func generation(depth: int) -> int:
	if depth < 0 or depth >= _stack.size():
		return -1
	return int(_stack[depth]["gen"])


# 关闭：点击外部时清空全部
func dismiss(inside: bool) -> void:
	if not enabled or inside:
		return
	_stack.clear()
